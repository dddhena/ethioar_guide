import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../utils/web_helpers.dart';

import '../l10n/l10n_context.dart';
import '../models/landmark.dart';
import '../services/firestore_service.dart';
import '../services/journey_preference_service.dart';
import '../services/location_service.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/smart_image.dart';
import '../widgets/snackbar_helper.dart';
import 'camera_preview.dart';
import 'map_picker.dart';
import 'navigation/route_preview_page.dart';

class NearbyLandmarksPage extends StatefulWidget {
  final LatLng? initialLocation;
  final String? initialLocationName;

  const NearbyLandmarksPage({
    super.key,
    this.initialLocation,
    this.initialLocationName,
  });

  @override
  State<NearbyLandmarksPage> createState() => _NearbyLandmarksPageState();
}

class _NearbyLandmarksPageState extends State<NearbyLandmarksPage> {
  final FirestoreService _fs = FirestoreService();

  // Current reference location
  late double _currentLat;
  late double _currentLon;
  late String _locationName;
  bool _isGpsLocation = false;

  // Filters and state
  double? _selectedRadiusKm = 150.0; // Default 150 km
  bool _loading = true;
  List<Landmark> _allLandmarks = [];
  List<NearbyLandmark> _nearbyLandmarks = [];

  final List<double?> _radiusOptions = [25.0, 50.0, 150.0, 500.0, null];

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _currentLat = widget.initialLocation!.latitude;
      _currentLon = widget.initialLocation!.longitude;
      _locationName = widget.initialLocationName ?? 'Selected Location';
      _isGpsLocation = false;
    } else {
      _currentLat = LocationService.currentLatLng.latitude;
      _currentLon = LocationService.currentLatLng.longitude;
      _locationName = LocationService.isUsingCustomLocation
          ? LocationService.currentLocationName
          : 'My Location (${LocationService.currentLocationName})';
      _isGpsLocation = !LocationService.isUsingCustomLocation;
      _detectCurrentLocation();
    }
    _loadLandmarks();
  }

  Future<void> _detectCurrentLocation() async {
    final pos = await LocationService.getCurrentPositionWeb(forceRefresh: true);
    if (pos != null && mounted && !LocationService.isUsingCustomLocation) {
      setState(() {
        _currentLat = pos['latitude']!;
        _currentLon = pos['longitude']!;
        _locationName = 'My Location (${LocationService.currentLocationName})';
        _isGpsLocation = true;
      });
      _recalculateNearby();
    }
  }

  Future<void> _loadLandmarks() async {
    setState(() => _loading = true);
    _allLandmarks = await _fs.fetchLandmarks();
    _recalculateNearby();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _recalculateNearby() {
    _nearbyLandmarks = LocationService.getNearbyLandmarks(
      currentLat: _currentLat,
      currentLon: _currentLon,
      landmarks: _allLandmarks,
      maxRadiusKm: _selectedRadiusKm,
    );
  }

  void _openGoogleMapsNavigation(double lat, double lon) {
    final url = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lon';
    if (kIsWeb) {
      openWebUrl(url);
    } else {
      SnackbarHelper.show(context, context.l10n.nearbyNavigating('$lat', '$lon'));
    }
  }

  void _showLocationPickerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n.nearbyChooseLocation,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.teal.shade50,
                    child: Icon(Icons.my_location, color: Colors.teal.shade800),
                  ),
                  title: Text(context.l10n.nearbyUseGps, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(context.l10n.nearbyDetectLocation(LocationService.currentLocationName)),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    LocationService.resetToLiveGps();
                    await _detectCurrentLocation();
                  },
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade50,
                    child: Icon(Icons.map, color: Colors.blue.shade800),
                  ),
                  title: Text(context.l10n.nearbyPickMap, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(context.l10n.nearbyPickMapHint),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final selected = await Navigator.of(context).push<LatLng>(
                      MaterialPageRoute(
                        builder: (_) => MapPickerPage(
                          initialPosition: LatLng(_currentLat, _currentLon),
                        ),
                      ),
                    );
                    if (selected != null && mounted) {
                      final nearest = LocationService.getNearestCity(selected.latitude, selected.longitude);
                      final name = context.l10n.nearbyCustomPin(nearest.name);
                      LocationService.setFlexibleLocation(selected, name);
                      setState(() {
                        _currentLat = selected.latitude;
                        _currentLon = selected.longitude;
                        _locationName = name;
                        _isGpsLocation = false;
                        _recalculateNearby();
                      });
                    }
                  },
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                  child: Text(
                    context.l10n.nearbyCitiesHeader,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: LocationService.ethiopianCities.length,
                    itemBuilder: (context, i) {
                      final city = LocationService.ethiopianCities[i];
                      final isSelected = _locationName == city.name;
                      return ListTile(
                        leading: Icon(
                          isSelected ? Icons.radio_button_checked : Icons.location_city,
                          color: isSelected ? Colors.teal : Colors.grey.shade600,
                        ),
                        title: Text(city.name, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                        subtitle: Text(city.description),
                        trailing: Text(
                          '${city.latitude.toStringAsFixed(2)}, ${city.longitude.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          final cityLatLng = LatLng(city.latitude, city.longitude);
                          LocationService.setFlexibleLocation(cityLatLng, city.name);
                          setState(() {
                            _currentLat = city.latitude;
                            _currentLon = city.longitude;
                            _locationName = city.name;
                            _isGpsLocation = false;
                            _recalculateNearby();
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.nearbyTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: context.l10n.nearbyRefresh,
          onPressed: _loadLandmarks,
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLocationBanner(),
                const SizedBox(height: 12),
                _buildRadiusFilterBar(),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _nearbyLandmarks.isEmpty
                            ? context.l10n.nearbyNoLandmarks
                            : context.l10n.nearbyFoundCount(_nearbyLandmarks.length),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      if (_nearbyLandmarks.isNotEmpty)
                        Text(
                          context.l10n.nearbySortedByDistance,
                          style: TextStyle(fontSize: 12, color: Colors.teal.shade700, fontStyle: FontStyle.italic),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: _nearbyLandmarks.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          itemCount: _nearbyLandmarks.length,
                          itemBuilder: (context, i) {
                            return _buildNearbyLandmarkCard(_nearbyLandmarks[i]);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildLocationBanner() {
    return Card(
      elevation: 2,
      color: Colors.teal.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.teal.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.teal.shade700,
              radius: 20,
              child: Icon(
                _isGpsLocation ? Icons.my_location : Icons.location_on,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        context.l10n.nearbyExploringNear,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                      Text(
                        _isGpsLocation
                            ? context.l10n.nearbyMyLocation(LocationService.currentLocationName)
                            : _locationName,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.teal),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'GPS: ${_currentLat.toStringAsFixed(4)}, ${_currentLon.toStringAsFixed(4)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                foregroundColor: Colors.teal.shade800,
                side: BorderSide(color: Colors.teal.shade400),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.tune, size: 16),
              label: Text(context.l10n.nearbyChange, style: const TextStyle(fontSize: 12)),
              onPressed: _showLocationPickerSheet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadiusFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _radiusOptions.map((radius) {
          final isSelected = _selectedRadiusKm == radius;
          final label = radius == null
              ? context.l10n.nearbyRadiusAll
              : context.l10n.nearbyRadiusKm(radius.toInt());

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(label),
              selected: isSelected,
              selectedColor: Colors.teal.shade700,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.teal.shade900,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              backgroundColor: Colors.grey.shade100,
              onSelected: (bool selected) {
                if (selected) {
                  setState(() {
                    _selectedRadiusKm = radius;
                    _recalculateNearby();
                  });
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  void _openRoutePreview(Landmark lm) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoutePreviewPage(
          destinationLandmark: lm,
          destinationTitle: lm.name,
          customStartLocation: LatLng(_currentLat, _currentLon),
          contextMode: JourneyPreferenceService.instance.isGuidedMode
              ? JourneyContext.guidedJourney
              : JourneyContext.arDiscovery,
        ),
      ),
    );
  }

  Widget _buildNearbyLandmarkCard(NearbyLandmark item) {
    final lm = item.landmark;
    final hasVideo = lm.videoUrl.trim().isNotEmpty;
    final has3d = lm.site3dModelUrl.trim().isNotEmpty;
    final photoCount = (lm.imageUrl.trim().isNotEmpty ? 1 : 0) + lm.galleryUrls.length;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: () => _openRoutePreview(lm),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (lm.imageUrl.trim().isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SmartImage(
                        url: lm.imageUrl.trim(),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 64,
                          height: 64,
                          color: Colors.teal.shade50,
                          child: const Icon(Icons.place, color: Colors.teal),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lm.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lm.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.teal.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.place, size: 14, color: Colors.teal),
                        const SizedBox(width: 4),
                        Text(
                          item.formattedDistance,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.teal.shade900),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      context.l10n.nearbyDirection(item.direction),
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Colors.grey.shade800),
                    ),
                  ),
                  if (photoCount > 0)
                    _mediaBadge(Icons.photo_library_outlined, context.l10n.nearbyPhotoCount(photoCount), Colors.teal),
                  if (hasVideo)
                    _mediaBadge(Icons.play_circle_outline, context.l10n.nearbyVideo, Colors.deepPurple),
                  if (has3d)
                    _mediaBadge(Icons.view_in_ar_rounded, '3D', Colors.amber.shade800),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!JourneyPreferenceService.instance.isGuidedMode) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.explore, size: 14),
                      label: Text(context.l10n.nearbyArView, style: const TextStyle(fontSize: 11)),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CameraPreviewPage(initialLandmark: lm),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.map, size: 14),
                    label: Text(context.l10n.nearbyMap, style: const TextStyle(fontSize: 11)),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MapPickerPage(
                            initialPosition: LatLng(lm.latitude, lm.longitude),
                            readOnly: true,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.route_rounded, size: 14),
                    label: Text(context.l10n.nearbyPreviewAr, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    onPressed: () => _openRoutePreview(lm),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mediaBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.explore_off, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              context.l10n.nearbyEmptyTitle(
                _selectedRadiusKm != null
                    ? context.l10n.nearbyRadiusKm(_selectedRadiusKm!.toInt())
                    : context.l10n.nearbyAnyDistance,
                _isGpsLocation
                    ? context.l10n.nearbyMyLocation(LocationService.currentLocationName)
                    : _locationName,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.nearbyEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _selectedRadiusKm = null; // Show all
                      _recalculateNearby();
                    });
                  },
                  child: Text(context.l10n.nearbyShowAll),
                ),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _currentLat = 12.0319;
                      _currentLon = 39.0476;
                      _locationName = 'Lalibela';
                      _isGpsLocation = false;
                      _selectedRadiusKm = 150.0;
                      _recalculateNearby();
                    });
                  },
                  child: Text(context.l10n.nearbyExploreLalibela),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
