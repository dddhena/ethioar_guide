import 'package:flutter/material.dart';
import '../theme/ethio_theme.dart';
import '../models/user_profile.dart';
import '../widgets/root_back_guard.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';
import '../services/firestore_service.dart';
import '../services/journey_preference_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_scaffold.dart';
import 'camera_preview.dart';
import 'landmarks_page.dart';
import 'login_page.dart';
import 'profile_page.dart';
import 'nearby_landmarks_page.dart';
import 'providers/service_providers_list_page.dart';
import 'providers/my_reservations_page.dart';
import 'providers/provider_navigation_wrapper.dart';
import 'providers/provider_edit_profile_page.dart';
import '../../services/service_provider_service.dart';
import '../../models/service_provider.dart';
import 'providers/admin_providers_page.dart';
import 'tourist_payments_page.dart';
import '../widgets/notification_bell_button.dart';
import '../widgets/chat_icon_button.dart';
import 'chat/conversations_list_page.dart';
import 'emergency/emergency_sos_dialog.dart';
import 'admin/admin_emergency_dashboard.dart';
import 'admin/admin_payment_verification_page.dart';
import 'admin/admin_dashboard.dart';
import 'guides/guide_dashboard_page.dart';
import 'guides/guides_list_page.dart';
import 'guides/my_guide_bookings_page.dart';
import 'recommendations_page.dart';

import 'admin_pages.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final AuthService _auth = AuthService();
  final FirestoreService _fs = FirestoreService();
  final ServiceProviderService _providerService = ServiceProviderService();
  final ThemeService _themeService = ThemeService();
  UserProfile _profile = UserProfile(uid: '', name: 'Guest', email: '', role: 'tourist');
  ServiceProvider? _provider;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _profile = UserProfile(uid: '', name: 'Guest', email: '', role: 'tourist');
        _loading = false;
      });
      return;
    }
    try {
      final profile = await _fs.getUserProfileModel(uid);
      if (!mounted) return;
      setState(() {
        _profile = profile;
      });

      if (profile.isProvider) {
        final provider = await _providerService.getProviderByUserId(uid);
        if (mounted) {
          setState(() {
            _provider = provider;
          });
        }
      }

      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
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

  Future<void> _navigateToProfile() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfilePage()));
    if (mounted) _loadProfile();
  }

  // ── Badge helpers ──────────────────────────────────────────────────────────
  String get _roleBadgeLabel {
    if (_profile.isAdmin)     return '👑 Admin';
    if (_profile.isProvider)  return '🏢 Service Provider';
    if (_profile.isTourGuide) return '🗺️ Tour Guide';
    return '🧭 Tourist';
  }

  Color get _roleBadgeColor {
    if (_profile.isAdmin)     return EthioColors.adminGold;
    if (_profile.isProvider)  return EthioColors.providerBlue;
    if (_profile.isTourGuide) return EthioColors.guideGreen;
    return EthioColors.forest;
  }

  // ── Reusable button builders ───────────────────────────────────────────────
  Widget _sectionHeader(String title, {Color? color}) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color ?? EthioColors.forest,
              ),
        ),
      );

  Widget _primaryBtn({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            backgroundColor: color ?? EthioColors.forest,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: Icon(icon),
          label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          onPressed: onPressed,
        ),
      );

  Widget _outlineBtn({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            foregroundColor: EthioColors.forest,
            side: const BorderSide(color: EthioColors.forest, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: Icon(icon),
          label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          onPressed: onPressed,
        ),
      );

  // ── Role-gated content sections ────────────────────────────────────────────

  /// 🧭 Tourist: AR guide, emergency SOS, nearby, hotels/dining/transport, reservations, messages, catalog
  List<Widget> get _touristSection => [
        _sectionHeader('Emergency & Safe Travel'),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: EthioColors.emergency,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.emergency, size: 22),
            label: const Text('🚨 Emergency SOS Alert (1-Tap Help)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            onPressed: () => EmergencySosDialog.show(context),
          ),
        ),

        _sectionHeader('Personalized Recommendations'),
        _primaryBtn(
          icon: Icons.auto_awesome,
          label: '✨ Recommended for You',
          color: EthioColors.recommendation,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const RecommendationsPage())),
        ),

        _sectionHeader('Explore & Experience Ethiopia'),
        if (!JourneyPreferenceService.instance.isGuidedMode)
          _primaryBtn(
            icon: Icons.explore,
            label: 'AR Tourist Guide',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const CameraPreviewPage())),
          ),
        _primaryBtn(
          icon: Icons.near_me,
          label: '📍 Nearby Landmarks',
          color: EthioColors.forestLight,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const NearbyLandmarksPage())),
        ),
        _primaryBtn(
          icon: Icons.hotel,
          label: '🏨 Hotels, Dining & Transport',
          color: EthioColors.providerBlue,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ServiceProvidersListPage())),
        ),
        _primaryBtn(
          icon: Icons.hiking,
          label: '🗺️ Find a Tour Guide',
          color: EthioColors.guideGreen,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const GuidesListPage())),
        ),
        _outlineBtn(
          icon: Icons.chat_outlined,
          label: '💬 Messages & Tour Guide Chat',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ConversationsListPage())),
        ),
        _outlineBtn(
          icon: Icons.bookmark_border,
          label: '📅 My Reservations',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const MyReservationsPage())),
        ),
        _outlineBtn(
          icon: Icons.tour,
          label: '🗺️ My Guide Bookings',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const MyGuideBookingsPage())),
        ),
        _outlineBtn(
          icon: Icons.account_balance_wallet_outlined,
          label: '💳 My Payments & Receipts',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const TouristPaymentsPage())),
        ),
        _outlineBtn(
          icon: Icons.list,
          label: 'View Landmarks Catalog',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const LandmarksPage())),
        ),
      ];

  /// 🗺️ Tour Guide: profile, tours, availability, bookings, messages
  List<Widget> get _tourGuideSection => [
        _sectionHeader('Tour Guide Portal'),
        _primaryBtn(
          icon: Icons.dashboard,
          label: '🗺️ Tour Guide Dashboard',
          color: EthioColors.guideGreen,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const GuideDashboardPage())),
        ),
        _primaryBtn(
          icon: Icons.chat,
          label: '💬 Messages',
          color: EthioColors.forest,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ConversationsListPage())),
        ),
        if (!JourneyPreferenceService.instance.isGuidedMode)
          _primaryBtn(
            icon: Icons.explore,
            label: 'AR Tourist Guide',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const CameraPreviewPage())),
          ),
        _primaryBtn(
          icon: Icons.near_me,
          label: '📍 Nearby Landmarks',
          color: EthioColors.forestLight,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const NearbyLandmarksPage())),
        ),
        _outlineBtn(
          icon: Icons.list,
          label: 'View Landmarks Catalog',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const LandmarksPage())),
        ),
      ];

  /// 🏢 Service Provider: business dashboard only
  List<Widget> get _providerSection => [
        _primaryBtn(
          icon: Icons.store_mall_directory,
          label: '🏢 My Business Dashboard',
          color: EthioColors.providerBlue,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => ProviderNavigationWrapper(provider: _provider))),
        ),
        _outlineBtn(
          icon: Icons.person,
          label: '👤 Edit User Profile',
          onPressed: _navigateToProfile,
        ),
        if (_provider != null)
          _outlineBtn(
            icon: Icons.business,
            label: '✏️ Edit Business Profile',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => ProviderEditProfilePage(provider: _provider!))),
          ),
      ];

  /// 👑 Admin: note - admins now navigate directly to AdminDashboard after login
  List<Widget> get _adminSection => [
        _sectionHeader('Administration', color: EthioColors.adminGold),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: EthioColors.adminGold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EthioColors.adminGold.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: EthioColors.adminGold),
                    const SizedBox(width: 8),
                    Text(
                      'Admin Access',
                      style: TextStyle(
                        color: EthioColors.adminGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'You are logged in as an admin. Your main admin dashboard is accessible directly after login.',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EthioColors.adminGold,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(36),
                  ),
                  icon: const Icon(Icons.dashboard, size: 16),
                  label: const Text('Go to Admin Dashboard', style: TextStyle(fontSize: 12)),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdminDashboard()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ];

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return RootBackGuard(
      child: AppScaffold(
      title: 'Dashboard',
      actions: [
        ListenableBuilder(
          listenable: _themeService,
          builder: (context, child) {
            return IconButton(
              icon: Icon(_themeService.isDarkMode ? Icons.light_mode : Icons.dark_mode),
              tooltip: _themeService.isDarkMode ? 'Light Mode' : 'Dark Mode',
              onPressed: () => _themeService.toggleTheme(),
            );
          },
        ),
        const ChatIconButton(),
        const NotificationBellButton(),
        IconButton(
          icon: const Icon(Icons.account_circle),
          tooltip: 'My Profile',
          onPressed: _navigateToProfile,
        ),
        IconButton(
          icon: const Icon(Icons.logout),
          tooltip: 'Sign Out',
          onPressed: () async {
            await SessionService().logout(context, reason: 'Signed out successfully.');
          },
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                // ── Profile card ──────────────────────────────────────────
                InkWell(
                  onTap: _navigateToProfile,
                  borderRadius: BorderRadius.circular(16),
                  child: Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: _roleBadgeColor,
                            child: CircleAvatar(
                              radius: 26,
                              backgroundColor: Colors.white,
                              child: Text(
                                _profile.initials,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _roleBadgeColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _profile.name.isNotEmpty ? _profile.name : 'Welcome!',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                if (_profile.email.isNotEmpty)
                                  Text(
                                    _profile.email,
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                  ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _roleBadgeColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                            color: _roleBadgeColor.withValues(alpha: 0.5)),
                                      ),
                                      child: Text(
                                        _roleBadgeLabel,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: _roleBadgeColor,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Manage Profile →',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: EthioColors.forest,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Role-gated feature sections ───────────────────────────
                if (_profile.isAdmin)
                  ..._adminSection
                else if (_profile.isProvider)
                  ..._providerSection
                else if (_profile.isTourGuide)
                  ..._tourGuideSection
                else
                  ..._touristSection,
              ],
            ),
      ),
    );
  }
}
