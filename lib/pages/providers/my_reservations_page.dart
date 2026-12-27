import 'package:flutter/material.dart';
import '../../models/provider_service.dart';
import '../../models/reservation.dart';
import '../../models/service_provider.dart';
import '../../services/auth_service.dart';
import '../../services/service_provider_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/snackbar_helper.dart';
import '../booking/booking_payment_flow_page.dart';
import '../chat/chat_page.dart';
import '../../widgets/qr_ticket_modal.dart';

class MyReservationsPage extends StatefulWidget {
  const MyReservationsPage({super.key});

  @override
  State<MyReservationsPage> createState() => _MyReservationsPageState();
}

class _MyReservationsPageState extends State<MyReservationsPage> {
  final AuthService _auth = AuthService();
  final ServiceProviderService _service = ServiceProviderService();
  final ChatService _chatService = ChatService();

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return AppScaffold(
        title: 'My Reservations',
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('Please log in to view your reservations.'),
            ],
          ),
        ),
      );
    }

    return AppScaffold(
      title: 'My Reservations',
      body: StreamBuilder<List<Reservation>>(
        stream: _service.getTouristReservationsStream(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final list = snapshot.data ?? [];

          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    const Text(
                      'No reservations yet',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Explore top Ethiopian hotels, cultural restaurants, and transport services to book your stay!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Explore Services'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: list.length,
            itemBuilder: (context, i) {
              return _buildReservationCard(list[i], user);
            },
          );
        },
      ),
    );
  }

  Future<void> _openPayNow(Reservation r) async {
    final prov = await _service.getProviderById(r.providerId) ??
        ServiceProvider(
          id: r.providerId,
          userId: r.providerId,
          businessName: r.providerName.isNotEmpty ? r.providerName : 'Service Provider',
          businessType: r.serviceType.isNotEmpty ? r.serviceType : 'hotel',
        );

    final svcItem = ProviderService(
      id: r.serviceId,
      providerId: r.providerId,
      name: r.serviceName.isNotEmpty ? r.serviceName : 'Reservation',
      serviceType: r.serviceType.isNotEmpty ? r.serviceType : 'room',
      price: r.totalAmount,
      capacity: r.numberOfGuests,
    );

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookingPaymentFlowPage(
          provider: prov,
          serviceItem: svcItem,
          existingReservation: r,
        ),
      ),
    );
  }

  Future<void> _openReviewDialog(Reservation r) async {
    double chosenRating = 5.0;
    final commentCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Rate ${r.providerName.isNotEmpty ? r.providerName : "Provider"}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Service: ${r.serviceName}',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                const Text('Your Rating:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final star = index + 1.0;
                    return IconButton(
                      icon: Icon(
                        star <= chosenRating ? Icons.star_rounded : Icons.star_border_rounded,
                        color: Colors.amber,
                        size: 32,
                      ),
                      onPressed: () => setDialogState(() => chosenRating = star),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: commentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Share your experience (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: submitting
                  ? null
                  : () async {
                      setDialogState(() => submitting = true);
                      try {
                        await _service.submitProviderReview(
                          reservation: r,
                          rating: chosenRating,
                          comment: commentCtrl.text,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          SnackbarHelper.show(context, 'Thank you for your review!');
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => submitting = false);
                          SnackbarHelper.show(ctx, 'Could not submit review: $e');
                        }
                      }
                    },
              child: Text(submitting ? 'Submitting...' : 'Submit Review'),
            ),
          ],
        ),
      ),
    );
    commentCtrl.dispose();
  }

  Widget _buildReservationCard(Reservation r, dynamic user) {
    final bool isReadyQr = r.isConfirmed && r.isPaid && !r.qrUsed;
    final bool isDone = r.isCompleted || r.qrUsed;

    Color statusBg;
    Color statusText;
    IconData statusIcon;
    String statusLabel;

    if (r.isAwaitingPayment) {
      statusBg = Colors.deepOrange.shade50;
      statusText = Colors.deepOrange.shade800;
      statusIcon = Icons.payments_outlined;
      statusLabel = 'AWAITING PAYMENT';
    } else if (isReadyQr) {
      statusBg = Colors.green.shade50;
      statusText = Colors.green.shade800;
      statusIcon = Icons.qr_code_rounded;
      statusLabel = 'PAID • QR READY';
    } else if (isDone) {
      statusBg = Colors.teal.shade50;
      statusText = Colors.teal.shade800;
      statusIcon = Icons.verified;
      statusLabel = 'COMPLETED • QR EXPIRED';
    } else if (r.isDeclined) {
      statusBg = Colors.red.shade50;
      statusText = Colors.red.shade800;
      statusIcon = Icons.cancel;
      statusLabel = r.isRefunded
          ? 'DECLINED • REFUNDED'
          : r.paymentStatus == 'refund_pending'
              ? 'DECLINED • REFUND PENDING'
              : 'DECLINED';
    } else if (r.isCancelled) {
      statusBg = Colors.grey.shade200;
      statusText = Colors.grey.shade700;
      statusIcon = Icons.remove_circle;
      statusLabel = r.isRefunded
          ? 'CANCELLED • REFUNDED'
          : r.paymentStatus == 'refund_pending'
              ? 'CANCELLED • REFUND PENDING'
              : 'CANCELLED';
    } else {
      statusBg = Colors.amber.shade50;
      statusText = Colors.amber.shade900;
      statusIcon = Icons.hourglass_top;
      statusLabel = 'PENDING APPROVAL';
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.serviceName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        r.providerName,
                        style: TextStyle(color: Colors.teal.shade800, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusText.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusText),
                      const SizedBox(width: 4),
                      Text(
                        statusLabel,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: statusText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              children: [
                Icon(Icons.calendar_month, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 6),
                Text('Date: ${r.formattedDates}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.people_outline, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Text('Guests: ${r.numberOfGuests}', style: const TextStyle(fontSize: 13)),
                  ],
                ),
                Text(
                  'Total: ${r.formattedTotal}',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.teal.shade900),
                ),
              ],
            ),
            if (r.specialRequests.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Note: "${r.specialRequests}"',
                style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
            if (r.isAwaitingPayment) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.deepOrange.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.deepOrange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.payments_outlined, size: 18, color: Colors.deepOrange.shade800),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Accepted by ${r.providerName}! Pay now to receive your single-use QR Entry Pass.',
                        style: TextStyle(fontSize: 12, color: Colors.deepOrange.shade900),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (r.hasReview) ...[
              const SizedBox(height: 8),
              Text(
                'Your Review: ${r.ratingGiven!.toStringAsFixed(1)} ★${(r.reviewText?.isNotEmpty ?? false) ? ' — "${r.reviewText}"' : ''}',
                style: TextStyle(fontSize: 12, color: Colors.amber.shade900, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.teal.shade800,
                    side: BorderSide(color: Colors.teal.shade300),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 16),
                  label: const Text('Message Provider', style: TextStyle(fontSize: 12)),
                  onPressed: () async {
                    if (user == null) return;
                    final nav = Navigator.of(context);
                    final conv = await _chatService.getOrCreateConversation(
                      currentUserId: user.uid,
                      currentUserName: user.displayName ?? 'Tourist',
                      currentUserRole: 'tourist',
                      otherUserId: r.providerId,
                      otherUserName: r.providerName.isNotEmpty ? r.providerName : 'Service Provider',
                      otherUserRole: 'provider',
                      channelType: 'provider_tourist',
                    );
                    if (!mounted) return;
                    nav.push(
                      MaterialPageRoute(
                        builder: (_) => ChatPage(
                          chatId: conv.id,
                          otherUserId: r.providerId,
                          otherUserName: r.providerName.isNotEmpty ? r.providerName : 'Service Provider',
                          otherUserRole: 'provider',
                          channelType: 'provider_tourist',
                        ),
                      ),
                    );
                  },
                ),
                if (r.isPending ||
                    r.isAwaitingPayment ||
                    (r.isPaid && !r.isCompleted && !r.qrUsed))
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                    label: const Text('Cancel'),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final wasPaid = r.isPaid;
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Cancel Reservation'),
                          content: Text(
                            wasPaid
                                ? 'Are you sure you want to cancel this reservation? Your payment of ${r.formattedTotal} will be refunded.'
                                : 'Are you sure you want to cancel this reservation request?',
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text('Cancel Booking'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          final refundNote = await _service.cancelReservationByTourist(
                            reservationId: r.id,
                            touristId: user.uid,
                          );
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                refundNote.isNotEmpty
                                    ? 'Reservation cancelled.$refundNote'
                                    : 'Reservation cancelled.',
                              ),
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(content: Text('Could not cancel: $e')),
                          );
                        }
                      }
                    },
                  ),
                if (r.isAwaitingPayment)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    icon: const Icon(Icons.payment_rounded, size: 16),
                    label: Text('Pay Now (${r.formattedTotal})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    onPressed: () => _openPayNow(r),
                  ),
                if ((r.isConfirmed && r.isPaid) || isDone)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDone ? Colors.grey.shade600 : Colors.teal.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    ),
                    icon: const Icon(Icons.qr_code_rounded, size: 16),
                    label: Text(isDone ? 'Pass Used / Expired' : 'View QR Pass', style: const TextStyle(fontSize: 12)),
                    onPressed: () {
                      QrTicketModal.show(
                        context: context,
                        ticketId: r.effectiveQrToken,
                        title: r.serviceName,
                        providerName: r.providerName,
                        touristName: r.touristName,
                        dateLabel: r.formattedDates,
                        guestsLabel: '${r.numberOfGuests} People',
                        isUsed: isDone,
                        headerLabel: 'RESERVATION ENTRY PASS',
                        providerLabel: 'Provider',
                        amountLabel: r.formattedTotal,
                      );
                    },
                  ),
                if (isDone && !r.hasReview)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.amber.shade900,
                      side: BorderSide(color: Colors.amber.shade600),
                    ),
                    icon: const Icon(Icons.star_outline_rounded, size: 16),
                    label: const Text('Rate & Review', style: TextStyle(fontSize: 12)),
                    onPressed: () => _openReviewDialog(r),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
