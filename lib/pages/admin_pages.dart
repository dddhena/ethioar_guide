import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../models/landmark.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../utils/destination_video_utils.dart';
import '../utils/kiri_3d_model_utils.dart';
import '../widgets/app_scaffold.dart';
import 'ar/heritage_3d_explorer_page.dart';
import 'map_picker.dart';

class AddLandmarkPage extends StatefulWidget {
  final Landmark? landmark; // when provided, page works in edit mode
  final String? id;

  const AddLandmarkPage({super.key, this.landmark, this.id});

  @override
  State<AddLandmarkPage> createState() => _AddLandmarkPageState();
}

class _AddLandmarkPageState extends State<AddLandmarkPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _historyController = TextEditingController();
  final _cityController = TextEditingController();
  final _categoryController = TextEditingController(text: 'heritage');
  final _imageUrlController = TextEditingController();
  final _galleryUrlInputController = TextEditingController();
  final _videoUrlController = TextEditingController();
  final _site3dModelUrlController = TextEditingController();
  final _entranceFeeController = TextEditingController(text: '0');
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  bool _saving = false;
  bool _locationPicked = false;
  bool _uploadingPhoto = false;
  final StorageService _storage = StorageService();
  List<String> _galleryUrls = [];

  static const List<Map<String, String>> _sampleImages = [
    {
      'title': 'Fasil Ghebbi (Gondar)',
      'url': 'https://images.unsplash.com/photo-1578575437130-527eed3abbec?auto=format&fit=crop&w=800&q=80',
    },
    {
      'title': 'Lalibela Rock Church',
      'url': 'https://images.unsplash.com/photo-1544717305-2782549b5136?auto=format&fit=crop&w=800&q=80',
    },
    {
      'title': 'Simien Mountains',
      'url': 'https://images.unsplash.com/photo-1516426122078-c23e76319801?auto=format&fit=crop&w=800&q=80',
    },
    {
      'title': 'Lake Tana (Bahir Dar)',
      'url': 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80',
    },
    {
      'title': 'Aksum Obelisk',
      'url': 'https://images.unsplash.com/photo-1590523277543-a94d2e4eb00b?auto=format&fit=crop&w=800&q=80',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.landmark != null) {
      final lm = widget.landmark!;
      _nameController.text = lm.name;
      _descriptionController.text = lm.description;
      _historyController.text = lm.history;
      _cityController.text = lm.city;
      _categoryController.text = lm.category;
      _imageUrlController.text = lm.imageUrl;
      _videoUrlController.text = lm.videoUrl;
      _galleryUrls = List.from(lm.galleryUrls);
      _site3dModelUrlController.text = lm.site3dModelUrl;
      _entranceFeeController.text = lm.entranceFee > 0 ? lm.entranceFee.toStringAsFixed(0) : '0';
      _latitudeController.text = lm.latitude.toString();
      _longitudeController.text = lm.longitude.toString();
      _locationPicked = true;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_locationPicked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a location on the map first.')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final name = _nameController.text;
      final description = _descriptionController.text;
      final lat = double.parse(_latitudeController.text);
      final lng = double.parse(_longitudeController.text);
      final city = _cityController.text;
      final category = _categoryController.text;
      final imageUrl = _imageUrlController.text.trim();
      final videoUrl = DestinationVideoUtils.extractUrlFromInput(_videoUrlController.text);
      final galleryUrls = List<String>.from(_galleryUrls);
      final site3dModelUrl = Kiri3DModelUtils.extractUrlFromInput(_site3dModelUrlController.text);
      final entranceFee = double.tryParse(_entranceFeeController.text.trim()) ?? 0.0;
      final history = _historyController.text.trim();

      if (widget.id != null) {
        await FirestoreService().updateLandmark(
          id: widget.id!,
          name: name,
          description: description,
          latitude: lat,
          longitude: lng,
          city: city,
          category: category,
          imageUrl: imageUrl,
          entranceFee: entranceFee,
          site3dModelUrl: site3dModelUrl,
          videoUrl: videoUrl,
          galleryUrls: galleryUrls,
          history: history,
        );
      } else {
        await FirestoreService().addLandmark(
          name: name,
          description: description,
          latitude: lat,
          longitude: lng,
          city: city,
          category: category,
          imageUrl: imageUrl,
          entranceFee: entranceFee,
          site3dModelUrl: site3dModelUrl,
          videoUrl: videoUrl,
          galleryUrls: galleryUrls,
          history: history,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.id != null ? 'Landmark updated.' : 'Landmark saved successfully.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save landmark: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _historyController.dispose();
    _cityController.dispose();
    _categoryController.dispose();
    _imageUrlController.dispose();
    _galleryUrlInputController.dispose();
    _videoUrlController.dispose();
    _site3dModelUrlController.dispose();
    _entranceFeeController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  /// Lets the admin pick a photo from the device (camera or gallery), uploads
  /// it to Firebase Storage, and returns the download URL — or null on cancel.
  Future<String?> _pickAndUploadDevicePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;

    setState(() => _uploadingPhoto = true);
    try {
      final picked = await _storage.pickImage(source: source);
      if (picked == null) return null;
      final url = await _storage.uploadLandmarkImage(picked);
      return url;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo upload failed: $e')),
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _uploadMainPhoto() async {
    final url = await _pickAndUploadDevicePhoto();
    if (url != null && mounted) {
      setState(() => _imageUrlController.text = url);
    }
  }

  /// Renders an image that may be an http(s) URL or an embedded
  /// `data:image/...;base64,...` URI (used when Firebase Storage is offline).
  Widget _buildRemoteOrDataImage(
    String url, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    final bytes = StorageService.tryDecodeDataUri(url);
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _imageFallback(width, height),
      );
    }
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _imageFallback(width, height),
    );
  }

  Widget _imageFallback(double? width, double? height) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Center(child: Icon(Icons.broken_image_outlined)),
    );
  }

  Future<void> _uploadGalleryPhoto() async {
    final url = await _pickAndUploadDevicePhoto();
    if (url != null && mounted) {
      setState(() {
        if (!_galleryUrls.contains(url)) _galleryUrls.add(url);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: widget.id != null ? 'Edit Landmark' : 'Add Landmark',
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;
            
            return ListView(
              padding: EdgeInsets.all(isMobile ? 12 : 16),
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Landmark name',
                    prefixIcon: Icon(Icons.place),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                SizedBox(height: isMobile ? 10 : 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.description),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                SizedBox(height: isMobile ? 10 : 12),
                TextFormField(
                  controller: _historyController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'History / Story (spoken in AI history tour)',
                    hintText: 'Write the verified history of this place — it is narrated to tourists in the AI History slideshow and guided tour.',
                    prefixIcon: Icon(Icons.history_edu),
                    alignLabelWithHint: true,
                  ),
                ),
                SizedBox(height: isMobile ? 10 : 12),
                if (isMobile)
                  Column(
                    children: [
                      TextFormField(
                        controller: _cityController,
                        decoration: const InputDecoration(
                          labelText: 'City (e.g. Gondar, Lalibela)',
                          prefixIcon: Icon(Icons.location_city),
                        ),
                      ),
                      SizedBox(height: isMobile ? 10 : 12),
                      TextFormField(
                        controller: _categoryController,
                        decoration: const InputDecoration(
                          labelText: 'Category (e.g. heritage, nature)',
                          prefixIcon: Icon(Icons.category),
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _cityController,
                          decoration: const InputDecoration(
                            labelText: 'City (e.g. Gondar, Lalibela)',
                            prefixIcon: Icon(Icons.location_city),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _categoryController,
                          decoration: const InputDecoration(
                            labelText: 'Category (e.g. heritage, nature)',
                            prefixIcon: Icon(Icons.category),
                          ),
                        ),
                      ),
                    ],
                  ),
                SizedBox(height: isMobile ? 10 : 12),
                TextFormField(
                  controller: _entranceFeeController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Entrance / Admission Fee (ETB)',
                    hintText: 'e.g. 200 (or 0 for free entry)',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                    suffixText: 'ETB',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    if (double.tryParse(v.trim()) == null) return 'Please enter a valid amount';
                    return null;
                  },
                ),
                SizedBox(height: isMobile ? 14 : 16),
                // ── Photo / Image URL section ──────────────────────────
                Text('Tourist Place Photo', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                SizedBox(height: isMobile ? 6 : 8),
                TextFormField(
                  controller: _imageUrlController,
                  decoration: InputDecoration(
                    labelText: 'Photo URL (http:// or https://)',
                    prefixIcon: const Icon(Icons.photo_camera),
                    suffixIcon: _imageUrlController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _imageUrlController.clear()),
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                SizedBox(height: isMobile ? 6 : 8),
                if (_imageUrlController.text.trim().isNotEmpty)
                  Container(
                    height: isMobile ? 120 : 140,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildRemoteOrDataImage(
                      _imageUrlController.text.trim(),
                      fit: BoxFit.cover,
                    ),
                  ),
                SizedBox(height: isMobile ? 8 : 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.teal.shade700,
                      side: BorderSide(color: Colors.teal.shade300),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _uploadingPhoto ? null : _uploadMainPhoto,
                    icon: _uploadingPhoto
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file_rounded, size: 18),
                    label: Text(
                      _uploadingPhoto
                          ? 'Uploading photo…'
                          : 'Upload Photo from Device',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 6 : 8),
                const Text('Or pick a sample photo:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                SizedBox(height: isMobile ? 4 : 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _sampleImages.map((sample) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: const Icon(Icons.image, size: 16),
                          label: Text(sample['title']!, style: const TextStyle(fontSize: 11)),
                          onPressed: () {
                            setState(() {
                              _imageUrlController.text = sample['url']!;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                SizedBox(height: isMobile ? 14 : 16),
                // ── Additional Gallery Photos Section ─────────────────────
                Row(
                  children: [
                    const Icon(Icons.collections_rounded, color: Colors.teal, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Additional Place Photos (Carousel)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap the upload button to add photos from your device, or paste image URLs — tourists can swipe through them before arriving.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                SizedBox(height: isMobile ? 6 : 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _galleryUrlInputController,
                        decoration: const InputDecoration(
                          labelText: 'Gallery Image URL (https://...)',
                          prefixIcon: Icon(Icons.add_photo_alternate_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Upload photo from device',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.teal.shade50,
                        foregroundColor: Colors.teal.shade700,
                      ),
                      onPressed: _uploadingPhoto ? null : _uploadGalleryPhoto,
                      icon: _uploadingPhoto
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_file_rounded),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton.icon(
                      onPressed: () {
                        final url = _galleryUrlInputController.text.trim();
                        if (url.isEmpty) return;
                        if (!url.startsWith('http://') && !url.startsWith('https://')) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a valid http(s):// image URL.')),
                          );
                          return;
                        }
                        if (!_galleryUrls.contains(url)) {
                          setState(() {
                            _galleryUrls.add(url);
                            _galleryUrlInputController.clear();
                          });
                        }
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                if (_galleryUrls.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 76,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _galleryUrls.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final url = _galleryUrls[idx];
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _buildRemoteOrDataImage(
                                url,
                                width: 96,
                                height: 76,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => setState(() => _galleryUrls.removeAt(idx)),
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: Colors.black87,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
                SizedBox(height: isMobile ? 14 : 16),
                // ── Destination Preview Video Section ──────────────────────
                Row(
                  children: [
                    const Icon(Icons.ondemand_video_rounded, color: Colors.deepPurple, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Place Preview Video (MP4 / YouTube / Vimeo)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Optional walkthrough video URL shown inside the Google Maps-style destination sheet.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                SizedBox(height: isMobile ? 6 : 8),
                TextFormField(
                  controller: _videoUrlController,
                  validator: DestinationVideoUtils.validateAdminInput,
                  decoration: InputDecoration(
                    labelText: 'Video URL (YouTube, Vimeo, or .mp4/.webm)',
                    hintText: 'https://www.youtube.com/watch?v=... or https://.../tour.mp4',
                    prefixIcon: const Icon(Icons.play_circle_outline_rounded),
                    suffixIcon: _videoUrlController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _videoUrlController.clear()),
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_videoUrlController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Builder(
                    builder: (context) {
                      final type = DestinationVideoUtils.classifySource(_videoUrlController.text);
                      final isOk = type != DestinationVideoSourceType.invalid &&
                          type != DestinationVideoSourceType.none;
                      final label = switch (type) {
                        DestinationVideoSourceType.youtube => 'YouTube video detected (embed ready)',
                        DestinationVideoSourceType.vimeo => 'Vimeo video detected (embed ready)',
                        DestinationVideoSourceType.directVideo => 'Direct MP4/WebM video stream detected',
                        DestinationVideoSourceType.webEmbed => 'Web video link detected',
                        DestinationVideoSourceType.invalid => 'Enter a valid https:// video URL',
                        DestinationVideoSourceType.none => '',
                      };
                      return Row(
                        children: [
                          Icon(
                            isOk ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                            size: 16,
                            color: isOk ? Colors.green : Colors.orange,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isOk ? Colors.green.shade700 : Colors.orange.shade800,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
                SizedBox(height: isMobile ? 14 : 16),
                // ── 3D View of the Site Section ─────────────────────────────
                Row(
                  children: [
                    const Icon(Icons.view_in_ar_rounded, color: Colors.indigo, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '3D View of the Site (KIRI Engine)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Capture the landmark with KIRI Engine, then paste its 3D Share / Embed link or .glb/.gltf export URL below.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                SizedBox(height: isMobile ? 6 : 8),
                TextFormField(
                  controller: _site3dModelUrlController,
                  validator: Kiri3DModelUtils.validateAdminInput,
                  decoration: InputDecoration(
                    labelText: 'KIRI Engine 3D Link or .glb / .gltf URL',
                    hintText: 'https://www.kiriengine.app/share/...',
                    prefixIcon: const Icon(Icons.threed_rotation),
                    suffixIcon: _site3dModelUrlController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _site3dModelUrlController.clear()),
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_site3dModelUrlController.text.trim().isNotEmpty) ...[
                  SizedBox(height: isMobile ? 6 : 8),
                  Builder(
                    builder: (context) {
                      final normalized = Kiri3DModelUtils.extractUrlFromInput(_site3dModelUrlController.text);
                      final sourceType = Kiri3DModelUtils.classifySource(normalized);
                      final isPlaceholder = Kiri3DModelUtils.isPlaceholderDemoUrl(normalized);
                      final isValid = !isPlaceholder &&
                          (sourceType == Kiri3dSourceType.kiriShareOrWebViewer ||
                              sourceType == Kiri3dSourceType.directGlbModel);
                      return Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  isValid ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                                  size: 16,
                                  color: isValid ? Colors.green : Colors.orange,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    isPlaceholder
                                        ? 'Placeholder sample link detected. Paste a real KIRI Engine link.'
                                        : sourceType == Kiri3dSourceType.directGlbModel
                                            ? 'Direct .GLB / .GLTF 3D model detected'
                                            : sourceType == Kiri3dSourceType.kiriShareOrWebViewer
                                                ? (Kiri3DModelUtils.isKiriEngineUrl(normalized)
                                                    ? 'KIRI Engine 3D scene link detected'
                                                    : 'Interactive 3D viewer link detected')
                                                : 'Enter a valid https:// KIRI Engine or .glb link',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isValid ? Colors.green.shade700 : Colors.orange.shade800,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isValid)
                            TextButton.icon(
                              onPressed: () {
                                final previewLm = Landmark(
                                  id: widget.id ?? 'preview',
                                  name: _nameController.text.trim().isNotEmpty
                                      ? _nameController.text.trim()
                                      : 'Landmark 3D Preview',
                                  description: _descriptionController.text.trim(),
                                  latitude: double.tryParse(_latitudeController.text.trim()) ?? 0,
                                  longitude: double.tryParse(_longitudeController.text.trim()) ?? 0,
                                  city: _cityController.text.trim(),
                                  category: _categoryController.text.trim(),
                                  imageUrl: _imageUrlController.text.trim(),
                                  site3dModelUrl: normalized,
                                );
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => Heritage3DExplorerPage(landmark: previewLm),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.visibility_outlined, size: 16),
                              label: const Text('Preview 3D', style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      );
                    },
                  ),
                ],

                SizedBox(height: isMobile ? 14 : 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_locationPicked)
                      Container(
                        padding: EdgeInsets.all(isMobile ? 10 : 12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Selected location', style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(height: isMobile ? 3 : 4),
                            Text('Latitude: ${_latitudeController.text}'),
                            Text('Longitude: ${_longitudeController.text}'),
                          ],
                        ),
                      )
                    else
                      const Text('No location selected yet. Tap the button below to pick a place on the map.'),
                    SizedBox(height: isMobile ? 6 : 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        LatLng? init;
                        if (_locationPicked) {
                          final lat = double.tryParse(_latitudeController.text);
                          final lng = double.tryParse(_longitudeController.text);
                          if (lat != null && lng != null) {
                            init = LatLng(lat, lng);
                          }
                        }
                        final result = await Navigator.of(context).push<LatLng>(
                          MaterialPageRoute(
                            builder: (_) => MapPickerPage(initialPosition: init),
                          ),
                        );
                        if (result != null) {
                          _latitudeController.text = result.latitude.toStringAsFixed(6);
                          _longitudeController.text = result.longitude.toStringAsFixed(6);
                          _locationPicked = true;
                          if (mounted) setState(() {});
                        }
                      },
                      icon: const Icon(Icons.map),
                      label: Text(_locationPicked ? 'Change location on map' : 'Pick location on map'),
                    ),
                  ],
                ),
                SizedBox(height: isMobile ? 18 : 20),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save),
                  label: Text(_saving ? 'Saving...' : 'Save Landmark'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ─── Admin: Manage Users & Roles ──────────────────────────────────────────────
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final FirestoreService _fs = FirestoreService();
  bool _loading = true;
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    _users = await _fs.listUsers();
    setState(() => _loading = false);
  }

  Future<void> _setRole(String uid, String role) async {
    await _fs.setUserRole(uid, role);
    await _loadUsers();
  }

  String _normalizeRole(String? role) {
    if (role == null) return 'tourist';
    final validRoles = ['tourist', 'tour_guide', 'provider', 'admin'];
    if (validRoles.contains(role)) return role;
    return 'tourist'; // Default to tourist if role is invalid
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Manage Users & Roles',
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;
                
                return ListView.builder(
                  itemCount: _users.length,
                  itemBuilder: (context, i) {
                    final u = _users[i];
                    final currentRole = _normalizeRole(u['role'] as String?);
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: isMobile
                          ? Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: Colors.teal.shade50,
                                        child: Text(
                                          ((u['name'] as String?) ?? (u['email'] as String?) ?? 'U')
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold, color: Colors.teal.shade800),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              (u['name'] as String?)?.isNotEmpty == true
                                                  ? u['name']
                                                  : (u['email'] ?? 'Unknown'),
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            Text(
                                              u['email'] ?? '',
                                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    value: currentRole,
                                    decoration: InputDecoration(
                                      labelText: 'Role',
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    items: const [
                                      DropdownMenuItem(value: 'tourist',    child: Text('🧭 Tourist')),
                                      DropdownMenuItem(value: 'tour_guide', child: Text('🗺️ Tour Guide')),
                                      DropdownMenuItem(value: 'provider',   child: Text('🏢 Provider')),
                                      DropdownMenuItem(value: 'admin',      child: Text('👑 Admin')),
                                    ],
                                    onChanged: (v) async {
                                      if (v != null) await _setRole(u['uid'] as String, v);
                                    },
                                  ),
                                ],
                              ),
                            )
                          : ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.teal.shade50,
                                child: Text(
                                  ((u['name'] as String?) ?? (u['email'] as String?) ?? 'U')
                                      .substring(0, 1)
                                      .toUpperCase(),
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold, color: Colors.teal.shade800),
                                ),
                              ),
                              title: Text(
                                (u['name'] as String?)?.isNotEmpty == true
                                    ? u['name']
                                    : (u['email'] ?? 'Unknown'),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(u['email'] ?? ''),
                              trailing: DropdownButton<String>(
                                value: currentRole,
                                underline: const SizedBox(),
                                items: const [
                                  DropdownMenuItem(value: 'tourist',    child: Text('🧭 Tourist')),
                                  DropdownMenuItem(value: 'tour_guide', child: Text('🗺️ Tour Guide')),
                                  DropdownMenuItem(value: 'provider',   child: Text('🏢 Provider')),
                                  DropdownMenuItem(value: 'admin',      child: Text('👑 Admin')),
                                ],
                                onChanged: (v) async {
                                  if (v != null) await _setRole(u['uid'] as String, v);
                                },
                              ),
                            ),
                    );
                  },
                );
              },
            ),
    );
  }
}
