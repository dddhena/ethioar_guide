import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/landmark.dart';
import 'navigation_guidance_engine.dart';

/// Result of an en-route attraction detection.
class EnRouteDiscovery {
  final Landmark landmark;

  /// Straight-line distance from the user's current position to the landmark.
  final double distanceFromUserMeters;

  /// How far ahead along the route polyline the landmark sits (0 = at user).
  final double distanceAlongRouteMeters;

  /// Distance from the landmark to the nearest route polyline vertex.
  final double distanceToRouteMeters;

  const EnRouteDiscovery({
    required this.landmark,
    required this.distanceFromUserMeters,
    required this.distanceAlongRouteMeters,
    required this.distanceToRouteMeters,
  });
}

/// Detects tourist attractions the traveller is passing on the way to their
/// chosen destination, plus the nearest attraction to the user's live position.
///
/// Pure logic service — the navigation page owns prompting and user preference;
/// this class only answers "what is near the route / near me right now".
class JourneyLandmarkScanner {
  JourneyLandmarkScanner._();

  /// Builds cumulative along-route distances (meters from polyline start) for
  /// every vertex. Cache per route; recompute only when the route changes.
  static List<double> routeCumulativeDistances(List<LatLng> polyline) {
    final cum = List<double>.filled(polyline.length, 0.0);
    for (int i = 1; i < polyline.length; i++) {
      cum[i] = cum[i - 1] +
          NavigationGuidanceEngine.distanceMeters(polyline[i - 1], polyline[i]);
    }
    return cum;
  }

  /// Index of the polyline vertex closest to [pos].
  static int nearestVertexIndex(LatLng pos, List<LatLng> polyline) {
    var best = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < polyline.length; i++) {
      final d = NavigationGuidanceEngine.distanceMeters(pos, polyline[i]);
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  static bool _isDestination(Landmark lm, LatLng destination) {
    return NavigationGuidanceEngine.distanceMeters(
          LatLng(lm.latitude, lm.longitude),
          destination,
        ) <=
        150.0;
  }

  /// Attractions whose location sits within [corridorRadiusMeters] of the route
  /// corridor and within [aheadWindowMeters] ahead of the user's progress along
  /// the polyline. Results are ordered by along-route distance (soonest first).
  static List<EnRouteDiscovery> detectPassingLandmarks({
    required LatLng currentPos,
    required List<LatLng> routePolyline,
    required List<double> routeCumDistances,
    required List<Landmark> landmarks,
    required LatLng destination,
    required Set<String> excludedIds,
    double corridorRadiusMeters = 60.0,
    double aheadWindowMeters = 800.0,
    double behindToleranceMeters = 40.0,
  }) {
    if (routePolyline.length < 2 || landmarks.isEmpty) return const [];

    final currentIdx = nearestVertexIndex(currentPos, routePolyline);
    final currentAlong = routeCumDistances[currentIdx];
    final results = <EnRouteDiscovery>[];

    for (final lm in landmarks) {
      if (excludedIds.contains(lm.id)) continue;
      if (_isDestination(lm, destination)) continue;

      final lmPos = LatLng(lm.latitude, lm.longitude);
      var bestIdx = -1;
      var bestDist = double.infinity;
      for (var i = 0; i < routePolyline.length; i++) {
        final d = NavigationGuidanceEngine.distanceMeters(lmPos, routePolyline[i]);
        if (d < bestDist) {
          bestDist = d;
          bestIdx = i;
        }
      }
      if (bestIdx < 0 || bestDist > corridorRadiusMeters) continue;

      final alongDelta = routeCumDistances[bestIdx] - currentAlong;
      if (alongDelta < -behindToleranceMeters ||
          alongDelta > aheadWindowMeters) {
        continue;
      }

      results.add(EnRouteDiscovery(
        landmark: lm,
        distanceFromUserMeters:
            NavigationGuidanceEngine.distanceMeters(currentPos, lmPos),
        distanceAlongRouteMeters: alongDelta < 0 ? 0.0 : alongDelta,
        distanceToRouteMeters: bestDist,
      ));
    }

    results.sort((a, b) =>
        a.distanceAlongRouteMeters.compareTo(b.distanceAlongRouteMeters));
    return results;
  }

  /// The single nearest attraction to the user's live position, within
  /// [maxRadiusKm], excluding already-handled landmarks and the destination.
  static Landmark? nearestAttraction({
    required LatLng currentPos,
    required List<Landmark> landmarks,
    required LatLng destination,
    required Set<String> excludedIds,
    double maxRadiusKm = 1.5,
  }) {
    Landmark? best;
    var bestKm = maxRadiusKm;

    for (final lm in landmarks) {
      if (excludedIds.contains(lm.id)) continue;
      if (_isDestination(lm, destination)) continue;

      final km = NavigationGuidanceEngine.distanceMeters(
            currentPos,
            LatLng(lm.latitude, lm.longitude),
          ) /
          1000.0;
      if (km < bestKm) {
        bestKm = km;
        best = lm;
      }
    }
    return best;
  }
}
