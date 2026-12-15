import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../models/heritage_3d_landmark.dart';
import '../../models/landmark.dart';
import '../../services/audio_narration_service.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/landmark_narration_builder.dart';
import '../../theme/ethio_theme.dart';
import '../../utils/kiri_3d_model_utils.dart';
import '../../utils/web_helpers.dart';
import '../../widgets/ar/kiri_3d_viewer.dart';
import 'cultural_ar_camera_page.dart';

/// Interactive 3D Landmark Explorer backed by real KIRI Engine share links
/// and exported `.glb`/`.gltf` 3D scenes attached to each [Landmark].
class Heritage3DExplorerPage extends StatefulWidget {
  final Landmark? landmark;
  final Heritage3DLandmark? initialLandmark;

  const Heritage3DExplorerPage({
    super.key,
    this.landmark,
    this.initialLandmark,
  });

  @override
  State<Heritage3DExplorerPage> createState() => _Heritage3DExplorerPageState();
}

class _Heritage3DExplorerPageState extends State<Heritage3DExplorerPage> {
  final AudioNarrationService _audioService = AudioNarrationService();

  Landmark? _activeLandmark;
  late Heritage3DLandmark _currentProfile;
  List<Landmark> _firestoreLandmarks = [];
  String? _sessionOverrideUrl;
  bool _isNarrating = false;
  bool _isAdmin = false;
  bool _loadingLandmarks = false;

  @override
  void initState() {
    super.initState();
    _activeLandmark = widget.landmark;
    _currentProfile = _buildProfileFromInputs(
      landmark: widget.landmark,
      heritageProfile: widget.initialLandmark,
    );
    _checkUserRoleAndLoadLandmarks();
  }

  @override
  void dispose() {
    if (_isNarrating) {
      _audioService.stop();
    }
    super.dispose();
  }

  String get _activeModelUrl {
    if (_sessionOverrideUrl != null && _sessionOverrideUrl!.trim().isNotEmpty) {
      return Kiri3DModelUtils.resolveRealModelUrl(_sessionOverrideUrl!);
    }
    if (_activeLandmark != null) {
      return Kiri3DModelUtils.resolveRealModelUrl(_activeLandmark!.site3dModelUrl);
    }
    return Kiri3DModelUtils.resolveRealModelUrl(_currentProfile.glbModelUrl);
  }

  Heritage3DLandmark _buildProfileFromInputs({
    Landmark? landmark,
    Heritage3DLandmark? heritageProfile,
  }) {
    if (landmark != null) {
      final matched =
          heritageProfile ?? LandmarkNarrationBuilder.matchHeritageProfile(landmark.name, landmark);
      final cleanUrl = Kiri3DModelUtils.resolveRealModelUrl(landmark.site3dModelUrl);
      return Heritage3DLandmark(
        id: landmark.id,
        name: landmark.name,
        amharicName: matched?.amharicName ?? landmark.city,
        period: matched?.period ?? (landmark.category.isNotEmpty ? landmark.category : 'Ethiopian Heritage'),
        location: landmark.city.isNotEmpty ? landmark.city : (matched?.location ?? 'Ethiopia'),
        description: landmark.description.isNotEmpty
            ? landmark.description
            : (matched?.description ?? 'Explore this heritage landmark in real 3D.'),
        architecturalStyle: matched?.architecturalStyle ?? landmark.category,
        significance: matched?.significance ?? '',
        glbModelUrl: cleanUrl,
        thumbnailUrl: landmark.imageUrl.isNotEmpty ? landmark.imageUrl : (matched?.thumbnailUrl ?? ''),
        ancientReconstructionNote: matched?.ancientReconstructionNote ?? landmark.description,
        modernPreservationNote: matched?.modernPreservationNote ?? landmark.description,
        virtualGuideWelcome: landmark.description.isNotEmpty
            ? landmark.description
            : (matched?.virtualGuideWelcome ?? 'Welcome to ${landmark.name}.'),
        hotspots: matched?.hotspots ?? const [],
      );
    }

    if (heritageProfile != null) {
      return Heritage3DLandmark(
        id: heritageProfile.id,
        name: heritageProfile.name,
        amharicName: heritageProfile.amharicName,
        period: heritageProfile.period,
        location: heritageProfile.location,
        description: heritageProfile.description,
        architecturalStyle: heritageProfile.architecturalStyle,
        significance: heritageProfile.significance,
        glbModelUrl: Kiri3DModelUtils.resolveRealModelUrl(heritageProfile.glbModelUrl),
        thumbnailUrl: heritageProfile.thumbnailUrl,
        ancientReconstructionNote: heritageProfile.ancientReconstructionNote,
        modernPreservationNote: heritageProfile.modernPreservationNote,
        virtualGuideWelcome: heritageProfile.virtualGuideWelcome,
        hotspots: heritageProfile.hotspots,
      );
    }

    const fallback = Heritage3DLandmark(
      id: 'kiri-3d-viewer',
      name: 'EthioAR 3D Heritage Explorer',
      amharicName: 'የ3D ቅርስ እይታ',
      period: 'KIRI Engine 3D Capture',
      location: 'Ethiopia',
      description:
          'Select a landmark with a KIRI Engine 3D capture or paste any KIRI Engine share link to inspect the site in interactive 3D.',
      architecturalStyle: 'Photogrammetry 3D',
      significance: 'Real 3D capture via KIRI Engine',
      glbModelUrl: '',
      thumbnailUrl: '',
      ancientReconstructionNote: '',
      modernPreservationNote: '',
      virtualGuideWelcome:
          'Select a landmark or paste a KIRI Engine 3D link to view the real 3D scan.',
      hotspots: [],
    );
    return fallback;
  }

  Future<void> _checkUserRoleAndLoadLandmarks() async {
    if (Firebase.apps.isEmpty) return;

    if (mounted) setState(() => _loadingLandmarks = true);
    try {
      final fs = FirestoreService();
      final user = AuthService().currentUser;
      if (user != null) {
        final role = await fs.getUserRole(user.uid);
        if (mounted) {
          setState(() => _isAdmin = role.toLowerCase() == 'admin');
        }
      }

      final landmarks = await fs.fetchLandmarks();
      landmarks.sort((a, b) {
        final aHas = Kiri3DModelUtils.resolveRealModelUrl(a.site3dModelUrl).isNotEmpty;
        final bHas = Kiri3DModelUtils.resolveRealModelUrl(b.site3dModelUrl).isNotEmpty;
        if (aHas != bHas) return aHas ? -1 : 1;
        return a.name.compareTo(b.name);
      });

      if (!mounted) return;
      setState(() {
        _firestoreLandmarks = landmarks;
        _loadingLandmarks = false;

        // If opened generically without a passed Landmark, match or select a real Firestore site.
        if (_activeLandmark == null && landmarks.isNotEmpty) {
          Landmark? selected;
          if (widget.initialLandmark != null) {
            final target = widget.initialLandmark!.name.toLowerCase();
            for (final lm in landmarks) {
              if (lm.name.toLowerCase().contains(target) ||
                  target.contains(lm.name.toLowerCase())) {
                selected = lm;
                break;
              }
            }
          }
          selected ??= landmarks.first;
          _activeLandmark = selected;
          _currentProfile = _buildProfileFromInputs(
            landmark: selected,
            heritageProfile: widget.initialLandmark,
          );
        }
      });
    } catch (_) {
      if (mounted) setState(() => _loadingLandmarks = false);
    }
  }

  void _selectLandmark(Landmark lm) {
    setState(() {
      _activeLandmark = lm;
      _sessionOverrideUrl = null;
      _currentProfile = _buildProfileFromInputs(landmark: lm);
      _isNarrating = false;
    });
    _audioService.stop();
  }

  Future<void> _toggleNarration() async {
    if (_isNarrating) {
      await _audioService.stop();
      if (mounted) setState(() => _isNarrating = false);
      return;
    }

    final text = _currentProfile.description.trim().isNotEmpty
        ? _currentProfile.description.trim()
        : _currentProfile.virtualGuideWelcome;
    setState(() => _isNarrating = true);
    await _audioService.speakStory(text);
  }

  void _openARSurfacePlacement() {
    final lm = _activeLandmark ??
        Landmark(
          id: _currentProfile.id,
          name: _currentProfile.name,
          description: _currentProfile.description,
          latitude: 0,
          longitude: 0,
          city: _currentProfile.location,
          imageUrl: _currentProfile.thumbnailUrl,
          site3dModelUrl: _activeModelUrl,
        );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CulturalArCameraPage(initialLandmark: lm),
      ),
    );
  }

  Future<void> _showKiriLinkDialog() async {
    final controller = TextEditingController(text: _activeModelUrl);
    String? errorText;
    bool savingToCloud = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final extracted = Kiri3DModelUtils.extractUrlFromInput(controller.text);
            final sourceType = Kiri3DModelUtils.classifySource(extracted);
            final isValid = !Kiri3DModelUtils.isPlaceholderDemoUrl(extracted) &&
                (sourceType == Kiri3dSourceType.kiriShareOrWebViewer ||
                    sourceType == Kiri3dSourceType.directGlbModel);

            return AlertDialog(
              backgroundColor: const Color(0xFF1B1F27),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: const Row(
                children: [
                  Icon(Icons.view_in_ar_rounded, color: Colors.amberAccent),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Load KIRI Engine 3D Link',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Paste the 3D Share URL, <iframe> embed snippet, or exported .glb/.gltf URL generated by KIRI Engine.',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      maxLines: 3,
                      minLines: 1,
                      decoration: InputDecoration(
                        hintText: 'https://www.kiriengine.app/share/...',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: const Color(0xFF101318),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        errorText: errorText,
                        suffixIcon: controller.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, color: Colors.white54),
                                onPressed: () {
                                  controller.clear();
                                  setDialogState(() => errorText = null);
                                },
                              )
                            : null,
                      ),
                      onChanged: (_) => setDialogState(() => errorText = null),
                    ),
                    if (extracted.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            isValid ? Icons.check_circle : Icons.error_outline,
                            size: 15,
                            color: isValid ? Colors.greenAccent : Colors.orangeAccent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isValid
                                  ? (sourceType == Kiri3dSourceType.directGlbModel
                                      ? 'Direct .GLB/.GLTF 3D model URL ready'
                                      : Kiri3DModelUtils.isKiriEngineUrl(extracted)
                                          ? 'KIRI Engine 3D share link ready'
                                          : 'Interactive 3D viewer link ready')
                                  : 'Enter a valid KIRI Engine or .glb URL (no demo links).',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isValid ? Colors.greenAccent : Colors.orangeAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: savingToCloud ? null : () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
                ),
                if (_isAdmin && _activeLandmark != null && _activeLandmark!.id.isNotEmpty)
                  OutlinedButton(
                    onPressed: savingToCloud
                        ? null
                        : () async {
                            final validation = Kiri3DModelUtils.validateAdminInput(controller.text);
                            if (validation != null || extracted.isEmpty) {
                              setDialogState(() {
                                errorText = validation ?? 'Paste a KIRI Engine link first.';
                              });
                              return;
                            }
                            setDialogState(() => savingToCloud = true);
                            try {
                              await FirestoreService().updateLandmark(
                                id: _activeLandmark!.id,
                                site3dModelUrl: extracted,
                              );
                              if (!mounted || !dialogCtx.mounted) return;
                              setState(() {
                                _sessionOverrideUrl = extracted;
                                _activeLandmark = _activeLandmark!.copyWith(site3dModelUrl: extracted);
                                final idx = _firestoreLandmarks.indexWhere((e) => e.id == _activeLandmark!.id);
                                if (idx != -1) {
                                  _firestoreLandmarks[idx] = _activeLandmark!;
                                }
                              });
                              Navigator.of(dialogCtx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('KIRI Engine 3D link saved to landmark.')),
                              );
                            } catch (e) {
                              setDialogState(() {
                                savingToCloud = false;
                                errorText = 'Failed to save: $e';
                              });
                            }
                          },
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.amberAccent),
                    child: savingToCloud
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save to Site'),
                  ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amberAccent,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: savingToCloud
                      ? null
                      : () {
                          final validation = Kiri3DModelUtils.validateAdminInput(controller.text);
                          if (validation != null || extracted.isEmpty) {
                            setDialogState(() {
                              errorText = validation ?? 'Paste a KIRI Engine link first.';
                            });
                            return;
                          }
                          setState(() => _sessionOverrideUrl = extracted);
                          Navigator.of(dialogCtx).pop();
                        },
                  child: const Text('View 3D', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeUrl = _activeModelUrl;
    final sourceType = Kiri3DModelUtils.classifySource(activeUrl);
    final hasValid3d = sourceType == Kiri3dSourceType.kiriShareOrWebViewer ||
        sourceType == Kiri3dSourceType.directGlbModel;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141821),
        elevation: 0,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentProfile.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              _currentProfile.location.isNotEmpty
                  ? _currentProfile.location
                  : 'KIRI Engine Real 3D View',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: Colors.amber.shade300),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Paste / Change KIRI Engine 3D Link',
            icon: const Icon(Icons.add_link_rounded, color: Colors.amberAccent),
            onPressed: _showKiriLinkDialog,
          ),
          if (hasValid3d)
            IconButton(
              tooltip: 'Open 3D Link in Browser',
              icon: const Icon(Icons.open_in_new_rounded, color: Colors.white70),
              onPressed: () => openWebUrl(activeUrl),
            ),
          IconButton(
            tooltip: 'Open AR Camera',
            icon: const Icon(Icons.camera_alt_outlined, color: Colors.white70),
            onPressed: _openARSurfacePlacement,
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Live Interactive KIRI Engine 3D Viewport (zero hardcoded fake drawings)
          Expanded(
            child: Kiri3dViewer(
              modelUrl: activeUrl,
              title: _currentProfile.name,
              subtitle: _currentProfile.location,
              onConfigureLink: _showKiriLinkDialog,
            ),
          ),

          // 2. Compact Info, Source Pill, Audio Narration & Firestore Landmarks Switcher
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: const BoxDecoration(
                color: Color(0xFF151922),
                border: Border(top: BorderSide(color: Colors.white12)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: hasValid3d
                              ? Colors.green.withValues(alpha: 0.2)
                              : Colors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: hasValid3d ? Colors.greenAccent : Colors.orangeAccent,
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          !hasValid3d
                              ? 'NO KIRI LINK'
                              : sourceType == Kiri3dSourceType.directGlbModel
                                  ? '3D MODEL (.GLB)'
                                  : Kiri3DModelUtils.isKiriEngineUrl(activeUrl)
                                      ? 'KIRI ENGINE 3D'
                                      : 'WEB 3D VIEW',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: hasValid3d ? Colors.greenAccent : Colors.orangeAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _currentProfile.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.3),
                        ),
                      ),
                      IconButton(
                        tooltip: _isNarrating ? 'Stop Voice Guide' : 'Listen to Site Story',
                        icon: Icon(
                          _isNarrating ? Icons.volume_up : Icons.volume_off,
                          color: _isNarrating ? Colors.amberAccent : Colors.white54,
                          size: 20,
                        ),
                        onPressed: _toggleNarration,
                      ),
                      TextButton(
                        onPressed: _showKiriLinkDialog,
                        child: const Text(
                          'Set Link',
                          style: TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (_loadingLandmarks)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(minHeight: 2, color: Colors.amberAccent),
                    )
                  else if (_firestoreLandmarks.length > 1) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _firestoreLandmarks.length,
                        itemBuilder: (context, idx) {
                          final lm = _firestoreLandmarks[idx];
                          final isSelected = _activeLandmark?.id == lm.id;
                          final lmHas3d = Kiri3DModelUtils.resolveRealModelUrl(lm.site3dModelUrl).isNotEmpty;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: isSelected,
                              selectedColor: EthioColors.terracotta,
                              backgroundColor: const Color(0xFF202634),
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    lmHas3d ? Icons.view_in_ar_rounded : Icons.location_on_outlined,
                                    size: 14,
                                    color: isSelected
                                        ? Colors.white
                                        : (lmHas3d ? Colors.amberAccent : Colors.white54),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    lm.name,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : Colors.white70,
                                      fontSize: 11.5,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                              onSelected: (_) => _selectLandmark(lm),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
