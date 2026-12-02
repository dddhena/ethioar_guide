import 'package:flutter/material.dart';
import 'provider_dashboard_page.dart';
import 'provider_reservations_page.dart';
import 'provider_payments_page.dart';
import 'provider_edit_profile_page.dart';
import 'provider_services_page.dart';
import 'provider_qr_scanner_page.dart';
import 'register_provider_page.dart';
import '../../models/service_provider.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/root_back_guard.dart';
import '../../services/auth_service.dart';
import '../../services/service_provider_service.dart';
import '../../services/session_service.dart';
import '../../services/theme_service.dart';
import '../chat/conversations_list_page.dart';

class ProviderNavigationWrapper extends StatefulWidget {
  final int initialIndex;
  final ServiceProvider? provider;

  const ProviderNavigationWrapper({
    super.key,
    this.initialIndex = 0,
    this.provider,
  });

  @override
  State<ProviderNavigationWrapper> createState() => _ProviderNavigationWrapperState();
}

class _ProviderNavigationWrapperState extends State<ProviderNavigationWrapper> {
  int _selectedTabIndex = 0;
  final AuthService _auth = AuthService();
  final ServiceProviderService _providerService = ServiceProviderService();
  final ThemeService _themeService = ThemeService();
  ServiceProvider? _provider;
  bool _loadingProvider = false;

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialIndex;
    _provider = widget.provider;
    if (_provider == null) {
      _loadProvider();
    }
  }

  Future<void> _loadProvider() async {
    final user = _auth.currentUser;
    if (user == null) return;
    setState(() => _loadingProvider = true);
    final p = await _providerService.getProviderByUserId(user.uid);
    if (mounted) {
      setState(() {
        _provider = p;
        _loadingProvider = false;
      });
    }
  }

  void _openQrScanner() {
    final user = _auth.currentUser;
    final targetId = _provider?.id.isNotEmpty == true ? _provider!.id : (user?.uid ?? '');
    if (targetId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProviderQRScannerPage(providerId: targetId),
      ),
    );
  }

  void _openManageServices() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProviderServicesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RootBackGuard(
      onBackToHomeTab: () {
        if (_selectedTabIndex != 0) {
          setState(() => _selectedTabIndex = 0);
          return true;
        }
        return false;
      },
      child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Provider Portal'),
        actions: [
          if (_provider != null) ...[
            IconButton(
              icon: const Icon(Icons.design_services_outlined),
              tooltip: 'Manage Services & Pricing',
              onPressed: _openManageServices,
            ),
            IconButton(
              icon: const Icon(Icons.qr_code_scanner_rounded),
              tooltip: 'Scan Tourist QR Ticket',
              onPressed: _openQrScanner,
            ),
          ],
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
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await SessionService().logout(context, reason: 'Signed out successfully.');
            },
          ),
          const NotificationBellButton(),
        ],
      ),
      body: IndexedStack(
        index: _selectedTabIndex,
        children: [
          ProviderDashboardPage(
            provider: _provider,
            onSelectTab: (idx) => setState(() => _selectedTabIndex = idx),
          ),
          const ProviderReservationsPage(showAppBar: false),
          const ConversationsListPage(showAppBar: false),
          const ProviderPaymentsPage(showAppBar: false),
          _provider != null
              ? ProviderEditProfilePage(
                  provider: _provider!,
                  isEmbedded: true,
                  onProfileUpdated: (updated) {
                    if (mounted) {
                      setState(() => _provider = updated);
                    }
                  },
                )
              : _loadingProvider
                  ? const Center(child: CircularProgressIndicator())
                  : Center(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_business),
                        label: const Text('Register Business'),
                        onPressed: () async {
                          final ok = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(builder: (_) => const RegisterProviderPage()),
                          );
                          if (ok == true) _loadProvider();
                        },
                      ),
                    ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigationBar(isDark),
      ),
    );
  }

  Widget _buildBottomNavigationBar(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.dashboard,
                label: 'Dashboard',
                isSelected: _selectedTabIndex == 0,
                onTap: () {
                  setState(() {
                    _selectedTabIndex = 0;
                  });
                },
              ),
              _buildNavItem(
                icon: Icons.event,
                label: 'Reservations',
                isSelected: _selectedTabIndex == 1,
                onTap: () {
                  setState(() {
                    _selectedTabIndex = 1;
                  });
                },
              ),
              _buildNavItem(
                icon: Icons.chat,
                label: 'Messages',
                isSelected: _selectedTabIndex == 2,
                onTap: () {
                  setState(() {
                    _selectedTabIndex = 2;
                  });
                },
              ),
              _buildNavItem(
                icon: Icons.payment,
                label: 'Payments',
                isSelected: _selectedTabIndex == 3,
                onTap: () {
                  setState(() {
                    _selectedTabIndex = 3;
                  });
                },
              ),
              _buildNavItem(
                icon: Icons.person,
                label: 'Profile',
                isSelected: _selectedTabIndex == 4,
                onTap: () {
                  setState(() {
                    _selectedTabIndex = 4;
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.blue : Colors.grey,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isSelected ? Colors.blue : Colors.grey,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}