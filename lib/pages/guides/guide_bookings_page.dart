import 'package:flutter/material.dart';
import '../../models/booking.dart';
import '../../models/guide.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/guide_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/snackbar_helper.dart';
import '../chat/chat_page.dart';
import 'guide_qr_scanner_page.dart';

class GuideBookingsPage extends StatefulWidget {
  final Guide guide;
  final int initialTab;

  const GuideBookingsPage({super.key, required this.guide, this.initialTab = 0});

  @override
  State<GuideBookingsPage> createState() => _GuideBookingsPageState();
}

class _GuideBookingsPageState extends State<GuideBookingsPage> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final GuideService _guides = GuideService();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this, initialIndex: widget.initialTab.clamp(0, 2));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Color _statusColor(Booking b) {
    if (b.isAwaitingPayment) return Colors.deepOrange.shade800;
    if (b.isConfirmed) return Colors.green.shade800;
    if (b.isCancelled) return Colors.red.shade800;
    if (b.isCompleted) return Colors.blue.shade800;
    return Colors.amber.shade900;
  }

  Color _statusBg(Booking b) {
    if (b.isAwaitingPayment) return Colors.deepOrange.shade50;
    if (b.isConfirmed) return Colors.green.shade50;
    if (b.isCancelled) return Colors.red.shade50;
    if (b.isCompleted) return Colors.blue.shade50;
    return Colors.amber.shade50;
  }

  String _statusLabel(Booking b) {
    if (b.isAwaitingPayment) return 'AWAITING PAYMENT';
    if (b.isConfirmed && b.isPaid && !b.qrUsed) return 'PAID • SCAN QR';
    if (b.isCompleted || b.qrUsed) return 'COMPLETED • QR EXPIRED';
    return b.status.toUpperCase();
  }

  Future<void> _acceptAndRequestPaymentDialog(Booking b) async {
    final amountCtrl = TextEditingController(
      text: b.totalAmount > 0 ? b.totalAmount.toStringAsFixed(0) : '1500',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Accept & Request Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Accept ${b.touristName}\'s request for "${b.tourName}" on ${b.formattedTourDate}.'),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Tour Amount to Request (ETB)',
                prefixIcon: Icon(Icons.payments_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'The tourist will be notified to pay this amount before receiving their single-use QR Pass.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: EthioColors.forest,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Accept & Ask Payment'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final parsedAmount = double.tryParse(amountCtrl.text.trim()) ?? b.totalAmount;
    await _guides.acceptAndRequestPayment(b, agreedAmount: parsedAmount);
    if (mounted) {
      SnackbarHelper.show(context, 'Accepted! Payment request (${parsedAmount.toStringAsFixed(0)} ETB) sent to tourist.');
    }
  }

  Future<void> _messageTourist(Booking b) async {
    final user = AuthService().currentUser;
    if (user == null || b.touristId.isEmpty) return;
    final conv = await ChatService().getOrCreateConversation(
      currentUserId: user.uid,
      currentUserName: widget.guide.name,
      currentUserRole: 'tour_guide',
      otherUserId: b.touristId,
      otherUserName: b.touristName.isEmpty ? 'Tourist' : b.touristName,
      otherUserRole: 'tourist',
      channelType: 'guide_tourist',
    );
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatPage(
          chatId: conv.id,
          otherUserId: b.touristId,
          otherUserName: b.touristName.isEmpty ? 'Tourist' : b.touristName,
          otherUserRole: 'tourist',
          channelType: 'guide_tourist',
        ),
      ),
    );
  }

  void _openScanner({String? ticketCode}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GuideQrScannerPage(
          guide: widget.guide,
          initialTicketCode: ticketCode,
        ),
      ),
    );
  }

  Widget _bookingCard(Booking b, {required bool showActions}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    b.tourName.isEmpty ? 'Tour booking' : b.tourName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: _statusBg(b), borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    _statusLabel(b),
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: _statusColor(b)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Tourist: ${b.touristName.isEmpty ? b.touristEmail : b.touristName}'),
            Text(
              'Date: ${b.formattedTourDate}  •  ${b.numberOfParticipants} participants  •  ${b.formattedTotal}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            if (b.notes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Note: "${b.notes}"', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
              ),
            if (b.isAwaitingPayment)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Waiting for tourist to complete payment...',
                  style: TextStyle(fontSize: 12, color: Colors.deepOrange.shade800, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.chat, size: 16),
                  label: const Text('Message'),
                  onPressed: () => _messageTourist(b),
                ),
                if (showActions && b.isPending) ...[
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: () async {
                      await _guides.updateBookingStatus(b, 'cancelled');
                      if (mounted) SnackbarHelper.show(context, 'Booking declined');
                    },
                    child: const Text('Decline'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: EthioColors.forest,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _acceptAndRequestPaymentDialog(b),
                    icon: const Icon(Icons.payments_outlined, size: 16),
                    label: const Text('Accept & Ask Payment'),
                  ),
                ],
                if (showActions && b.isConfirmed && b.isPaid && !b.qrUsed)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade800,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _openScanner(ticketCode: b.effectiveQrToken),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                    label: const Text('Scan QR & Start Service'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _list({required List<Booking> Function(List<Booking>) filter, required bool showActions, String empty = 'No bookings'}) {
    return StreamBuilder<List<Booking>>(
      stream: _guides.getGuideBookingsStream(
        widget.guide.id,
        guideUserId: widget.guide.userId,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = filter(snapshot.data ?? []);
        if (list.isEmpty) {
          return Center(child: Text(empty, style: const TextStyle(color: Colors.grey)));
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, i) => _bookingCard(list[i], showActions: showActions),
        );
      },
    );
  }

  Widget _summary() {
    return StreamBuilder<List<Booking>>(
      stream: _guides.getGuideBookingsStream(
        widget.guide.id,
        guideUserId: widget.guide.userId,
      ),
      builder: (context, snapshot) {
        final all = snapshot.data ?? [];
        final pending = all.where((b) => b.isPending).length;
        final awaiting = all.where((b) => b.isAwaitingPayment).length;
        final confirmed = all.where((b) => b.isConfirmed).length;
        final completed = all.where((b) => b.isCompleted).length;
        Widget chip(String label, int count, Color color) => Expanded(
              child: Card(
                color: color.withValues(alpha: 0.08),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    children: [
                      Text('$count', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                      Text(label, style: TextStyle(fontSize: 10.5, color: color)),
                    ],
                  ),
                ),
              ),
            );
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              chip('Requests', pending, Colors.amber.shade900),
              chip('Unpaid', awaiting, Colors.deepOrange.shade800),
              chip('Ready QR', confirmed, Colors.green.shade800),
              chip('Done', completed, Colors.blue.shade800),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guide Bookings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded),
            tooltip: 'Scan Tourist QR Pass',
            onPressed: () => _openScanner(),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Requests'),
            Tab(text: 'All Bookings'),
            Tab(text: 'Schedule'),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _summary(),
                  Expanded(
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _list(
                          filter: (l) => l.where((b) => b.isPending || b.isAwaitingPayment).toList(),
                          showActions: true,
                          empty: 'No pending or awaiting-payment requests',
                        ),
                        _list(
                          filter: (l) => l,
                          showActions: true,
                          empty: 'No bookings yet',
                        ),
                        _list(
                          filter: (l) {
                            final upcoming = l.where((b) => !b.isCancelled).toList();
                            upcoming.sort((a, b) => a.tourDate.compareTo(b.tourDate));
                            return upcoming;
                          },
                          showActions: true,
                          empty: 'No upcoming tours on your schedule',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
