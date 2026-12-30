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
import '../chat/conversations_list_page.dart';
import '../emergency/emergency_sos_dialog.dart';
import '../explore_page.dart';
import '../guides/guides_list_page.dart';
import '../guides/my_guide_bookings_page.dart';
import '../profile_page.dart';
import '../providers/my_reservations_page.dart';
import '../providers/service_providers_list_page.dart';
import '../trips_page.dart';
import 'ar_discovery_dashboard_page.dart';
import 'choose_journey_page.dart';
import 'guided_tours_browse_page.dart';
import '../../services/theme_service.dart';

class GuidedJourneyDashboardPage extends StatefulWidget {
  const GuidedJourneyDashboardPage({super.key});

  @override
  State<GuidedJourneyDashboardPage> createState() => _GuidedJourneyDashboardPageState();
}

class _GuidedJourneyDashboardPageState extends State<GuidedJourneyDashboardPage> {
  final _auth = AuthService();
  final _fs = FirestoreService();
  final ThemeService _themeService = ThemeService();
  UserProfile _profile = UserProfile(uid: '', name: 'Guest', email: '', role: 'tourist');
  bool _loading = true;
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _loading = false;
      });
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
          name: _auth.currentUser?.displayName ?? 'Guest',
          email: _auth.currentUser?.email ?? '',
          role: 'tourist',
        );
        _loading = false;
      });
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get _firstName {
    final parts = _profile.name.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : 'Traveler';
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _switchToAr() {
    JourneyPreferenceService.instance.setMode(JourneyMode.ar);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ArDiscoveryDashboardPage()),
    );
  }

  void _openChooseJourney() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ChooseJourneyPage()),
    );
  }

  Future<void> _signOut() async {
    JourneyPreferenceService.instance.clear();
    await SessionService().logout(context, reason: 'Signed out successfully.');
  }

  void _onNavTap(int index) {
    switch (index) {
      case 0:
        setState(() => _navIndex = 0);
      case 1:
        _push(const ExplorePage());
      case 2:
        _push(const TripsPage());
      case 3:
        _push(const AiGuidePage());
      case 4:
        _push(const ProfilePage());
    }
  }

  Widget _buildHomeTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0A66D6), EthioColors.brandDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: EthioColors.brandDeep.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_greeting, $_firstName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Where will your heritage journey take you today?',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const EthioBrandLogo(size: 52, showShadow: false),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PremiumSearchBar(
          hint: 'Search attractions, guides, tours...',
          onTap: () => _push(const GuidesListPage()),
        ),
        const SizedBox(height: 28),
        const DashboardSectionHeader(title: 'YOUR GUIDED EXPERIENCE'),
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
                    icon: Icons.people_outline,
                    title: 'Tour Guides',
                    subtitle: 'Find your guide',
                    accent: EthioColors.forest,
                    onTap: () => _push(const GuidesListPage()),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: DashboardFeatureCard(
                    icon: Icons.tour,
                    title: 'Guided Tours',
                    subtitle: 'Explore tours',
                    accent: EthioColors.terracotta,
                    onTap: () => _push(const GuidedToursBrowsePage()),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: DashboardFeatureCard(
                    icon: Icons.calendar_month,
                    title: 'Guide Bookings',
                    subtitle: 'Your tour plans',
                    accent: EthioColors.stone,
                    onTap: () => _push(const MyGuideBookingsPage()),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: DashboardFeatureCard(
                    icon: Icons.hotel_outlined,
                    title: 'Hotels & Stays',
                    subtitle: 'Dining & transport',
                    accent: EthioColors.providerBlue,
                    onTap: () => _push(const ServiceProvidersListPage()),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: DashboardFeatureCard(
                    icon: Icons.bookmark_added_outlined,
                    title: 'Service Bookings',
                    subtitle: 'Hotels & passes',
                    accent: EthioColors.forestLight,
                    onTap: () => _push(const MyReservationsPage()),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: DashboardFeatureCard(
                    icon: Icons.chat_bubble_outline,
                    title: 'Messages',
                    subtitle: 'Talk to guide',
                    accent: EthioColors.slate,
                    onTap: () => _push(const ConversationsListPage()),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        const RecommendedPlacesSection(title: 'RECOMMENDED PLACES'),
        const SizedBox(height: 18),
        const EmergencyQuickCard(),
        const SizedBox(height: 16),
        SwitchJourneyButton(label: 'Switch to AR Discovery', onTap: _switchToAr),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _openChooseJourney,
            child: const Text('Change journey preference'),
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
            title: const EthioBrandLockup(
              logoSize: 30,
              compact: true,
              subtitle: 'Guided',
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
                tooltip: isDark ? 'Light Mode' : 'Dark Mode',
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
              NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: context.l10n.navExplore),
              NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: context.l10n.navTrips),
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
                    _profile.name.isNotEmpty ? _profile.name : 'Guest',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _profile.email.isNotEmpty ? _profile.email : 'Guided Journey',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.emergency_rounded, color: Colors.red),
              title: const Text(
                '🚨 Emergency SOS Help',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              onTap: () {
                Navigator.pop(context);
                EmergencySosDialog.show(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_border),
              title: const Text('My Reservations'),
              onTap: () {
                Navigator.pop(context);
                _push(const MyReservationsPage());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign Out'),
              onTap: _signOut,
            ),
          ],
        ),
      ),
    );
  }
}
