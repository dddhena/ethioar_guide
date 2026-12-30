import 'package:flutter/material.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/session_service.dart';
import '../../services/firestore_service.dart';
import '../../services/journey_preference_service.dart';
import '../../theme/ethio_theme.dart';
import '../../l10n/l10n_context.dart';
import '../../widgets/chat_icon_button.dart';
import '../../widgets/emergency_sos_button.dart';
import '../../widgets/ethio_brand_logo.dart';
import '../../widgets/journey/dashboard_widgets.dart';
import '../../widgets/journey/recommended_places_section.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/root_back_guard.dart';
import '../ai_guide_page.dart';
import '../camera_preview.dart';
import '../emergency/emergency_sos_dialog.dart';
import '../explore_page.dart';
import '../guides/my_guide_bookings_page.dart';
import '../nearby_landmarks_page.dart';
import '../profile_page.dart';
import '../providers/my_reservations_page.dart';
import '../providers/service_providers_list_page.dart';
import 'choose_journey_page.dart';
import 'guided_journey_dashboard_page.dart';
import '../ar/ar_marker_scanner_sheet.dart';
import '../../services/theme_service.dart';

class ArDiscoveryDashboardPage extends StatefulWidget {
  const ArDiscoveryDashboardPage({super.key});

  @override
  State<ArDiscoveryDashboardPage> createState() => _ArDiscoveryDashboardPageState();
}

class _ArDiscoveryDashboardPageState extends State<ArDiscoveryDashboardPage> {
  final _auth = AuthService();
  final _fs = FirestoreService();
  final ThemeService _themeService = ThemeService();
  UserProfile _profile = UserProfile(uid: '', name: '', email: '', role: 'tourist');
  bool _loading = true;
  int _navIndex = 0;

  static const _heroImage =
      'https://images.unsplash.com/photo-1609137144813-7d8bfe2a0e44?auto=format&fit=crop&w=900&q=80';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final profile = await _fs.getUserProfileModel(uid);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _profile = UserProfile(
          uid: uid,
          name: _auth.currentUser?.displayName ?? '',
          email: _auth.currentUser?.email ?? '',
          role: 'tourist',
        );
        _loading = false;
      });
    }
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _switchToGuided() {
    JourneyPreferenceService.instance.setMode(JourneyMode.guided);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const GuidedJourneyDashboardPage()),
    );
  }

  void _openChooseJourney() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ChooseJourneyPage()),
    );
  }

  Future<void> _signOut() async {
    JourneyPreferenceService.instance.clear();
    await SessionService().logout(context, reason: context.l10n.dashSignedOut);
  }

  void _onNavTap(int index) {
    switch (index) {
      case 0:
        setState(() => _navIndex = 0);
      case 1:
        _push(const CameraPreviewPage());
      case 2:
        _push(const ExplorePage());
      case 3:
        _push(const AiGuidePage());
      case 4:
        _push(const ProfilePage());
    }
  }

  Widget _buildHeroCard() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _push(const CameraPreviewPage()),
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: ethioSurfaceCard(context, tint: EthioColors.slate, radius: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              children: [
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        _heroImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                EthioColors.slate.withValues(alpha: 0.3),
                                EthioColors.sand,
                              ],
                            ),
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.1),
                              Colors.black.withValues(alpha: 0.45),
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.view_in_ar, color: Colors.white, size: 36),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                  child: Column(
                    children: [
                      Text(
                        context.l10n.dashStartAr,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: EthioColors.slate,
                              letterSpacing: 1.2,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.dashArStories,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _push(const CameraPreviewPage()),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: EthioColors.slate,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(context.l10n.dashOpenCamera),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          context.l10n.dashArHeadline,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          context.l10n.dashArSub,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: EthioColors.slate,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 22),
        _buildHeroCard(),
        const SizedBox(height: 28),
        DashboardSectionHeader(title: context.l10n.dashDiscoverSection),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: DashboardFeatureCard(
                    icon: Icons.location_on_outlined,
                    title: context.l10n.dashNearbyAr,
                    subtitle: context.l10n.dashDiscoverNearby,
                    accent: EthioColors.slate,
                    onTap: () => _push(const NearbyLandmarksPage()),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: DashboardFeatureCard(
                    icon: Icons.document_scanner_outlined,
                    title: context.l10n.dashScanMarker,
                    subtitle: context.l10n.dashScanReveal,
                    accent: EthioColors.terracotta,
                    onTap: () => ArMarkerScannerSheet.show(context),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        const RecommendedPlacesSection(),
        const SizedBox(height: 18),
        const EmergencyQuickCard(),
        const SizedBox(height: 16),
        SwitchJourneyButton(label: context.l10n.dashSwitchGuided, onTap: _switchToGuided),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _openChooseJourney,
            child: Text(context.l10n.dashChangePref),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return RootBackGuard(
      onBackToHomeTab: () {
        if (_navIndex != 0) {
          setState(() => _navIndex = 0);
          return true;
        }
        return false;
      },
      child: ListenableBuilder(
        listenable: _themeService,
        builder: (context, _) {
          final isDark = _themeService.isDarkMode;
          return Scaffold(
          backgroundColor: isDark ? EthioColors.darkBg : EthioColors.cream,
          drawer: _buildDrawer(),
          appBar: AppBar(
            titleSpacing: 0,
            title: EthioBrandLockup(
              logoSize: 30,
              compact: true,
              subtitle: context.l10n.journeyArTitle,
            ),
            actions: [
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: isDark ? EthioColors.goldBright : EthioColors.charcoal,
                  size: 20,
                ),
                tooltip: isDark ? context.l10n.dashLightMode : context.l10n.dashDarkMode,
                onPressed: () => _themeService.toggleTheme(),
              ),
              const EmergencySosButton(compact: true),
              ChatIconButton(compact: true, color: isDark ? EthioColors.darkText : EthioColors.charcoal),
              NotificationBellButton(compact: true, color: isDark ? EthioColors.darkText : EthioColors.charcoal),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildHomeTab(),
              ),
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _navIndex,
            onDestinationSelected: _onNavTap,
            destinations: [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: context.l10n.navHome),
              NavigationDestination(icon: Icon(Icons.view_in_ar_outlined), selectedIcon: Icon(Icons.view_in_ar), label: context.l10n.navAr),
              NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: context.l10n.navExplore),
              NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: context.l10n.navAiGuide),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: context.l10n.navProfile),
            ],
          ),
        );
      },
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A66D6), EthioColors.brandDeep],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: Text(
                          _profile.initials,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: EthioColors.brandDeep,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const EthioBrandLogo(size: 38),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _profile.name.isNotEmpty ? _profile.name : context.l10n.bkGuest,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _profile.email.isNotEmpty ? _profile.email : context.l10n.journeyArTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.emergency_rounded, color: Colors.red),
              title: Text(
                context.l10n.dashEmergencySos,
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              onTap: () {
                Navigator.pop(context);
                EmergencySosDialog.show(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.hotel_outlined),
              title: Text(context.l10n.dashHotelsDiningTransport),
              onTap: () {
                Navigator.pop(context);
                _push(const ServiceProvidersListPage());
              },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_border),
              title: Text(context.l10n.dashMyServiceReservations),
              onTap: () {
                Navigator.pop(context);
                _push(const MyReservationsPage());
              },
            ),
            ListTile(
              leading: const Icon(Icons.tour_outlined),
              title: Text(context.l10n.bookingGuideTitle),
              onTap: () {
                Navigator.pop(context);
                _push(const MyGuideBookingsPage());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(context.l10n.profileSignOut),
              onTap: _signOut,
            ),
          ],
        ),
      ),
    );
  }
}
