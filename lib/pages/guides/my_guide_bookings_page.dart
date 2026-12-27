import 'package:flutter/material.dart';
import '../../models/booking.dart';
import '../../models/review.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/guide_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/guides/tour_booking_payment_dialog.dart';
import '../../widgets/rating_review_section.dart';
import '../chat/chat_page.dart';

class MyGuideBookingsPage extends StatefulWidget {
  const MyGuideBookingsPage({super.key});

  @override
  State<MyGuideBookingsPage> createState() => _MyGuideBookingsPageState();
}

class _MyGuideBookingsPageState extends State<MyGuideBookingsPage> {
  final GuideService _guideService = GuideService();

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
    if (b.isAwaitingPayment) return 'PAYMENT REQUESTED';
    if (b.isConfirmed && b.isPaid && !b.qrUsed) return 'PAID • QR READY';
    if (b.isCompleted || b.qrUsed) return 'COMPLETED • QR EXPIRED';
    return b.status.toUpperCase();
  }

  Future<void> _messageGuide(Booking b, String touristUid, String touristName) async {
    if (b.guideId.isEmpty) return;
    final guide = await _guideService.getGuideById(b.guideId);
    final otherId = guide?.userId.isNotEmpty == true ? guide!.userId : b.guideId;
    final conv = await ChatService().getOrCreateConversation(
      currentUserId: touristUid,
      currentUserName: touristName,
      currentUserRole: 'tourist',
      otherUserId: otherId,
      otherUserName: b.guideName.isEmpty ? 'Guide' : b.guideName,
      otherUserRole: 'tour_guide',
      channelType: 'guide_tourist',
    );
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatPage(
          chatId: conv.id,
          otherUserId: otherId,
          otherUserName: b.guideName.isEmpty ? 'Guide' : b.guideName,
          otherUserRole: 'tour_guide',
          channelType: 'guide_tourist',
        ),
      ),
    );
  }

  Future<void> _cancelBooking(Booking b, String touristUid) async {
    final wasPaid = b.isPaid;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Tour Booking'),
        content: Text(
          wasPaid
              ? 'Are you sure you want to cancel this tour booking? Your payment of ${b.formattedTotal} will be refunded.'
              : 'Are you sure you want to cancel this tour booking request?',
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
    if (confirm != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final refundNote = await _guideService.cancelBookingByTourist(
        bookingId: b.id,
        touristId: touristUid,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            refundNote.isNotEmpty
                ? 'Booking cancelled.$refundNote'
                : 'Booking cancelled.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not cancel: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) {
      return const AppScaffold(
        title: 'My Guide Bookings',
        body: Center(child: Text('Please sign in to view your bookings.')),
      );
    }

    return AppScaffold(
      title: 'My Guide Bookings',
      body: StreamBuilder<List<Booking>>(
        stream: _guideService.getTouristBookingsStream(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snapshot.data ?? [];
          if (list.isEmpty) {
            return const Center(child: Text('You have not booked a tour guide yet.'));
          }
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, i) {
              final b = list[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              b.tourName.isEmpty ? 'Guide booking' : b.tourName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _statusBg(b),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _statusLabel(b),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: _statusColor(b),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Guide: ${b.guideName} • ${b.formattedTourDate}'),
                      Text(
                        '${b.numberOfParticipants} participants • ${b.formattedTotal}',
                        style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                      ),
                      if (b.isAwaitingPayment) ...[
                        const SizedBox(height: 8),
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
                                  'Guide accepted your request and asked for payment. Pay to generate your QR Pass.',
                                  style: TextStyle(fontSize: 12, color: Colors.deepOrange.shade900),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(Icons.chat_bubble_outline, size: 16),
                            label: const Text('Message Guide'),
                            onPressed: () => _messageGuide(
                              b,
                              user.uid,
                              user.displayName ?? 'Tourist',
                            ),
                          ),
                          if (!b.isCompleted && !b.qrUsed && !b.isCancelled)
                            TextButton.icon(
                              style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                              icon: const Icon(Icons.cancel_outlined, size: 16),
                              label: const Text('Cancel'),
                              onPressed: () => _cancelBooking(b, user.uid),
                            ),
                          if (b.isAwaitingPayment)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepOrange.shade700,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.payment_rounded, size: 18),
                              label: Text('Pay Now (${b.formattedTotal})'),
                              onPressed: () => TourBookingPaymentDialog.payAndShowQr(context, b),
                            ),
                          if (b.isPaid && (b.isConfirmed || b.isCompleted || b.qrUsed))
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: b.qrUsed || b.isCompleted
                                    ? Colors.grey.shade600
                                    : EthioColors.forest,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.qr_code_rounded, size: 18),
                              label: Text(
                                b.qrUsed || b.isCompleted ? 'Pass Used / Expired' : 'View QR Pass',
                              ),
                              onPressed: () => TourBookingPaymentDialog.showQrTicket(context, b),
                            ),
                          if (b.isCompleted || b.qrUsed)
                            OutlinedButton.icon(
                              icon: Icon(
                                b.hasReview ? Icons.star : Icons.star_rate_rounded,
                                size: 18,
                                color: Colors.amber.shade800,
                              ),
                              label: Text(
                                b.hasReview
                                    ? 'Rated ${b.ratingGiven!.toStringAsFixed(1)} ★'
                                    : 'Rate Guide',
                              ),
                              onPressed: () => RatingReviewSection.showRateDialog(
                                context,
                                targetType: ReviewTargetType.guide,
                                targetId: b.guideId,
                                targetName: b.guideName.isNotEmpty ? b.guideName : b.tourName,
                                verifiedBookingId: b.id,
                                isVerifiedVisit: true,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
