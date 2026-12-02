import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/service_provider_service.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/snackbar_helper.dart';
import '../../models/reservation.dart';
import '../../models/service_provider.dart';
import '../../services/chat_service.dart';
import '../chat/chat_page.dart';
import 'register_provider_page.dart';
import 'provider_qr_scanner_page.dart';

class ProviderReservationsPage extends StatefulWidget {
  final bool showAppBar;
  final String? initialFilter;

  const ProviderReservationsPage({
    super.key,
    this.showAppBar = true,
    this.initialFilter,
  });

  @override
  State<ProviderReservationsPage> createState() => _ProviderReservationsPageState();
}

class _ProviderReservationsPageState extends State<ProviderReservationsPage> {
  final AuthService _auth = AuthService();
  final ServiceProviderService _service = ServiceProviderService();
  final ChatService _chatService = ChatService();

  ServiceProvider? _provider;
  bool _loadingProfile = true;
  late String _statusFilter;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialFilter ?? 'all';
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;
    if (user != null) {
      final p = await _service.getProviderByUserId(user.uid);
      if (mounted) {
        setState(() {
          _provider = p;
          _loadingProfile = false;
        });
      }
    } else {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return _buildScaffold(
        title: 'Reservations',
        body: const Center(child: Text('Please log in as a provider.')),
      );
    }

    if (_loadingProfile) {
      return _buildScaffold(
        title: 'Incoming Reservations',
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_provider == null) {
      return _buildScaffold(
        title: 'Incoming Reservations',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.storefront, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                const Text(
                  'No Business Registered',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please register your business profile to start receiving tourist bookings.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_business),
                  label: const Text('Register Business'),
                  onPressed: () async {
                    final res = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => const RegisterProviderPage()),
                    );
                    if (res == true) _loadProfile();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final queryTarget = _provider!.id.isNotEmpty ? _provider!.id : user.uid;

    return _buildScaffold(
      title: 'Incoming Reservations',
      actions: [
        IconButton(
          icon: const Icon(Icons.qr_code_scanner_rounded),
          tooltip: 'Scan QR Ticket',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProviderQRScannerPage(providerId: queryTarget),
              ),
            );
          },
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Business header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.teal.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.teal.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.business, color: Colors.teal.shade800, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Managing bookings for: ${_provider!.businessName}',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal.shade900, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Expanded(
            child: StreamBuilder<List<Reservation>>(
              stream: _service.getProviderReservationsStream(queryTarget),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allList = snapshot.data ?? [];
                final list = _statusFilter == 'all'
                    ? allList
                    : allList.where((r) {
                        switch (_statusFilter) {
                          case 'pending':
                            return r.isPending;
                          case 'awaiting_payment':
                            return r.isAwaitingPayment;
                          case 'ready_qr':
                            return r.isConfirmed && r.isPaid && !r.qrUsed;
                          case 'completed':
                            return r.isCompleted || r.qrUsed;
                          default:
                            return true;
                        }
                      }).toList();

                return Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip('All (${allList.length})', 'all'),
                          const SizedBox(width: 6),
                          _filterChip('Pending (${allList.where((r) => r.isPending).length})', 'pending'),
                          const SizedBox(width: 6),
                          _filterChip('Awaiting Pay (${allList.where((r) => r.isAwaitingPayment).length})', 'awaiting_payment'),
                          const SizedBox(width: 6),
                          _filterChip('Ready QR (${allList.where((r) => r.isConfirmed && r.isPaid && !r.qrUsed).length})', 'ready_qr'),
                          const SizedBox(width: 6),
                          _filterChip('Completed (${allList.where((r) => r.isCompleted || r.qrUsed).length})', 'completed'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: list.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: Colors.teal.shade50,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.inbox, size: 64, color: Colors.teal.shade700),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      allList.isEmpty ? 'No Reservations Yet' : 'No Matching Reservations',
                                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      allList.isEmpty
                                          ? 'When tourists request or book your services, they will appear here.'
                                          : 'Switch filter above to view reservations in other stages.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              itemCount: list.length,
                              itemBuilder: (context, i) {
                                final r = list[i];
                                final bool isReadyQr = r.isConfirmed && r.isPaid && !r.qrUsed;
                                final bool isDone = r.isCompleted || r.qrUsed;

                                String statusLabel;
                                Color statusColor;
                                Color statusBg;
                                if (r.isPending) {
                                  statusLabel = 'PENDING APPROVAL';
                                  statusColor = Colors.orange.shade900;
                                  statusBg = Colors.orange.shade50;
                                } else if (r.isAwaitingPayment) {
                                  statusLabel = 'AWAITING PAYMENT';
                                  statusColor = Colors.deepOrange.shade800;
                                  statusBg = Colors.deepOrange.shade50;
                                } else if (isReadyQr) {
                                  statusLabel = 'PAID • SCAN QR';
                                  statusColor = Colors.green.shade800;
                                  statusBg = Colors.green.shade50;
                                } else if (isDone) {
                                  statusLabel = 'COMPLETED • QR EXPIRED';
                                  statusColor = Colors.teal.shade800;
                                  statusBg = Colors.teal.shade50;
                                } else if (r.isDeclined) {
                                  statusLabel = r.isRefunded ? 'DECLINED • REFUNDED' : 'DECLINED';
                                  statusColor = Colors.red.shade800;
                                  statusBg = Colors.red.shade50;
                                } else if (r.isCancelled) {
                                  statusLabel = r.isRefunded ? 'CANCELLED • REFUNDED' : 'CANCELLED';
                                  statusColor = Colors.grey.shade800;
                                  statusBg = Colors.grey.shade200;
                                } else {
                                  statusLabel = r.status.toUpperCase();
                                  statusColor = Colors.blueGrey.shade800;
                                  statusBg = Colors.blueGrey.shade50;
                                }

                                return Card(
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  elevation: 2,
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                r.serviceName.isNotEmpty ? r.serviceName : 'Service Booking',
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: statusBg,
                                                borderRadius: BorderRadius.circular(10),
                                                border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                                              ),
                                              child: Text(
                                                statusLabel,
                                                style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10.5),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text('Tourist: ${r.touristName} (${r.touristPhone.isNotEmpty ? r.touristPhone : r.touristEmail})', style: const TextStyle(fontSize: 13)),
                                        const SizedBox(height: 4),
                                        Text('Dates: ${r.formattedDates} • ${r.numberOfGuests} Guests • Total: ${r.formattedTotal}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                                        if (r.specialRequests.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text('Note: "${r.specialRequests}"', style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                                        ],
                                        if (r.hasReview) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            'Tourist Rating: ${r.ratingGiven!.toStringAsFixed(1)} ★${(r.reviewText?.isNotEmpty ?? false) ? ' — "${r.reviewText}"' : ''}',
                                            style: TextStyle(fontSize: 12, color: Colors.amber.shade900, fontWeight: FontWeight.w600),
                                          ),
                                        ],
                                        const Divider(height: 16),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          alignment: WrapAlignment.spaceBetween,
                                          children: [
                                            OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.teal.shade800,
                                                side: BorderSide(color: Colors.teal.shade300),
                                              ),
                                              icon: const Icon(Icons.chat_bubble_outline, size: 16),
                                              label: const Text('Message Tourist', style: TextStyle(fontSize: 12)),
                                              onPressed: () async {
                                                final conv = await _chatService.getOrCreateConversation(
                                                  currentUserId: user.uid,
                                                  currentUserName: _provider?.businessName ?? 'Provider',
                                                  currentUserRole: 'provider',
                                                  otherUserId: r.touristId,
                                                  otherUserName: r.touristName.isNotEmpty ? r.touristName : 'Tourist',
                                                  otherUserRole: 'tourist',
                                                  channelType: 'provider_tourist',
                                                );
                                                if (context.mounted) {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) => ChatPage(
                                                        chatId: conv.id,
                                                        otherUserId: r.touristId,
                                                        otherUserName: r.touristName.isNotEmpty ? r.touristName : 'Tourist',
                                                        otherUserRole: 'tourist',
                                                        channelType: 'provider_tourist',
                                                      ),
                                                    ),
                                                  );
                                                }
                                              },
                                            ),
                                            if (r.isPending) ...[
                                              OutlinedButton(
                                                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                                onPressed: () async {
                                                  await _service.updateReservationStatus(r.id, 'declined');
                                                  if (context.mounted) {
                                                    SnackbarHelper.show(
                                                      context,
                                                      r.isPaid
                                                          ? 'Reservation declined and payment marked for refund.'
                                                          : 'Reservation declined.',
                                                    );
                                                  }
                                                },
                                                child: const Text('Decline'),
                                              ),
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.teal.shade700,
                                                  foregroundColor: Colors.white,
                                                ),
                                                icon: const Icon(Icons.check_circle_outline, size: 16),
                                                onPressed: () async {
                                                  await _service.acceptAndRequestPayment(r);
                                                  if (context.mounted) {
                                                    SnackbarHelper.show(
                                                      context,
                                                      r.isPaid
                                                          ? 'Reservation confirmed! Tourist can now view their QR ticket.'
                                                          : 'Reservation accepted! Tourist notified to complete payment.',
                                                    );
                                                  }
                                                },
                                                label: Text(r.isPaid ? 'Confirm Booking' : 'Accept & Request Payment'),
                                              ),
                                            ],
                                            if (isReadyQr)
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.green.shade700,
                                                  foregroundColor: Colors.white,
                                                ),
                                                icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                                                label: const Text('Scan QR Ticket'),
                                                onPressed: () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) => ProviderQRScannerPage(
                                                        providerId: queryTarget,
                                                        initialTicketCode: r.effectiveQrToken,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String key) {
    final selected = _statusFilter == key;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => setState(() => _statusFilter = key),
    );
  }

  Widget _buildScaffold({
    required String title,
    required Widget body,
    List<Widget>? actions,
  }) {
    if (widget.showAppBar) {
      return AppScaffold(
        title: title,
        actions: actions,
        body: body,
      );
    } else {
      return Scaffold(
        body: body,
      );
    }
  }
}
