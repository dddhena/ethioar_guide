import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../l10n/l10n_context.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/landmark.dart';
import 'map_picker.dart';
import 'admin_pages.dart'; // Import AddLandmarkPage
import 'nearby_landmarks_page.dart';

class LandmarksPage extends StatefulWidget {
  const LandmarksPage({super.key});

  @override
  State<LandmarksPage> createState() => _LandmarksPageState();
}

class _LandmarksPageState extends State<LandmarksPage> {
  final FirestoreService _fs = FirestoreService();
  final AuthService _auth = AuthService();
  bool _loading = true;
  List<Landmark> _landmarks = [];
  String _role = 'user';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      _role = await _fs.getUserRole(uid);
    }
    _landmarks = await _fs.fetchLandmarks();
    setState(() => _loading = false);
  }

  Future<void> _delete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.confirmDeleteTitle),
        content: Text(context.l10n.confirmDeleteLandmark),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(context.l10n.commonCancel)),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(context.l10n.commonDelete)),
        ],
      ),
    );

    if (ok == true) {
      await _fs.deleteLandmark(id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.landmarkManagement),
        actions: [
          IconButton(
            icon: const Icon(Icons.near_me),
            tooltip: context.l10n.viewNearbyLandmarks,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NearbyLandmarksPage()),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_role == 'admin')
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(context.l10n.addNewLandmark),
                      onPressed: () async {
                        final res = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const AddLandmarkPage()));
                        if (res == true) await _load();
                      },
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      itemCount: _landmarks.length,
                      itemBuilder: (context, i) {
                        final lm = _landmarks[i];
                        return Card(
                          child: ListTile(
                            title: Text(lm.name),
                            subtitle: Text(lm.description),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.map),
                                  tooltip: context.l10n.viewOnMap,
                                  onPressed: () {
                                    Navigator.of(context).push(MaterialPageRoute(
                                      builder: (_) => MapPickerPage(
                                        initialPosition: LatLng(lm.latitude, lm.longitude),
                                        readOnly: true,
                                      ),
                                    ));
                                  },
                                ),
                                if (_role == 'admin') ...[
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    tooltip: context.l10n.commonEdit,
                                    onPressed: () async {
                                      final res = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => AddLandmarkPage(landmark: lm, id: lm.id)));
                                      if (res == true) await _load();
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete),
                                    tooltip: context.l10n.commonDelete,
                                    onPressed: () => _delete(lm.id),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
        floatingActionButton: null,
    );
  }
}
