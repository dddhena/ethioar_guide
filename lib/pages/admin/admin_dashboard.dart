import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../../models/emergency_alert.dart';
import '../../models/payment.dart';
import '../../services/admin_emergency_monitor_service.dart';
import '../../services/auth_service.dart';
import '../../services/emergency_service.dart';
import '../../services/firestore_service.dart';
import '../../services/payment_service.dart';
import '../../services/session_service.dart';
import '../../services/theme_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/admin/admin_charts.dart';
import '../../widgets/ethio_brand_logo.dart';
import '../../widgets/root_back_guard.dart';
import '../admin_pages.dart';
import '../chat/conversations_list_page.dart';
import '../landmarks_page.dart';
import '../providers/admin_providers_page.dart';
import 'admin_emergency_dashboard.dart';
import 'admin_payment_verification_page.dart';
import 'admin_system_config_page.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  final AuthService _auth = AuthService();
  final ThemeService _themeService = ThemeService();
  final TextEditingController _searchController = TextEditingController();

  FirestoreService? _fs;
  EmergencyService? _emergencyService;
  PaymentService? _paymentService;

  late final AnimationController _pulseController;

  bool get _hasFirebase => Firebase.apps.isNotEmpty;
  bool get _isDark => _themeService.isDarkMode;
  Color get _contentBg => _isDark ? EthioColors.darkBg : EthioColors.cream;
  Color get _cardBg => _isDark ? EthioColors.darkCard : Colors.white;
  Color get _cardSubBg =>
      _isDark ? EthioColors.darkSurface : EthioColors.sand;
  Color get _borderColor =>
      _isDark ? EthioColors.darkOutline : EthioColors.divider;
  Color get _textPrimary =>
      _isDark ? EthioColors.darkText : EthioColors.charcoal;
  Color get _textSecondary =>
      _isDark ? EthioColors.darkMuted : EthioColors.muted;

  int _selectedIndex = 0;
  bool _sidebarExpanded = true;
  bool _loadingStats = true;
  String _searchQuery = '';

  int _totalUsers = 0;
  int _serviceProviders = 0;
  double _entrancePayments = 0;
  int _totalLandmarks = 0;
  Map<String, int> _userCounts = {};
  Map<String, int> _bookingStats = {
    'total': 0,
    'pending': 0,
    'confirmed': 0,
    'completed': 0,
    'cancelled': 0,
  };
  List<Map<String, dynamic>> _recentBookings = [];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    if (_hasFirebase) {
      _fs = FirestoreService();
      _emergencyService = EmergencyService();
      _paymentService = PaymentService();
      AdminEmergencyMonitorService().startMonitoring(MyApp.navigatorKey);
    }
    _loadStatistics();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStatistics() async {
    setState(() => _loadingStats = true);

    if (!_hasFirebase || _fs == null) {
      if (mounted) {
        setState(() {
          _loadingStats = false;
        });
      }
      return;
    }

    try {
      final fs = _fs!;
      final userCounts = await fs.getUserCountByRole();
      _userCounts = userCounts;
      _totalUsers = userCounts['total'] ?? 0;

      _serviceProviders = await fs.getProviderCount();
      _totalLandmarks = await fs.getLandmarkCount();
      _entrancePayments = await fs.getTotalEntrancePayments();

      try {
        _bookingStats = await fs.getBookingStatsByStatus();
      } catch (_) {
        _bookingStats = {
          'total': 0,
          'pending': 0,
          'confirmed': 0,
          'completed': 0,
          'cancelled': 0,
        };
      }

      try {
        _recentBookings = await fs.getRecentBookings(limit: 8);
      } catch (_) {
        _recentBookings = [];
      }
    } catch (_) {
      _bookingStats = {
        'total': 0,
        'pending': 0,
        'confirmed': 0,
        'completed': 0,
        'cancelled': 0,
      };
      _recentBookings = [];
    } finally {
      if (mounted) {
        setState(() => _loadingStats = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RootBackGuard(
      onBackToHomeTab: () {
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
          return true;
        }
        return false;
      },
      child: ListenableBuilder(
        listenable: _themeService,
        builder: (context, _) {
          return Scaffold(
            backgroundColor: _contentBg,
            drawer: _buildMobileDrawer(),
            body: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 840) {
                  // Bottom nav bar for primary sections + drawer for the rest
                  return Column(
                    children: [
                      Expanded(child: _buildMainContent()),
                      _buildMobileBottomBar(),
                    ],
                  );
                }
                return Row(
                  children: [
                    _buildSidebar(),
                    Expanded(child: _buildMainContent()),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  // ── Sidebar & Mobile Drawer ───────────────────────────────────────────────

  BoxDecoration get _sidebarDecoration => const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF062C6E), EthioColors.brandDeep, Color(0xFF041A42)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x2E041A42),
            blurRadius: 20,
            offset: Offset(4, 0),
          ),
        ],
      );

  Widget _buildMobileDrawer() {
    return Drawer(
      child: Container(
        decoration: _sidebarDecoration,
        child: SafeArea(
          child: Column(
            children: [
              _buildSidebarHeader(forceExpanded: true),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: _buildNavGroups(isDrawer: true),
                ),
              ),
              _buildUserProfile(forceExpanded: true),
            ],
          ),
        ),
      ),
    );
  }

  /// Labeled bottom navigation for the most-used admin sections.
  /// The last item opens the full drawer menu for everything else.
  Widget _buildMobileBottomBar() {
    Widget item({
      required IconData icon,
      required String label,
      int? index,
      Widget? badge,
      bool isMenu = false,
    }) {
      final isSelected = index != null && _selectedIndex == index;
      final color = isSelected || isMenu
          ? EthioColors.brandDeep
          : _textSecondary;
      return Expanded(
        child: Builder(
          builder: (ctx) => InkWell(
            onTap: () {
              if (isMenu) {
                Scaffold.of(ctx).openDrawer();
              } else if (index != null) {
                _navigateToPage(index);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(icon, color: color, size: 22),
                      if (badge != null)
                        Positioned(
                          right: -8,
                          top: -4,
                          child: badge,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 10.5,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: _cardBg,
        border: Border(top: BorderSide(color: _borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDark ? 0.3 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              item(icon: Icons.space_dashboard_rounded, label: 'Home', index: 0),
              item(icon: Icons.calendar_month_rounded, label: 'Bookings', index: 5),
              item(
                icon: Icons.payments_rounded,
                label: 'Payments',
                index: 3,
                badge: _pendingPaymentsBadge(),
              ),
              item(icon: Icons.forum_rounded, label: 'Messages', index: 7),
              item(icon: Icons.grid_view_rounded, label: 'Menu', isMenu: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: _sidebarExpanded ? 272 : 84,
      decoration: _sidebarDecoration,
      child: SafeArea(
        child: Column(
          children: [
            _buildSidebarHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildNavGroups(isDrawer: false),
                ),
              ),
            ),
            _buildUserProfile(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildNavGroups({required bool isDrawer, bool compact = false}) {
    return [
      _navItem(
        icon: Icons.space_dashboard_rounded,
        label: 'Overview',
        index: 0,
        isDrawer: isDrawer,
        compact: compact,
      ),
      const SizedBox(height: 10),
      _navSectionLabel('MANAGEMENT', isDrawer: isDrawer, compact: compact),
      _navItem(
        icon: Icons.people_alt_rounded,
        label: 'Users & Roles',
        index: 1,
        isDrawer: isDrawer,
        compact: compact,
      ),
      _navItem(
        icon: Icons.storefront_rounded,
        label: 'Service Providers',
        index: 2,
        isDrawer: isDrawer,
        compact: compact,
      ),
      // Entrance Payments is in the bottom bar on mobile — skip in drawer
      if (!isDrawer)
        _navItem(
          icon: Icons.payments_rounded,
          label: 'Entrance Payments',
          index: 3,
          isDrawer: isDrawer,
          compact: compact,
          trailingBadge: _pendingPaymentsBadge(),
        ),
      _navItem(
        icon: Icons.place_rounded,
        label: 'Landmarks & AR',
        index: 4,
        isDrawer: isDrawer,
        compact: compact,
      ),
      // Bookings is in the bottom bar on mobile — skip in drawer
      if (!isDrawer)
        _navItem(
          icon: Icons.calendar_month_rounded,
          label: 'Bookings',
          index: 5,
          isDrawer: isDrawer,
          compact: compact,
        ),
      const SizedBox(height: 10),
      _navSectionLabel('COMMUNICATION', isDrawer: isDrawer, compact: compact),
      _navItem(
        icon: Icons.support_agent_rounded,
        label: 'Support Desk',
        index: 6,
        isDrawer: isDrawer,
        compact: compact,
      ),
      // Messages is in the bottom bar on mobile — skip in drawer
      if (!isDrawer)
        _navItem(
          icon: Icons.forum_rounded,
          label: 'Messages',
          index: 7,
          isDrawer: isDrawer,
          compact: compact,
        ),
      const SizedBox(height: 10),
      _navSectionLabel('SYSTEM', isDrawer: isDrawer, compact: compact),
      _navItem(
        icon: Icons.analytics_rounded,
        label: 'Reports & Analytics',
        index: 8,
        isDrawer: isDrawer,
        compact: compact,
      ),
      _navItem(
        icon: Icons.tune_rounded,
        label: 'System Configuration',
        index: 9,
        isDrawer: isDrawer,
        compact: compact,
      ),
      _navItem(
        icon: Icons.history_rounded,
        label: 'Activity Logs',
        index: 10,
        isDrawer: isDrawer,
        compact: compact,
      ),
      const SizedBox(height: 12),
    ];
  }

  Widget? _pendingPaymentsBadge() {
    if (!_hasFirebase || _paymentService == null) return null;
    return StreamBuilder<List<Payment>>(
      stream: _paymentService!.getEntrancePaymentsStream(),
      builder: (context, snapshot) {
        final count =
            snapshot.data?.where((p) => p.isPending).length ?? 0;
        if (count == 0) return const SizedBox.shrink();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: EthioColors.goldBright,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: Color(0xFF1F1600),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidebarHeader({bool forceExpanded = false, bool forceCollapsed = false}) {
    final expanded = !forceCollapsed && (forceExpanded || _sidebarExpanded);
    return Container(
      padding: EdgeInsets.fromLTRB(
        expanded ? 18 : 14,
        18,
        expanded ? 18 : 14,
        16,
      ),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
      ),
      child: expanded
          ? const EthioBrandLockup(
              logoSize: 40,
              inverted: true,
              subtitle: 'Admin Console',
            )
          : const Center(child: EthioBrandLogo(size: 40, showBorder: true)),
    );
  }

  Widget _navSectionLabel(String title, {required bool isDrawer, bool compact = false}) {
    if (compact || (!isDrawer && !_sidebarExpanded)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
        child: Divider(color: Colors.white.withValues(alpha: 0.14), height: 1),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.55),
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required String label,
    required int index,
    required bool isDrawer,
    bool compact = false,
    Widget? trailingBadge,
  }) {
    final isSelected = _selectedIndex == index;
    final expanded = !compact && (isDrawer || _sidebarExpanded);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            if (isDrawer) Navigator.of(context).pop();
            _navigateToPage(index);
          },
          child: Tooltip(
            message: expanded ? '' : label,
            child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(
              horizontal: expanded ? 14 : 0,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? LinearGradient(
                      colors: [
                        EthioColors.forestLight.withValues(alpha: 0.92),
                        EthioColors.skyAccent.withValues(alpha: 0.72),
                      ],
                    )
                  : null,
              borderRadius: BorderRadius.circular(14),
              border: isSelected
                  ? Border.all(color: Colors.white.withValues(alpha: 0.25))
                  : null,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: EthioColors.skyAccent.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment:
                  expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.75),
                  size: 20,
                ),
                if (expanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.84),
                        fontSize: 13.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (trailingBadge != null) trailingBadge,
                ],
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserProfile({bool forceExpanded = false, bool forceCollapsed = false}) {
    final expanded = !forceCollapsed && (forceExpanded || _sidebarExpanded);
    final user = _auth.currentUser;
    final displayName =
        (user?.displayName != null && user!.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : 'Administrator';
    final email = user?.email ?? 'admin@ethioar.guide';

    return Container(
      margin: const EdgeInsets.all(10),
      padding: EdgeInsets.all(expanded ? 12 : 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: expanded
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [EthioColors.goldBright, EthioColors.terracotta],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: EthioColors.goldBright.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: EthioColors.goldBright.withValues(alpha: 0.55),
                          ),
                        ),
                        child: const Text(
                          'ADMIN',
                          style: TextStyle(
                            color: EthioColors.goldBright,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _logout,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                color: Colors.white.withValues(alpha: 0.85),
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Sign Out',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [EthioColors.goldBright, EthioColors.terracotta],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(height: 8),
                IconButton(
                  icon: Icon(
                    Icons.logout_rounded,
                    color: Colors.white.withValues(alpha: 0.85),
                    size: 18,
                  ),
                  onPressed: _logout,
                  tooltip: 'Sign Out',
                ),
              ],
            ),
    );
  }

  Future<void> _logout() async {
    await SessionService().logout(context, reason: 'Signed out successfully.');
  }

  // ── Top Bar & Main Shell ──────────────────────────────────────────────────

  Widget _buildMainContent() {
    return Container(
      color: _contentBg,
      child: Column(
        children: [
          _buildTopNavBar(),
          Expanded(child: _buildPageContent()),
        ],
      ),
    );
  }

  Widget _buildTopNavBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 840;
        final isWide = constraints.maxWidth >= 980;

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 22,
            vertical: isMobile ? 10 : 14,
          ),
          decoration: BoxDecoration(
            color: _cardBg,
            border: Border(bottom: BorderSide(color: _borderColor)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _isDark ? 0.25 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                if (isMobile)
                  Builder(
                    builder: (ctx) => IconButton(
                      icon: Icon(Icons.menu_rounded, color: _textPrimary),
                      tooltip: 'All sections',
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  )
                else
                  IconButton(
                    icon: Icon(
                      _sidebarExpanded
                          ? Icons.menu_open_rounded
                          : Icons.menu_rounded,
                      color: _textPrimary,
                    ),
                    tooltip: _sidebarExpanded
                        ? 'Collapse sidebar'
                        : 'Expand sidebar',
                    onPressed: () =>
                        setState(() => _sidebarExpanded = !_sidebarExpanded),
                  ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _getPageTitle(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isMobile ? 17 : 20,
                          fontWeight: FontWeight.w800,
                          color: _textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        _getPageSubtitle(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isWide) ...[
                  Container(
                    width: 260,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _cardSubBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _borderColor),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) =>
                          setState(() => _searchQuery = v.trim().toLowerCase()),
                      style: TextStyle(color: _textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Filter bookings or users...',
                        hintStyle:
                            TextStyle(color: _textSecondary, fontSize: 12.5),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: _textSecondary, size: 18),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.close_rounded,
                                    size: 16, color: _textSecondary),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                IconButton(
                  icon: Icon(Icons.refresh_rounded, color: _textSecondary),
                  tooltip: 'Refresh Live Metrics',
                  onPressed: _loadStatistics,
                ),
                ActionChip(
                  avatar: Icon(
                    _isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    size: 16,
                    color: _isDark
                        ? EthioColors.goldBright
                        : EthioColors.brandDeep,
                  ),
                  label: Text(
                    _isDark ? 'Light' : 'Dark',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                    ),
                  ),
                  backgroundColor: _cardSubBg,
                  side: BorderSide(color: _borderColor),
                  onPressed: () => _themeService.toggleTheme(),
                ),
                if (!isMobile) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    icon: Icon(Icons.forum_outlined, color: _textSecondary),
                    tooltip: 'Support Messages',
                    onPressed: () => _navigateToPage(7),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _getPageTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Admin Command Center';
      case 1:
        return 'Users & Roles';
      case 2:
        return 'Service Providers';
      case 3:
        return 'Entrance Payments';
      case 4:
        return 'Landmarks & AR';
      case 5:
        return 'Bookings Management';
      case 6:
        return 'Support Desk';
      case 7:
        return 'Messages';
      case 8:
        return 'Reports & Analytics';
      case 9:
        return 'System Configuration';
      case 10:
        return 'Activity Logs';
      default:
        return 'Admin Command Center';
    }
  }

  String _getPageSubtitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Real-time overview of tourists, providers, AR sites, and safety';
      case 1:
        return 'Manage accounts, roles, and access permissions';
      case 2:
        return 'Review and verify hotels, dining, and transport partners';
      case 3:
        return 'Verify heritage entrance ticket payments';
      case 4:
        return 'Manage landmarks, photos, videos, and KIRI 3D scans';
      case 5:
        return 'Inspect reservations and tour booking statuses';
      case 6:
      case 7:
        return 'Live tourist and partner support conversations';
      case 8:
        return 'Platform growth, revenue, and role distribution';
      case 9:
        return 'Configure API gateways, maps, and system settings';
      case 10:
        return 'Live system events and operational audit trail';
      default:
        return '';
    }
  }

  Widget _buildPageContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardContent();
      case 1:
        return const AdminPage();
      case 2:
        return const AdminProvidersPage();
      case 3:
        return const AdminPaymentVerificationPage();
      case 4:
        return const LandmarksPage();
      case 5:
        return _buildBookingsPage();
      case 6:
        return const ConversationsListPage();
      case 7:
        return const ConversationsListPage();
      case 8:
        return _buildReportsPage();
      case 9:
        return const AdminSystemConfigPage(isEmbedded: true);
      case 10:
        return _buildActivityLogsPage();
      default:
        return _buildDashboardContent();
    }
  }

  // ── Overview Dashboard Content ────────────────────────────────────────────

  Widget _buildDashboardContent() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        final isWide = constraints.maxWidth >= 1080;

        return RefreshIndicator(
          onRefresh: _loadStatistics,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Hero Welcome + Emergency SOS Strip
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: _buildHeroWelcomeCard(isMobile)),
                      const SizedBox(width: 18),
                      Expanded(flex: 2, child: _buildEmergencyBanner(isMobile)),
                    ],
                  )
                else ...[
                  _buildHeroWelcomeCard(isMobile),
                  const SizedBox(height: 14),
                  _buildEmergencyBanner(isMobile),
                ],
                SizedBox(height: isMobile ? 16 : 22),

                // 2. KPI Summary Cards
                _buildSummaryCards(constraints.maxWidth),
                SizedBox(height: isMobile ? 16 : 22),

                // 3. Visual Analytics Charts
                if (constraints.maxWidth < 960)
                  Column(
                    children: [
                      _buildPlatformOverviewChart(),
                      const SizedBox(height: 16),
                      _buildBookingsStatusChart(),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: _buildPlatformOverviewChart()),
                      const SizedBox(width: 20),
                      Expanded(flex: 2, child: _buildBookingsStatusChart()),
                    ],
                  ),
                SizedBox(height: isMobile ? 16 : 22),

                // 4. Live Alerts & Quick Actions
                if (constraints.maxWidth < 900)
                  Column(
                    children: [
                      _buildQuickActions(),
                      const SizedBox(height: 16),
                      _buildRecentAlerts(),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: _buildQuickActions()),
                      const SizedBox(width: 20),
                      Expanded(flex: 2, child: _buildRecentAlerts()),
                    ],
                  ),
                SizedBox(height: isMobile ? 16 : 22),

                // 5. Recent Bookings + Recent Activities
                if (constraints.maxWidth < 1050)
                  Column(
                    children: [
                      _buildRecentBookingsTable(),
                      const SizedBox(height: 16),
                      _buildRecentActivities(),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: _buildRecentBookingsTable()),
                      const SizedBox(width: 20),
                      Expanded(flex: 2, child: _buildRecentActivities()),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroWelcomeCard(bool isMobile) {
    final user = _auth.currentUser;
    final name =
        (user?.displayName != null && user!.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : 'Admin';

    return Container(
      padding: EdgeInsets.all(isMobile ? 18 : 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            EthioColors.brandDeep,
            EthioColors.forest,
            EthioColors.slate,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: EthioColors.brandDeep.withValues(alpha: _isDark ? 0.45 : 0.24),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF4ADE80),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'ETHIOAR PLATFORM LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const EthioBrandLogo(size: 36, showBorder: true),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome back, $name',
            style: TextStyle(
              color: Colors.white,
              fontSize: isMobile ? 21 : 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Monitor AR destinations, verify heritage payments, approve local businesses, and keep tourists safe across Ethiopia.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.84),
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _heroStatChip(
                Icons.explore_rounded,
                '${_userCounts['tourist'] ?? 0} Tourists',
              ),
              _heroStatChip(
                Icons.tour_rounded,
                '${_userCounts['tour_guide'] ?? 0} Guides',
              ),
              _heroStatChip(
                Icons.view_in_ar_rounded,
                '$_totalLandmarks AR Sites',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStatChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: EthioColors.goldBright, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyBanner(bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 18 : 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFFB91C1C), Color(0xFF7F1D1D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB91C1C).withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  final glow = 0.25 + (_pulseController.value * 0.45);
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: glow),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.emergency_share_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Emergency SOS Monitor',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    _hasFirebase && _emergencyService != null
                        ? StreamBuilder<List<EmergencyAlert>>(
                            stream: _emergencyService!.getEmergenciesStream(),
                            builder: (context, snapshot) {
                              final activeCount = snapshot.data
                                      ?.where((e) => e.isActive)
                                      .length ??
                                  0;
                              return Text(
                                activeCount > 0
                                    ? '$activeCount active tourist alert${activeCount == 1 ? '' : 's'}!'
                                    : 'All clear • 0 active alerts',
                                style: TextStyle(
                                  color: activeCount > 0
                                      ? EthioColors.goldBright
                                      : Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            },
                          )
                        : Text(
                            'Live safety responder ready',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                            ),
                          ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF991B1B),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _navigateToEmergencyMonitor,
              icon: const Icon(Icons.radar_rounded, size: 18),
              label: const Text(
                'Open Live SOS Monitor',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(double maxWidth) {
    final cards = [
      _buildSummaryCard(
        title: 'Total Users',
        value: '$_totalUsers',
        subtitle:
            '${_userCounts['tourist'] ?? 0} tourists • ${_userCounts['tour_guide'] ?? 0} guides',
        icon: Icons.people_alt_rounded,
        color: EthioColors.forestLight,
        onTap: () => _navigateToPage(1),
      ),
      _buildSummaryCard(
        title: 'Service Providers',
        value: '$_serviceProviders',
        subtitle: 'Hotels, dining & transport',
        icon: Icons.storefront_rounded,
        color: EthioColors.guideGreen,
        onTap: () => _navigateToPage(2),
      ),
      _buildSummaryCard(
        title: 'Entrance Revenue',
        value: '${_entrancePayments.toStringAsFixed(0)} ETB',
        subtitle: 'Verified heritage tickets',
        icon: Icons.payments_rounded,
        color: EthioColors.terracotta,
        onTap: () => _navigateToPage(3),
      ),
      _buildSummaryCard(
        title: 'AR Landmarks',
        value: '$_totalLandmarks',
        subtitle: 'Curated destinations & 3D',
        icon: Icons.view_in_ar_rounded,
        color: EthioColors.recommendation,
        onTap: () => _navigateToPage(4),
      ),
    ];

    if (_loadingStats) {
      return LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth >= 1060 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
          return _buildCardGrid(
            List.generate(4, (_) => _buildLoadingSummaryCard()),
            columns: cols,
          );
        },
      );
    }

    final cols = maxWidth >= 1060 ? 4 : (maxWidth >= 560 ? 2 : 1);
    return _buildCardGrid(cards, columns: cols);
  }

  Widget _buildCardGrid(List<Widget> items, {required int columns}) {
    if (columns == 1) {
      return Column(
        children: items
            .map((w) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: w,
                ))
            .toList(),
      );
    }
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += columns) {
      final slice = items.sublist(i, (i + columns).clamp(0, items.length));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int j = 0; j < slice.length; j++) ...[
              Expanded(child: slice[j]),
              if (j < slice.length - 1) const SizedBox(width: 14),
            ],
          ],
        ),
      );
      if (i + columns < items.length) {
        rows.add(const SizedBox(height: 14));
      }
    }
    return Column(children: rows);
  }

  Widget _buildLoadingSummaryCard() {
    return Container(
      height: 136,
      padding: const EdgeInsets.all(20),
      decoration: ethioGlassCard(isDark: _isDark, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _cardSubBg,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 90,
                height: 12,
                decoration: BoxDecoration(
                  color: _cardSubBg,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 65,
                height: 22,
                decoration: BoxDecoration(
                  color: _cardSubBg,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: ethioGlassCard(tint: color, isDark: _isDark, radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: _isDark ? 0.20 : 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: _textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Visual Charts ─────────────────────────────────────────────────────────

  Widget _buildPlatformOverviewChart() {
    final metrics = [
      PlatformMetricBar(
        label: 'Tourists',
        value: _userCounts['tourist'] ?? 0,
        color: EthioColors.forestLight,
        icon: Icons.explore_rounded,
      ),
      PlatformMetricBar(
        label: 'Guides',
        value: _userCounts['tour_guide'] ?? 0,
        color: EthioColors.gold,
        icon: Icons.tour_rounded,
      ),
      PlatformMetricBar(
        label: 'Providers',
        value: _serviceProviders,
        color: EthioColors.guideGreen,
        icon: Icons.storefront_rounded,
      ),
      PlatformMetricBar(
        label: 'Landmarks',
        value: _totalLandmarks,
        color: EthioColors.recommendation,
        icon: Icons.location_on_rounded,
      ),
      PlatformMetricBar(
        label: 'Bookings',
        value: _bookingStats['total'] ?? 0,
        color: EthioColors.terracotta,
        icon: Icons.book_online_rounded,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ethioGlassCard(isDark: _isDark, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Platform Overview',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _textPrimary,
                      ),
                    ),
                    Text(
                      'Live entity distribution across EthioAR',
                      style: TextStyle(fontSize: 12, color: _textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: EthioColors.forestLight.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Live Data',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _isDark
                        ? EthioColors.skyAccent
                        : EthioColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_loadingStats)
            const SizedBox(
              height: 185,
              child: Center(child: CircularProgressIndicator()),
            )
          else
            AdminPlatformOverviewChart(metrics: metrics, isDark: _isDark),
        ],
      ),
    );
  }

  Widget _buildBookingsStatusChart() {
    final slices = [
      BookingStatusSlice(
        label: 'Confirmed',
        count: _bookingStats['confirmed'] ?? 0,
        color: const Color(0xFF10B981),
      ),
      BookingStatusSlice(
        label: 'Pending',
        count: _bookingStats['pending'] ?? 0,
        color: EthioColors.goldBright,
      ),
      BookingStatusSlice(
        label: 'Completed',
        count: _bookingStats['completed'] ?? 0,
        color: EthioColors.forestLight,
      ),
      BookingStatusSlice(
        label: 'Cancelled',
        count: _bookingStats['cancelled'] ?? 0,
        color: EthioColors.emergency,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ethioGlassCard(isDark: _isDark, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bookings Breakdown',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          Text(
            'Current reservation lifecycle',
            style: TextStyle(fontSize: 12, color: _textSecondary),
          ),
          const SizedBox(height: 16),
          if (_loadingStats)
            const SizedBox(
              height: 210,
              child: Center(child: CircularProgressIndicator()),
            )
          else
            AdminBookingsDonutChart(slices: slices, isDark: _isDark),
        ],
      ),
    );
  }

  // ── Quick Actions & Live Alerts ───────────────────────────────────────────

  Widget _buildQuickActions() {
    final actions = [
      (
        'Manage Users',
        'Roles & access',
        Icons.people_alt_rounded,
        EthioColors.forestLight,
        () => _navigateToPage(1),
      ),
      (
        'Verify Providers',
        'Approve businesses',
        Icons.verified_rounded,
        EthioColors.guideGreen,
        () => _navigateToPage(2),
      ),
      (
        'Verify Payments',
        'Entrance tickets',
        Icons.payments_rounded,
        EthioColors.terracotta,
        () => _navigateToPage(3),
      ),
      (
        'Add Landmark',
        'Photos, video & 3D',
        Icons.add_location_alt_rounded,
        EthioColors.recommendation,
        () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddLandmarkPage()),
            ),
      ),
      (
        'Support Desk',
        'Live tourist chat',
        Icons.support_agent_rounded,
        EthioColors.providerBlue,
        () => _navigateToPage(6),
      ),
      (
        'System Config',
        'Keys & gateways',
        Icons.tune_rounded,
        EthioColors.gold,
        () => _navigateToPage(9),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ethioGlassCard(isDark: _isDark, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          Text(
            'Jump straight into daily admin workflows',
            style: TextStyle(fontSize: 12, color: _textSecondary),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final tileWidth =
                  c.maxWidth >= 460 ? (c.maxWidth - 12) / 2 : c.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: actions.map((a) {
                  return SizedBox(
                    width: tileWidth,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: a.$5,
                        borderRadius: BorderRadius.circular(16),
                        child: Ink(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: _cardSubBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: a.$4.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(a.$3, color: a.$4, size: 19),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      a.$1,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _textPrimary,
                                      ),
                                    ),
                                    Text(
                                      a.$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: _textSecondary,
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
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAlerts() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ethioGlassCard(isDark: _isDark, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Live Alerts',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          Text(
            'Items needing administrator attention',
            style: TextStyle(fontSize: 12, color: _textSecondary),
          ),
          const SizedBox(height: 16),
          if (_hasFirebase && _emergencyService != null)
            StreamBuilder<List<EmergencyAlert>>(
              stream: _emergencyService!.getEmergenciesStream(),
              builder: (context, snapshot) {
                final activeAlerts =
                    snapshot.data?.where((e) => e.isActive).toList() ?? [];
                if (activeAlerts.isEmpty) return const SizedBox.shrink();
                return _buildAlertTile(
                  icon: Icons.emergency_rounded,
                  title: 'SOS Emergency Active',
                  description:
                      '${activeAlerts.length} emergency response${activeAlerts.length > 1 ? 's' : ''} needed',
                  color: EthioColors.emergency,
                  onTap: _navigateToEmergencyMonitor,
                );
              },
            ),
          if (_hasFirebase && _paymentService != null)
            StreamBuilder<List<Payment>>(
              stream: _paymentService!.getEntrancePaymentsStream(),
              builder: (context, snapshot) {
                final pending =
                    snapshot.data?.where((p) => p.isPending).toList() ?? [];
                if (pending.isEmpty) return const SizedBox.shrink();
                return _buildAlertTile(
                  icon: Icons.receipt_long_rounded,
                  title: 'Payments Awaiting Verification',
                  description:
                      '${pending.length} entrance payment${pending.length > 1 ? 's' : ''} pending review',
                  color: EthioColors.terracotta,
                  onTap: () => _navigateToPage(3),
                );
              },
            ),
          _buildAlertTile(
            icon: Icons.verified_user_rounded,
            title: 'Admin Console Operational',
            description:
                '${_userCounts['admin'] ?? 1} administrator account active',
            color: const Color(0xFF10B981),
            onTap: () => _navigateToPage(9),
          ),
          if (_recentBookings.isNotEmpty)
            _buildAlertTile(
              icon: Icons.book_online_rounded,
              title: 'Recent Booking Activity',
              description:
                  '${_recentBookings.length} latest booking${_recentBookings.length > 1 ? 's' : ''} loaded',
              color: EthioColors.forestLight,
              onTap: () => _navigateToPage(5),
            ),
        ],
      ),
    );
  }

  Widget _buildAlertTile({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: _isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: _textPrimary,
                        ),
                      ),
                      Text(
                        description,
                        style: TextStyle(color: _textSecondary, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: color, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Recent Bookings & Activities ──────────────────────────────────────────

  List<Map<String, dynamic>> get _filteredBookings {
    if (_searchQuery.isEmpty) return _recentBookings;
    return _recentBookings.where((b) {
      final tourist = (b['touristName'] ?? '').toString().toLowerCase();
      final tour = (b['tourName'] ?? '').toString().toLowerCase();
      final status = (b['status'] ?? '').toString().toLowerCase();
      return tourist.contains(_searchQuery) ||
          tour.contains(_searchQuery) ||
          status.contains(_searchQuery);
    }).toList();
  }

  Widget _buildRecentBookingsTable() {
    final rows = _filteredBookings;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 620;
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: ethioGlassCard(isDark: _isDark, radius: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent Bookings',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                        Text(
                          'Latest tour & service bookings',
                          style:
                              TextStyle(fontSize: 12, color: _textSecondary),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: const Text('View All'),
                    onPressed: () => _navigateToPage(5),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_loadingStats)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (rows.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.inbox_outlined,
                            size: 42, color: _textSecondary),
                        const SizedBox(height: 8),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'No bookings match "$_searchQuery"'
                              : 'No recent bookings yet',
                          style: TextStyle(color: _textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              else if (isCompact)
                Column(
                  children: rows.map(_buildBookingMobileCard).toList(),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(_cardSubBg),
                    columns: [
                      DataColumn(
                          label: Text('ID',
                              style: TextStyle(
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w700))),
                      DataColumn(
                          label: Text('Tourist',
                              style: TextStyle(
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w700))),
                      DataColumn(
                          label: Text('Service',
                              style: TextStyle(
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w700))),
                      DataColumn(
                          label: Text('Status',
                              style: TextStyle(
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w700))),
                      DataColumn(
                          label: Text('Amount',
                              style: TextStyle(
                                  color: _textSecondary,
                                  fontWeight: FontWeight.w700))),
                    ],
                    rows: rows.map(_buildBookingDataRow).toList(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFF10B981);
      case 'completed':
        return EthioColors.forestLight;
      case 'pending':
        return EthioColors.gold;
      case 'cancelled':
        return EthioColors.emergency;
      default:
        return EthioColors.muted;
    }
  }

  Widget _buildBookingMobileCard(Map<String, dynamic> booking) {
    final touristName = booking['touristName'] as String? ?? 'Guest';
    final tourName = booking['tourName'] as String? ?? 'Service';
    final status = booking['status'] as String? ?? 'pending';
    final amount = booking['totalAmount'] as num? ?? 0;
    final color = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardSubBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  touristName,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tourName,
                  style: TextStyle(color: _textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${amount.toStringAsFixed(0)} ETB',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  DataRow _buildBookingDataRow(Map<String, dynamic> booking) {
    final bookingId = booking['id'] as String? ?? '—';
    final shortId =
        bookingId.length > 8 ? bookingId.substring(0, 8) : bookingId;
    final touristName = booking['touristName'] as String? ?? 'Guest';
    final tourName = booking['tourName'] as String? ?? 'Service';
    final status = booking['status'] as String? ?? 'pending';
    final amount = booking['totalAmount'] as num? ?? 0;
    final color = _statusColor(status);

    return DataRow(
      cells: [
        DataCell(Text(shortId, style: TextStyle(color: _textSecondary))),
        DataCell(Text(touristName,
            style:
                TextStyle(color: _textPrimary, fontWeight: FontWeight.w600))),
        DataCell(Text(tourName, style: TextStyle(color: _textPrimary))),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
        ),
        DataCell(Text('${amount.toStringAsFixed(0)} ETB',
            style:
                TextStyle(color: _textPrimary, fontWeight: FontWeight.w800))),
      ],
    );
  }

  Widget _buildRecentActivities() {
    final items = [
      (
        Icons.group_rounded,
        EthioColors.forestLight,
        'Registered Accounts',
        '$_totalUsers users across tourist, guide & provider roles',
      ),
      (
        Icons.storefront_rounded,
        EthioColors.guideGreen,
        'Partner Directory',
        '$_serviceProviders registered service providers',
      ),
      (
        Icons.view_in_ar_rounded,
        EthioColors.recommendation,
        'Heritage & AR Landmarks',
        '$_totalLandmarks destinations active in Explorer',
      ),
      (
        Icons.payments_rounded,
        EthioColors.terracotta,
        'Entrance Ticket Volume',
        '${_entrancePayments.toStringAsFixed(0)} ETB verified revenue',
      ),
      (
        Icons.calendar_today_rounded,
        EthioColors.gold,
        'Booking Pipeline',
        '${_bookingStats['total'] ?? 0} total (${_bookingStats['pending'] ?? 0} pending)',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ethioGlassCard(isDark: _isDark, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Pulse',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          Text(
            'Live database summary',
            style: TextStyle(fontSize: 12, color: _textSecondary),
          ),
          const SizedBox(height: 16),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: item.$2.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.$1, color: item.$2, size: 19),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$3,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: _textPrimary,
                          ),
                        ),
                        Text(
                          item.$4,
                          style: TextStyle(color: _textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Color(0xFF10B981),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation & Embedded Sub-Pages ───────────────────────────────────────

  void _navigateToPage(int index) {
    setState(() => _selectedIndex = index);
  }

  void _navigateToEmergencyMonitor() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdminEmergencyDashboard()),
    );
  }

  Widget _buildBookingsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBookingsStatusChart(),
          const SizedBox(height: 18),
          _buildRecentBookingsTable(),
        ],
      ),
    );
  }

  Widget _buildReportsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPlatformOverviewChart(),
          const SizedBox(height: 18),
          _buildBookingsStatusChart(),
          const SizedBox(height: 18),
          _buildRecentActivities(),
        ],
      ),
    );
  }

  Widget _buildActivityLogsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildRecentAlerts(),
          const SizedBox(height: 18),
          _buildRecentActivities(),
        ],
      ),
    );
  }
}
