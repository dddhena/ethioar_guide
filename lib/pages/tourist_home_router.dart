import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/journey_preference_service.dart';
import 'dashboard_page.dart';
import 'admin/admin_dashboard.dart';
import 'providers/provider_navigation_wrapper.dart';
import 'guides/guide_dashboard_page.dart';
import 'journey/ar_discovery_dashboard_page.dart';
import 'journey/choose_journey_page.dart';
import 'journey/guided_journey_dashboard_page.dart';

/// Routes tourists to the journey picker or their chosen dashboard after login.
class TouristHomeRouter {
  static Future<Widget> resolveHome() async {
    await JourneyPreferenceService.instance.initialize();
    final user = await AuthService().waitForCurrentUser();
    final uid = user?.uid;
    if (uid == null) return const ChooseJourneyPage();

    UserProfile profile;
    try {
      profile = await FirestoreService().getUserProfileModel(uid);
    } catch (_) {
      profile = UserProfile(uid: uid, name: '', email: '', role: 'tourist');
    }

    // Admin users go directly to admin dashboard
    if (profile.isAdmin) {
      return const AdminDashboard();
    }

    // Service providers go to the new provider navigation wrapper
    if (profile.isProvider) {
      return const ProviderNavigationWrapper();
    }

    // Tour guides go to the new guide dashboard
    if (profile.isTourGuide) {
      return const GuideDashboardPage();
    }

    // Non-tourist users go to general dashboard
    if (!profile.isTourist) {
      return const DashboardPage();
    }

    // Tourists go to journey picker or their chosen dashboard
    return switch (JourneyPreferenceService.instance.mode) {
      JourneyMode.guided => const GuidedJourneyDashboardPage(),
      JourneyMode.ar => const ArDiscoveryDashboardPage(),
      JourneyMode.unset => const ChooseJourneyPage(),
    };
  }

  static Future<void> navigateAfterLogin(BuildContext context) async {
    final home = await resolveHome();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => home),
      (route) => false,
    );
  }
}
