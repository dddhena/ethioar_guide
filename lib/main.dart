import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'config/api_config.dart';
import 'theme/ethio_theme.dart';
import 'services/journey_preference_service.dart';
import 'services/location_service.dart';
import 'services/theme_service.dart';
import 'services/language_service.dart';
import 'l10n/app_localizations.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/journey/choose_journey_page.dart';
import 'pages/journey/guided_journey_dashboard_page.dart';
import 'pages/journey/ar_discovery_dashboard_page.dart';
import 'pages/profile_page.dart';
import 'pages/nearby_landmarks_page.dart';
import 'pages/providers/service_providers_list_page.dart';
import 'pages/providers/my_reservations_page.dart';
import 'pages/providers/register_provider_page.dart';
import 'pages/providers/provider_dashboard_page.dart';
import 'pages/providers/admin_providers_page.dart';
import 'pages/admin/admin_dashboard.dart';
import 'pages/guides/guide_dashboard_page.dart';
import 'pages/recommendations_page.dart';
import 'pages/ar/heritage_3d_explorer_page.dart';
import 'pages/welcome/welcome_landing_page.dart';
import 'widgets/ethio_brand_logo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late Future<FirebaseApp> _initialization;
  final ThemeService _themeService = ThemeService();
  final LanguageService _languageService = LanguageService();

  @override
  void initState() {
    super.initState();
    // Initialize Firebase with the generated platform-specific options.
    _initialization = Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform).then((app) {
      unawaited(ApiConfig.syncFromCloudAndListen());
      return app;
    });
    ApiConfig.initialize();
    _themeService.initialize();
    _languageService.initialize();
    JourneyPreferenceService.instance.initialize();
    LocationService.getCurrentPositionWeb(); // Pre-warm location cache for instant availability across all pages
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_themeService, _languageService]),
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: MyApp.navigatorKey,
          title: 'EthioAR Guide',
          locale: _languageService.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: buildEthioTheme(),
          darkTheme: buildEthioDarkTheme(),
          themeMode: _themeService.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          routes: {
            '/welcome': (_) => const WelcomeLandingPage(),
            '/login': (_) => const LoginPage(),
            '/register': (_) => const RegisterPage(),
            '/choose-journey': (_) => const ChooseJourneyPage(),
            '/guided-journey': (_) => const GuidedJourneyDashboardPage(),
            '/ar-discovery': (_) => const ArDiscoveryDashboardPage(),
            '/profile': (_) => const ProfilePage(),
            '/nearby': (_) => const NearbyLandmarksPage(),
            '/services': (_) => const ServiceProvidersListPage(),
            '/my-reservations': (_) => const MyReservationsPage(),
            '/provider-dashboard': (_) => const ProviderDashboardPage(),
            '/register-provider': (_) => const RegisterProviderPage(),
            '/admin-providers': (_) => const AdminProvidersPage(),
            '/admin-dashboard': (_) => const AdminDashboard(),
            '/guide-dashboard': (_) => const GuideDashboardPage(),
            '/recommendations': (_) => const RecommendationsPage(),
            '/heritage-3d': (_) => const Heritage3DExplorerPage(),
          },
          home: FutureBuilder<FirebaseApp>(
            future: _initialization,
            builder: (context, snapshot) {
              // While initializing, show a seamless branded splash matching Android launch screen
              if (snapshot.connectionState != ConnectionState.done) {
                return Scaffold(
                  backgroundColor: EthioColors.brandDeep,
                  body: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF0A66D6), EthioColors.brandDeep, Color(0xFF042256)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const EthioBrandLogo(size: 112, showShadow: true),
                          const SizedBox(height: 22),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                color: Colors.white,
                              ),
                              children: [
                                TextSpan(text: 'Ethio'),
                                TextSpan(
                                  text: 'AR',
                                  style: TextStyle(color: EthioColors.skyAccent),
                                ),
                                TextSpan(
                                  text: ' Guide',
                                  style: TextStyle(fontWeight: FontWeight.w500, color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'LIVING HERITAGE IN AUGMENTED REALITY',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.6,
                            ),
                          ),
                          const SizedBox(height: 36),
                          SizedBox(
                            width: 140,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(100),
                              child: const LinearProgressIndicator(
                                minHeight: 3,
                                backgroundColor: Colors.white12,
                                valueColor: AlwaysStoppedAnimation<Color>(EthioColors.skyAccent),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              // Return beautiful welcome landing page for all users (online or offline)
              return const WelcomeLandingPage();
            },
          ),
        );
      },
    );
  }
}
