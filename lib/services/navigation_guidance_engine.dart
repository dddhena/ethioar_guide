import 'dart:math' as math;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'location_service.dart';
import 'routing_service.dart';

class PolylineProjection {
  final LatLng closestPoint;
  final double distanceToRoadMeters;
  final int segmentIndex;
  final double remainingRouteMeters;
  final double forwardRoadBearing;

  const PolylineProjection({
    required this.closestPoint,
    required this.distanceToRoadMeters,
    required this.segmentIndex,
    required this.remainingRouteMeters,
    required this.forwardRoadBearing,
  });
}

class GuidanceDecision {
  final int activeStepIndex;
  final double remainingDistanceMeters;
  final bool isOffRoad;
  final double distanceToRoadMeters;
  final ManeuverType maneuver;
  final String instruction;
  final String voicePrompt;
  final String promptKey;
  final bool interruptSpeech;
  final bool isWrongDirection;
  final bool isMoveBackward;
  final bool justJoinedRoad;
  final double targetBearingDegrees;
  final double relativeTurnDegrees;
  final bool shouldRecalculate;

  const GuidanceDecision({
    required this.activeStepIndex,
    required this.remainingDistanceMeters,
    required this.isOffRoad,
    required this.distanceToRoadMeters,
    required this.maneuver,
    required this.instruction,
    required this.voicePrompt,
    required this.promptKey,
    required this.interruptSpeech,
    required this.isWrongDirection,
    required this.isMoveBackward,
    required this.justJoinedRoad,
    required this.targetBearingDegrees,
    required this.relativeTurnDegrees,
    required this.shouldRecalculate,
  });
}

class NavigationGuidanceEngine {
  static double distanceMeters(LatLng a, LatLng b) {
    return LocationService.calculateDistanceKm(
          a.latitude,
          a.longitude,
          b.latitude,
          b.longitude,
        ) *
        1000.0;
  }

  static double calculateBearing(LatLng start, LatLng end) {
    final startLat = start.latitude * (math.pi / 180.0);
    final startLon = start.longitude * (math.pi / 180.0);
    final endLat = end.latitude * (math.pi / 180.0);
    final endLon = end.longitude * (math.pi / 180.0);

    final dLon = endLon - startLon;
    final y = math.sin(dLon) * math.cos(endLat);
    final x = math.cos(startLat) * math.sin(endLat) -
        math.sin(startLat) * math.cos(endLat) * math.cos(dLon);

    final radians = math.atan2(y, x);
    return (radians * (180.0 / math.pi) + 360.0) % 360.0;
  }

  /// Signed turn angle in [-180, 180]. Positive = turn right, negative = turn left.
  static double signedHeadingDelta(double currentHeadingDeg, double targetBearingDeg) {
    var diff = (targetBearingDeg - currentHeadingDeg) % 360.0;
    if (diff > 180.0) diff -= 360.0;
    if (diff < -180.0) diff += 360.0;
    return diff;
  }

  static String compassDirection(double bearingDeg) {
    const dirs = [
      'north',
      'northeast',
      'east',
      'southeast',
      'south',
      'southwest',
      'west',
      'northwest',
    ];
    final normalized = (bearingDeg % 360 + 360) % 360;
    final idx = ((normalized + 22.5) / 45.0).floor() % 8;
    return dirs[idx];
  }

  static ({ManeuverType maneuver, String turnWord}) relativeDirectionFromDelta(
    double signedDeltaDeg,
  ) {
    final absD = signedDeltaDeg.abs();
    if (absD < 22.5) {
      return (maneuver: ManeuverType.offRoadConnect, turnWord: 'straight ahead');
    }
    if (absD < 60.0) {
      return signedDeltaDeg > 0
          ? (maneuver: ManeuverType.turnSlightRight, turnWord: 'slightly right')
          : (maneuver: ManeuverType.turnSlightLeft, turnWord: 'slightly left');
    }
    if (absD < 130.0) {
      return signedDeltaDeg > 0
          ? (maneuver: ManeuverType.turnRight, turnWord: 'to your right')
          : (maneuver: ManeuverType.turnLeft, turnWord: 'to your left');
    }
    return (maneuver: ManeuverType.uTurn, turnWord: 'behind you (turn around)');
  }

  /// Projects [current] onto every segment of [polyline] so off-road distance,
  /// forward tangent bearing, and exact remaining distance along the road stay accurate.
  static PolylineProjection projectOntoPolyline(
    LatLng current,
    List<LatLng> polyline,
  ) {
    if (polyline.isEmpty) {
      return PolylineProjection(
        closestPoint: current,
        distanceToRoadMeters: 0.0,
        segmentIndex: 0,
        remainingRouteMeters: 0.0,
        forwardRoadBearing: 0.0,
      );
    }
    if (polyline.length == 1) {
      final d = distanceMeters(current, polyline.first);
      return PolylineProjection(
        closestPoint: polyline.first,
        distanceToRoadMeters: d,
        segmentIndex: 0,
        remainingRouteMeters: d,
        forwardRoadBearing: calculateBearing(current, polyline.first),
      );
    }

    const metersPerDegLat = 111320.0;
    final cosLat = math.cos(current.latitude * math.pi / 180.0).clamp(0.1, 1.0);
    final metersPerDegLon = metersPerDegLat * cosLat;

    double bestDist = double.infinity;
    LatLng bestPoint = polyline.first;
    int bestSegIdx = 0;

    for (int i = 0; i < polyline.length - 1; i++) {
      final a = polyline[i];
      final b = polyline[i + 1];

      final ax = (a.longitude - current.longitude) * metersPerDegLon;
      final ay = (a.latitude - current.latitude) * metersPerDegLat;
      final bx = (b.longitude - current.longitude) * metersPerDegLon;
      final by = (b.latitude - current.latitude) * metersPerDegLat;

      final dx = bx - ax;
      final dy = by - ay;
      final lenSq = dx * dx + dy * dy;

      final t = lenSq <= 1e-9
          ? 0.0
          : (-(ax * dx + ay * dy) / lenSq).clamp(0.0, 1.0);

      final projLat = a.latitude + t * (b.latitude - a.latitude);
      final projLon = a.longitude + t * (b.longitude - a.longitude);
      final candidate = LatLng(projLat, projLon);
      final dist = distanceMeters(current, candidate);

      if (dist < bestDist) {
        bestDist = dist;
        bestPoint = candidate;
        bestSegIdx = i;
      }
    }

    // Remaining distance along the road from projected point to polyline end
    double remainingMeters = distanceMeters(bestPoint, polyline[bestSegIdx + 1]);
    for (int i = bestSegIdx + 1; i < polyline.length - 1; i++) {
      remainingMeters += distanceMeters(polyline[i], polyline[i + 1]);
    }
    if (bestDist > 15.0) {
      remainingMeters += bestDist;
    }

    // Forward road bearing using next distinct vertex ahead along the path
    LatLng aheadTarget = polyline[bestSegIdx + 1];
    for (int i = bestSegIdx + 1; i < polyline.length; i++) {
      if (distanceMeters(bestPoint, polyline[i]) >= 4.0) {
        aheadTarget = polyline[i];
        break;
      }
    }
    final roadBearing = calculateBearing(bestPoint, aheadTarget);

    return PolylineProjection(
      closestPoint: bestPoint,
      distanceToRoadMeters: bestDist,
      segmentIndex: bestSegIdx,
      remainingRouteMeters: remainingMeters,
      forwardRoadBearing: roadBearing,
    );
  }

  static int nearestPolylineVertexIndex(LatLng point, List<LatLng> polyline) {
    if (polyline.isEmpty) return 0;
    int bestIdx = 0;
    double bestDist = double.infinity;
    for (int i = 0; i < polyline.length; i++) {
      final d = distanceMeters(point, polyline[i]);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  /// Advances step index monotonically along the route based on both polyline
  /// progression and proximity to maneuver locations so guidance never stays
  /// stuck at step 0 ("where the road starts").
  static int resolveActiveStepIndex({
    required int previousStepIndex,
    required int projectedSegmentIndex,
    required LatLng currentPos,
    required List<RouteStep> steps,
    required List<LatLng> polyline,
  }) {
    if (steps.isEmpty) return 0;
    if (steps.length == 1) return 0;

    int candidate = previousStepIndex.clamp(0, steps.length - 1);

    for (int i = candidate; i < steps.length - 1; i++) {
      final step = steps[i];
      final stepVertexIdx = nearestPolylineVertexIndex(step.location, polyline);
      final distToStep = distanceMeters(currentPos, step.location);

      final passedVertex = projectedSegmentIndex > stepVertexIdx;
      final movedPastDepartOrAccess =
          (step.maneuverType == ManeuverType.offRoadConnect ||
              step.maneuverType == ManeuverType.depart) &&
          projectedSegmentIndex >= stepVertexIdx &&
          distToStep >= 12.0;

      if (distToStep < 18.0 || passedVertex || movedPastDepartOrAccess) {
        candidate = i + 1;
      } else {
        break;
      }
    }

    return candidate;
  }

  static bool isTurnManeuver(ManeuverType m) =>
      m == ManeuverType.turnRight ||
      m == ManeuverType.turnLeft ||
      m == ManeuverType.turnSlightRight ||
      m == ManeuverType.turnSlightLeft ||
      m == ManeuverType.turnSharpRight ||
      m == ManeuverType.turnSharpLeft ||
      m == ManeuverType.roundabout ||
      m == ManeuverType.fork;

  /// Computes complete visual + voice guidance state for the current GPS fix.
  static GuidanceDecision evaluateGuidance({
    required LatLng currentPos,
    required double currentHeadingDegrees,
    required bool hasReliableHeading,
    required RouteResult route,
    required int previousStepIndex,
    required bool wasOffRoad,
    required bool hasReachedRoadOnce,
    int lastTurnedJunctionIndex = -1,
  }) {
    final projection = projectOntoPolyline(currentPos, route.polylinePoints);
    final steps = route.steps;
    final activeIdx = resolveActiveStepIndex(
      previousStepIndex: previousStepIndex,
      projectedSegmentIndex: projection.segmentIndex,
      currentPos: currentPos,
      steps: steps,
      polyline: route.polylinePoints,
    );

    final activeStep = steps.isNotEmpty
        ? steps[activeIdx.clamp(0, steps.length - 1)]
        : RouteStep(
            instruction: 'Continue toward destination',
            distanceMeters: projection.remainingRouteMeters,
            durationSeconds: 30,
            maneuverType: ManeuverType.continueStraight,
            location: route.endLocation,
          );

    final bool offRoad = projection.distanceToRoadMeters > 15.0;
    final bool shouldRecalc = hasReachedRoadOnce
        ? projection.distanceToRoadMeters > 55.0
        : projection.distanceToRoadMeters > 95.0;

    // 1. User is currently approaching the road (off-road -> road guidance)
    if (offRoad) {
      final roadBearing = calculateBearing(currentPos, projection.closestPoint);
      final relDelta = hasReliableHeading
          ? signedHeadingDelta(currentHeadingDegrees, roadBearing)
          : 0.0;
      final relDir = relativeDirectionFromDelta(relDelta);
      final compass = compassDirection(roadBearing);
      final roadDistRounded = projection.distanceToRoadMeters.round();
      final band = roadDistRounded > 60
          ? 'far'
          : (roadDistRounded > 28 ? 'mid' : 'near');

      final streetLabel = steps.firstWhere(
        (s) => s.streetName.isNotEmpty && s.maneuverType != ManeuverType.offRoadConnect,
        orElse: () => activeStep,
      ).streetName;
      final targetRoadLabel = streetLabel.isNotEmpty ? streetLabel : 'the road';

      final uiText = hasReliableHeading
          ? 'Go ${relDir.turnWord} ($roadDistRounded m) to join $targetRoadLabel'
          : 'Head $compass ($roadDistRounded m) to get onto $targetRoadLabel';
      final voiceText = hasReliableHeading
          ? 'Walk ${relDir.turnWord} $roadDistRounded meters to reach $targetRoadLabel.'
          : 'Head $compass $roadDistRounded meters to reach $targetRoadLabel.';

      return GuidanceDecision(
        activeStepIndex: activeIdx,
        remainingDistanceMeters: projection.remainingRouteMeters,
        isOffRoad: true,
        distanceToRoadMeters: projection.distanceToRoadMeters,
        maneuver: hasReliableHeading ? relDir.maneuver : ManeuverType.offRoadConnect,
        instruction: uiText,
        voicePrompt: voiceText,
        promptKey: 'offroad_${(hasReliableHeading ? relDir.maneuver.name : compass)}_$band',
        interruptSpeech: !wasOffRoad,
        isWrongDirection: false,
        isMoveBackward: false,
        justJoinedRoad: false,
        targetBearingDegrees: roadBearing,
        relativeTurnDegrees: relDelta,
        shouldRecalculate: shouldRecalc,
      );
    }

    // 2. Just transitioned from off-road onto the mapped road!
    final bool justJoined = wasOffRoad && projection.distanceToRoadMeters <= 15.0;
    final double forwardBearing = projection.forwardRoadBearing;
    final double headingDelta = hasReliableHeading
        ? signedHeadingDelta(currentHeadingDegrees, forwardBearing)
        : 0.0;

    if (justJoined) {
      final joinMsg = 'You are now on the road. ${activeStep.instruction}';
      return GuidanceDecision(
        activeStepIndex: activeIdx,
        remainingDistanceMeters: projection.remainingRouteMeters,
        isOffRoad: false,
        distanceToRoadMeters: projection.distanceToRoadMeters,
        maneuver: activeStep.maneuverType,
        instruction: joinMsg,
        voicePrompt: joinMsg,
        promptKey: 'joined_road_$activeIdx',
        interruptSpeech: true,
        isWrongDirection: false,
        isMoveBackward: false,
        justJoinedRoad: true,
        targetBearingDegrees: forwardBearing,
        relativeTurnDegrees: headingDelta,
        shouldRecalculate: false,
      );
    }

    // 3. Heading check (only when heading is genuinely moving/reliable)
    if (hasReliableHeading) {
      final absDelta = headingDelta.abs();
      if (absDelta >= 135.0) {
        return GuidanceDecision(
          activeStepIndex: activeIdx,
          remainingDistanceMeters: projection.remainingRouteMeters,
          isOffRoad: false,
          distanceToRoadMeters: projection.distanceToRoadMeters,
          maneuver: ManeuverType.uTurn,
          instruction: 'Make a U-turn to get back on route',
          voicePrompt: 'You are heading the opposite way. Please turn around.',
          promptKey: 'uturn_$activeIdx',
          interruptSpeech: true,
          isWrongDirection: false,
          isMoveBackward: true,
          justJoinedRoad: false,
          targetBearingDegrees: forwardBearing,
          relativeTurnDegrees: headingDelta,
          shouldRecalculate: shouldRecalc,
        );
      }
      if (absDelta >= 85.0) {
        return GuidanceDecision(
          activeStepIndex: activeIdx,
          remainingDistanceMeters: projection.remainingRouteMeters,
          isOffRoad: false,
          distanceToRoadMeters: projection.distanceToRoadMeters,
          maneuver: ManeuverType.wrongDirection,
          instruction: 'Wrong direction! Turn ${headingDelta > 0 ? 'right' : 'left'} toward route',
          voicePrompt: 'Wrong direction. Turn ${headingDelta > 0 ? 'right' : 'left'} onto the route.',
          promptKey: 'wrong_dir_${headingDelta > 0 ? 'r' : 'l'}_$activeIdx',
          interruptSpeech: true,
          isWrongDirection: true,
          isMoveBackward: false,
          justJoinedRoad: false,
          targetBearingDegrees: forwardBearing,
          relativeTurnDegrees: headingDelta,
          shouldRecalculate: shouldRecalc,
        );
      }
    }

    final distToStep = distanceMeters(currentPos, activeStep.location);
    final bool isTurn = isTurnManeuver(activeStep.maneuverType);

    // 4. Immediate turn prompt at junction (<= 14 meters)
    if (distToStep <= 14.0 && isTurn) {
      final msg = 'NOW: ${activeStep.instruction}';
      return GuidanceDecision(
        activeStepIndex: activeIdx,
        remainingDistanceMeters: projection.remainingRouteMeters,
        isOffRoad: false,
        distanceToRoadMeters: projection.distanceToRoadMeters,
        maneuver: activeStep.maneuverType,
        instruction: msg,
        voicePrompt: msg,
        promptKey: 'turn_now_$activeIdx',
        interruptSpeech: true,
        isWrongDirection: false,
        isMoveBackward: false,
        justJoinedRoad: false,
        targetBearingDegrees: forwardBearing,
        relativeTurnDegrees: headingDelta,
        shouldRecalculate: shouldRecalc,
      );
    }

    // 5. Turn anticipation warning (<= 45 meters)
    if (distToStep <= 45.0 && isTurn && lastTurnedJunctionIndex != activeIdx) {
      final meters = distToStep.round().clamp(15, 45);
      final msg = 'In $meters m, ${activeStep.instruction.toLowerCase()}';
      return GuidanceDecision(
        activeStepIndex: activeIdx,
        remainingDistanceMeters: projection.remainingRouteMeters,
        isOffRoad: false,
        distanceToRoadMeters: projection.distanceToRoadMeters,
        maneuver: activeStep.maneuverType,
        instruction: msg,
        voicePrompt: msg,
        promptKey: 'turn_soon_$activeIdx',
        interruptSpeech: false,
        isWrongDirection: false,
        isMoveBackward: false,
        justJoinedRoad: false,
        targetBearingDegrees: forwardBearing,
        relativeTurnDegrees: headingDelta,
        shouldRecalculate: shouldRecalc,
      );
    }

    // 6. Standard active road segment guidance
    final stepDistMeters = distToStep.round();
    final uiInstr = activeStep.instruction;
    final voiceInstr = (isTurn && stepDistMeters > 45 && stepDistMeters <= 300)
        ? 'Continue for $stepDistMeters meters, then ${activeStep.instruction.toLowerCase()}'
        : activeStep.instruction;

    return GuidanceDecision(
      activeStepIndex: activeIdx,
      remainingDistanceMeters: projection.remainingRouteMeters,
      isOffRoad: false,
      distanceToRoadMeters: projection.distanceToRoadMeters,
      maneuver: activeStep.maneuverType,
      instruction: uiInstr,
      voicePrompt: voiceInstr,
      promptKey: 'step_${activeIdx}_${activeStep.maneuverType.name}',
      interruptSpeech: false,
      isWrongDirection: false,
      isMoveBackward: false,
      justJoinedRoad: false,
      targetBearingDegrees: forwardBearing,
      relativeTurnDegrees: headingDelta,
      shouldRecalculate: shouldRecalc,
    );
  }
}
