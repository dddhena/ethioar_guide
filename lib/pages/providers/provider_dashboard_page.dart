import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/service_provider.dart';
import '../../services/auth_service.dart';
import '../../services/service_provider_service.dart';
import '../../widgets/root_back_guard.dart';
import 'register_provider_page.dart';
import 'provider_reservations_page.dart';
import 'provider_services_page.dart';
import 'provider_qr_scanner_page.dart';
import 'provider_payments_page.dart';
import 'provider_edit_profile_page.dart';

class ProviderDashboardPage extends StatefulWidget {
  final ServiceProvider? provider;
  final ValueChanged<int>? onSelectTab;

  const ProviderDashboardPage({
    super.key,
    this.provider,
    this.onSelectTab,
  });

  @override
  State<ProviderDashboardPage> createState() => _ProviderDashboardPageState();
}

class _ProviderDashboardPageState extends State<ProviderDashboardPage> {
  final AuthService _auth = AuthService();
  final ServiceProviderService _service = ServiceProviderService();

  ServiceProvider? _provider;
  bool _loading = true;
  String _selectedPeriod = 'Today'; // 'Today', 'This Week', 'All Time'
  StreamSubscription<Map<String, dynamic>>? _statsSub;
  StreamSubscription<int>? _servicesCountSub;
  int _servicesCount = -1; // -1 = not loaded yet

  Map<String, dynamic> _dashboardStats = {
    'reservationsCount': 0,
    'confirmedReservations': 0,
    'pendingCount': 0,
    'awaitingPaymentCount': 0,
    'readyQrCount': 0,
    'completedCount': 0,
    'todayReservationsCount': 0,
    'weekReservationsCount': 0,
    'totalEarnings': 0.0,
    'todayEarnings': 0.0,
    'weekEarnings': 0.0,
    'unreadMessagesCount': 0,
    'rating': 0.0,
    'reviewCount': 0,
    'approvalStatus': 'pending',
  };

  @override
  void initState() {
    super.initState();
    _provider = widget.provider;
    if (_provider != null) {
      _loading = false;
      _subscribeStats(_provider!.id);
    } else {
      _loadProviderProfile();
    }
  }

  @override
  void didUpdateWidget(covariant ProviderDashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.provider != null && widget.provider != oldWidget.provider) {
      _provider = widget.provider;
      _loading = false;
      _subscribeStats(_provider!.id);
    }
  }

  @override
  void dispose() {
    _statsSub?.cancel();
    _servicesCountSub?.cancel();
    super.dispose();
  }

  void _subscribeStats(String providerId) {
    _statsSub?.cancel();
    _statsSub = _service.getProviderDashboardStatsStream(providerId).listen((stats) {
      if (mounted && stats.isNotEmpty) {
        setState(() {
          _dashboardStats = stats;
        });
      }
    });
    _servicesCountSub?.cancel();
    _servicesCountSub = _service.getServiceCountStream(providerId).listen((count) {
      if (mounted) {
        setState(() => _servicesCount = count);
      }
    });
  }

  Future<void> _loadProviderProfile() async {
    final user = _auth.currentUser;
    if (user != null) {
      final p = await _service.getProviderByUserId(user.uid);
      if (mounted) {
        setState(() {
          _provider = p;
          _loading = false;
        });
        if (p != null) {
          _subscribeStats(p.id);
        }
      }
    } else {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openReservations({String? initialFilter}) {
    if (widget.onSelectTab != null && initialFilter == null) {
      widget.onSelectTab!(1);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProviderReservationsPage(
            showAppBar: true,
            initialFilter: initialFilter,
          ),
        ),
      );
    }
  }

  void _openServices() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProviderServicesPage()),
    );
  }

  void _openQrScanner() {
    final targetId = _provider?.id.isNotEmpty == true ? _provider!.id : (_auth.currentUser?.uid ?? '');
    if (targetId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProviderQRScannerPage(providerId: targetId)),
    );
  }

  void _openEditProfile() {
    if (widget.onSelectTab != null) {
      widget.onSelectTab!(4);
    } else if (_provider != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ProviderEditProfilePage(provider: _provider!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RootBackGuard(
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Provider Dashboard')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_provider == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Provider Dashboard')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.store_mall_directory_outlined, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                const Text(
                  'No Business Registered Yet',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Register your hotel, restaurant, or transport business to manage services and receive bookings.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_business),
                  label: const Text('Register Business Now'),
                  onPressed: () async {
                    final res = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => const RegisterProviderPage()),
                    );
                    if (res == true) _loadProviderProfile();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final liveStatus = (_dashboardStats['approvalStatus'] as String?) ?? _provider!.approvalStatus;
    final isApproved = liveStatus.toLowerCase() == 'approved';
    final isRejected = liveStatus.toLowerCase() == 'rejected';
    final statusBadgeLabel = isApproved
        ? 'Verified & Active'
        : isRejected
            ? 'Verification Rejected'
            : 'Pending Admin Verification';
    final statusColor = isApproved
        ? Colors.green.shade700
        : isRejected
            ? Colors.red.shade700
            : Colors.orange.shade800;
    final statusBg = isApproved
        ? Colors.green.shade50
        : isRejected
            ? Colors.red.shade50
            : Colors.orange.shade50;
    final statusBorder = isApproved
        ? Colors.green.shade300
        : isRejected
            ? Colors.red.shade300
            : Colors.orange.shade300;

    final int periodReservations = _selectedPeriod == 'Today'
        ? ((_dashboardStats['todayReservationsCount'] as int?) ?? 0)
        : _selectedPeriod == 'This Week'
            ? ((_dashboardStats['weekReservationsCount'] as int?) ?? 0)
            : ((_dashboardStats['reservationsCount'] as int?) ?? 0);

    final double periodEarnings = _selectedPeriod == 'Today'
        ? ((_dashboardStats['todayEarnings'] as num?) ?? 0.0).toDouble()
        : _selectedPeriod == 'This Week'
            ? ((_dashboardStats['weekEarnings'] as num?) ?? 0.0).toDouble()
            : ((_dashboardStats['totalEarnings'] as num?) ?? 0.0).toDouble();
    final double allTimeEarnings = ((_dashboardStats['totalEarnings'] as num?) ?? 0.0).toDouble();

    final liveRating = ((_dashboardStats['rating'] as num?) ?? _provider!.rating).toDouble();
    final liveReviews = (_dashboardStats['reviewCount'] as int?) ?? _provider!.reviewCount;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadProviderProfile,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back!',
                        style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                      ),
                      Text(
                        _provider!.businessName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.teal.shade100,
                  child: Text(_provider!.typeIcon, style: const TextStyle(fontSize: 28)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Business Summary Header Card
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.business, color: Colors.teal.shade700, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _provider!.businessName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_provider!.typeDisplayName} • ${_provider!.city}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: statusBg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: statusBorder),
                                ),
                                child: Text(
                                  statusBadgeLabel,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.blue.shade300),
                                ),
                                child: Text(
                                  '${liveRating.toStringAsFixed(1)} ★ ($liveReviews)',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue),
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

            if (!isApproved) ...[
              const SizedBox(height: 12),
              Card(
                color: statusBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: statusBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        isRejected ? Icons.error_outline : Icons.hourglass_top_rounded,
                        color: statusColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isRejected
                              ? 'Your business verification was declined. Update your business details in Profile and contact an admin.'
                              : 'Your business is pending admin approval. You can add rooms/menus/vehicles in Manage Services while verification completes.',
                          style: TextStyle(fontSize: 12, color: statusColor),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Verified providers must register services before tourists can book.
            if (isApproved && _servicesCount == 0) ...[
              const SizedBox(height: 12),
              Card(
                color: Colors.teal.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.teal.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.design_services_outlined, color: Colors.teal.shade800),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your business is verified! Add your services (rooms, menus, vehicles) so tourists can find and book you.',
                          style: TextStyle(fontSize: 12, color: Colors.teal.shade900),
                        ),
                      ),
                      TextButton(
                        onPressed: _openServices,
                        child: const Text('Add Services', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 14),
            _buildWorkflowActionBanner(),
            const SizedBox(height: 16),

            // Quick Overview Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Quick Overview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.teal.shade200),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedPeriod,
                      isDense: true,
                      icon: Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.teal.shade700),
                      style: TextStyle(fontSize: 12, color: Colors.teal.shade800, fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(value: 'Today', child: Text('Today')),
                        DropdownMenuItem(value: 'This Week', child: Text('This Week')),
                        DropdownMenuItem(value: 'All Time', child: Text('All Time')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedPeriod = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Overview Cards
            Row(
              children: [
                Expanded(
                  child: _buildOverviewCard(
                    icon: Icons.book_online,
                    title: 'Reservations',
                    value: '$periodReservations',
                    subtitle: '${_dashboardStats['confirmedReservations']} ready / done',
                    color: const Color(0xFF6366F1),
                    onTap: () => _openReservations(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildOverviewCard(
                    icon: Icons.payments,
                    title: 'Earnings',
                    value: '${periodEarnings.toStringAsFixed(0)} ETB',
                    subtitle: _selectedPeriod == 'All Time'
                        ? 'All-time verified revenue'
                        : '$_selectedPeriod • All-time: ${allTimeEarnings.toStringAsFixed(0)} ETB',
                    color: const Color(0xFF10B981),
                    onTap: () {
                      if (widget.onSelectTab != null) {
                        widget.onSelectTab!(3);
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ProviderPaymentsPage()),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildOverviewCard(
                    icon: Icons.chat_bubble,
                    title: 'Messages',
                    value: _dashboardStats['unreadMessagesCount'].toString(),
                    subtitle: 'Unread messages',
                    color: const Color(0xFFF59E0B),
                    onTap: widget.onSelectTab != null ? () => widget.onSelectTab!(2) : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildOverviewCard(
                    icon: Icons.star_rate,
                    title: 'Rating',
                    value: liveRating.toStringAsFixed(1),
                    subtitle: '$liveReviews reviews',
                    color: const Color(0xFFEC4899),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const Text(
              'Quick Access',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _buildQuickAccessCard(
                        icon: Icons.design_services_outlined,
                        title: 'Manage Services',
                        subtitle: 'Rooms, menus & rates',
                        color: Colors.teal.shade700,
                        onTap: _openServices,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildQuickAccessCard(
                        icon: Icons.qr_code_scanner_rounded,
                        title: 'Scan QR Ticket',
                        subtitle: 'Check in & expire pass',
                        color: Colors.green.shade700,
                        onTap: _openQrScanner,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildQuickAccessCard(
                        icon: Icons.event_available,
                        title: 'Reservations',
                        subtitle: 'Accept requests & chat',
                        color: Colors.indigo.shade600,
                        onTap: () => _openReservations(),
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildQuickAccessCard(
                        icon: Icons.storefront_outlined,
                        title: 'Business & Media',
                        subtitle: 'Photos, GPS & amenities',
                        color: Colors.orange.shade700,
                        onTap: _openEditProfile,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildWorkflowActionBanner() {
    final pending = (_dashboardStats['pendingCount'] as int?) ?? 0;
    final awaiting = (_dashboardStats['awaitingPaymentCount'] as int?) ?? 0;
    final readyQr = (_dashboardStats['readyQrCount'] as int?) ?? 0;
    if (pending == 0 && awaiting == 0 && readyQr == 0) {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        if (pending > 0)
          Card(
            color: Colors.amber.shade50,
            child: ListTile(
              leading: Icon(Icons.notifications_active, color: Colors.amber.shade900),
              title: Text(
                '$pending New Reservation Request${pending == 1 ? '' : 's'}',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber.shade900),
              ),
              subtitle: const Text('Tap to accept & request payment from tourist'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _openReservations(initialFilter: 'pending'),
            ),
          ),
        if (awaiting > 0)
          Card(
            color: Colors.deepOrange.shade50,
            child: ListTile(
              leading: Icon(Icons.hourglass_top, color: Colors.deepOrange.shade800),
              title: Text(
                '$awaiting Awaiting Tourist Payment',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange.shade900),
              ),
              subtitle: const Text('Accepted bookings waiting for tourist checkout'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _openReservations(initialFilter: 'awaiting_payment'),
            ),
          ),
        if (readyQr > 0)
          Card(
            color: Colors.green.shade50,
            child: ListTile(
              leading: Icon(Icons.qr_code_scanner_rounded, color: Colors.green.shade800),
              title: Text(
                '$readyQr Paid Booking${readyQr == 1 ? '' : 's'} Ready for QR Check-In',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade900),
              ),
              subtitle: const Text('Tap to scan tourist QR ticket & complete check-in'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: _openQrScanner,
            ),
          ),
      ],
    );
  }

  Widget _buildQuickAccessCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.1),
                color.withValues(alpha: 0.05),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
