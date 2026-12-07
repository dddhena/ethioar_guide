import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ethioar_guide/services/audio_narration_service.dart';
import 'package:ethioar_guide/services/navigation_guidance_engine.dart';
import 'package:ethioar_guide/services/routing_service.dart';

void main() {
  group('AudioNarrationService prompt gating & cooldown', () {
    final t0 = DateTime(2026, 12, 8, 12, 0, 0);

    test('never cuts off active speech mid-utterance for routine distance ticks', () {
      final shouldInterrupt = AudioNarrationService.shouldSpeakNavigationPrompt(
        isMuted: false,
        isCurrentlyPlaying: true,
        effectiveKey: 'step_1_continueStraight',
        lastSpokenKey: 'step_0_depart',
        lastSpokenTime: t0,
        now: t0.add(const Duration(seconds: 1)),
        force: false,
        interrupt: false,
      );
      expect(shouldInterrupt, isFalse);

      final urgentTurn = AudioNarrationService.shouldSpeakNavigationPrompt(
        isMuted: false,
        isCurrentlyPlaying: true,
        effectiveKey: 'turn_now_2',
        lastSpokenKey: 'step_1_continueStraight',
        lastSpokenTime: t0,
        now: t0.add(const Duration(seconds: 1)),
        interrupt: true,
      );
      expect(urgentTurn, isTrue);
    });

    test('applies 12s semantic promptKey cooldown and respects mute state', () {
      expect(
        AudioNarrationService.shouldSpeakNavigationPrompt(
          isMuted: true,
          isCurrentlyPlaying: false,
          effectiveKey: 'turn_now_2',
          lastSpokenKey: '',
          lastSpokenTime: null,
          now: t0,
          force: true,
        ),
        isFalse,
      );

      expect(
        AudioNarrationService.shouldSpeakNavigationPrompt(
          isMuted: false,
          isCurrentlyPlaying: false,
          effectiveKey: 'offroad_turnRight_mid',
          lastSpokenKey: 'offroad_turnRight_mid',
          lastSpokenTime: t0,
          now: t0.add(const Duration(seconds: 5)),
        ),
        isFalse,
      );

      expect(
        AudioNarrationService.shouldSpeakNavigationPrompt(
          isMuted: false,
          isCurrentlyPlaying: false,
          effectiveKey: 'offroad_turnRight_mid',
          lastSpokenKey: 'offroad_turnRight_mid',
          lastSpokenTime: t0,
          now: t0.add(const Duration(seconds: 13)),
        ),
        isTrue,
      );
    });
  });

  group('RoutingService & NavigationGuidanceEngine high-accuracy road guidance', () {
    const offRoadStart = LatLng(9.03000, 38.74000);
    const roadEntry = LatLng(9.03045, 38.74000); // ~50m north of offRoadStart
    const roadTurn = LatLng(9.03145, 38.74000); // ~111m further north
    const roadEnd = LatLng(9.03145, 38.74120); // ~132m east

    RouteResult buildRoute({bool withConnector = false}) {
      final basePolyline = [roadEntry, roadTurn, roadEnd];
      final baseSteps = [
        RouteStep(
          instruction: 'Head north on Heritage Ave',
          distanceMeters: 111,
          durationSeconds: 80,
          maneuverType: ManeuverType.depart,
          location: roadEntry,
          streetName: 'Heritage Ave',
        ),
        RouteStep(
          instruction: 'Turn right onto Church Way',
          distanceMeters: 132,
          durationSeconds: 95,
          maneuverType: ManeuverType.turnRight,
          location: roadTurn,
          streetName: 'Church Way',
        ),
        RouteStep(
          instruction: 'Arrive at landmark entrance',
          distanceMeters: 0,
          durationSeconds: 0,
          maneuverType: ManeuverType.arrive,
          location: roadEnd,
        ),
      ];

      if (!withConnector) {
        return RouteResult(
          polylinePoints: basePolyline,
          totalDistanceMeters: 243,
          totalDurationSeconds: 175,
          steps: baseSteps,
          travelMode: TravelMode.walking,
          summary: 'Via Heritage Ave',
          startLocation: offRoadStart,
          endLocation: roadEnd,
        );
      }

      final connected = RoutingService.ensureRoadAccessSegment(
        start: offRoadStart,
        polyline: basePolyline,
        steps: baseSteps,
        totalDistanceMeters: 243,
        totalDurationSeconds: 175,
        mode: TravelMode.walking,
      );

      return RouteResult(
        polylinePoints: connected.polyline,
        totalDistanceMeters: connected.totalDistanceMeters,
        totalDurationSeconds: connected.totalDurationSeconds,
        steps: connected.steps,
        travelMode: TravelMode.walking,
        summary: 'Via Heritage Ave',
        startLocation: offRoadStart,
        endLocation: roadEnd,
      );
    }

    test('prepends road-access connector step when user starts >12m off-road', () {
      final route = buildRoute(withConnector: true);
      expect(route.steps.first.maneuverType, ManeuverType.offRoadConnect);
      expect(route.steps.first.instruction, contains('Heritage Ave'));
      expect(route.polylinePoints.first.latitude, closeTo(offRoadStart.latitude, 1e-6));
      expect(route.totalDistanceMeters, greaterThan(280));
    });

    test('guides off-road user continuously onto the road and announces joining road', () {
      final route = buildRoute(withConnector: false);

      // 1. User is 50m off-road facing east (90 deg); road is due north (0 deg -> to the left!)
      final offRoadDecision = NavigationGuidanceEngine.evaluateGuidance(
        currentPos: offRoadStart,
        currentHeadingDegrees: 90.0,
        hasReliableHeading: true,
        route: route,
        previousStepIndex: 0,
        wasOffRoad: false,
        hasReachedRoadOnce: false,
      );
      expect(offRoadDecision.isOffRoad, isTrue);
      expect(offRoadDecision.instruction, contains('to your left'));
      expect(offRoadDecision.instruction, contains('Heritage Ave'));
      expect(offRoadDecision.shouldRecalculate, isFalse);

      // 2. User walks up to ~6m from roadEntry (steps onto road!)
      const steppedOntoRoad = LatLng(9.03040, 38.74000);
      final joinDecision = NavigationGuidanceEngine.evaluateGuidance(
        currentPos: steppedOntoRoad,
        currentHeadingDegrees: 0.0,
        hasReliableHeading: true,
        route: route,
        previousStepIndex: offRoadDecision.activeStepIndex,
        wasOffRoad: true,
        hasReachedRoadOnce: false,
      );
      expect(joinDecision.isOffRoad, isFalse);
      expect(joinDecision.justJoinedRoad, isTrue);
      expect(joinDecision.interruptSpeech, isTrue);
      expect(joinDecision.voicePrompt, startsWith('You are now on the road.'));
    });

    test('advances step index along road without getting stuck on start step', () {
      final route = buildRoute(withConnector: true);

      // User has already moved 65m north along Heritage Ave past depart location
      const midHeritageAve = LatLng(9.03105, 38.74000);
      final onRoadDecision = NavigationGuidanceEngine.evaluateGuidance(
        currentPos: midHeritageAve,
        currentHeadingDegrees: 0.0,
        hasReliableHeading: true,
        route: route,
        previousStepIndex: 0,
        wasOffRoad: false,
        hasReachedRoadOnce: true,
      );

      // Step 0 is offRoadConnect, Step 1 is depart (already passed), so upcoming step is Step 2 (Turn right)!
      expect(onRoadDecision.activeStepIndex, 2);
      expect(onRoadDecision.maneuver, ManeuverType.turnRight);
      expect(onRoadDecision.instruction.toLowerCase(), contains('turn right onto church way'));
      expect(onRoadDecision.isWrongDirection, isFalse);
    });

    test('does not trigger false wrong-direction alerts when heading is stationary/unreliable', () {
      final route = buildRoute(withConnector: true);

      final stationaryDecision = NavigationGuidanceEngine.evaluateGuidance(
        currentPos: roadEntry,
        currentHeadingDegrees: 180.0, // opposite compass noise while speed == 0
        hasReliableHeading: false,
        route: route,
        previousStepIndex: 1,
        wasOffRoad: false,
        hasReachedRoadOnce: true,
      );

      expect(stationaryDecision.isWrongDirection, isFalse);
      expect(stationaryDecision.isMoveBackward, isFalse);
    });
  });
}
