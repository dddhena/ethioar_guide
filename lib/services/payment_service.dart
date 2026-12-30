import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/api_config.dart';
import '../models/payment.dart';
import '../services/chapa_service.dart';
import '../services/notification_service.dart';
import '../services/trip_service.dart';

class PaymentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final ChapaService _chapa = ChapaService();

  static String generateTransactionReference(String paymentMethod) {
    final randomDigits = Random().nextInt(900000) + 100000;
    switch (paymentMethod.toLowerCase()) {
      case 'chapa':
        return 'CHAPA-ET-$randomDigits';
      case 'cbe_birr':
      case 'cbebirr':
        return 'CBE-ET-$randomDigits';
      case 'card':
        return 'CARD-ET-$randomDigits';
      default:
        return 'TX-ET-$randomDigits';
    }
  }

  /// Initializes a Chapa hosted-checkout transaction.
  Future<ChapaInitResult> initiateChapaPayment({
    required double amount,
    required String email,
    required String firstName,
    String? lastName,
    String? phone,
    required String txRef,
    String title = 'EthioAR Guide Payment',
    String? description,
    String? callbackUrl,
    String? returnUrl,
  }) async {
    return await _chapa.initializeTransaction(
      amount: amount,
      email: email,
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      txRef: txRef,
      title: title,
      description: description,
      callbackUrl: callbackUrl,
      returnUrl: returnUrl,
    );
  }

  /// Verifies a Chapa transaction by tx_ref after checkout.
  Future<ChapaVerifyResult> verifyChapaTransaction(String txRef) async {
    return await _chapa.verifyTransaction(txRef);
  }

  /// Refunds a single payment document.
  ///
  /// Chapa payments go through the Chapa v2 refunds API (full refund).
  /// Non-Chapa payments (CBE Birr, card, legacy records) are flagged
  /// `refund_pending` for manual/admin processing.
  ///
  /// Returns 'refunded', 'refund_pending', or 'skipped' (already refunded /
  /// not found / not yet paid).
  Future<String> refundPaymentDoc(String paymentId, {String reason = ''}) async {
    if (paymentId.isEmpty) return 'skipped';
    try {
      final ref = _db.collection('payments').doc(paymentId);
      final snap = await ref.get();
      if (!snap.exists || snap.data() == null) return 'skipped';

      final data = snap.data()!;
      final status = data['status'] as String? ?? '';
      if (status == 'refunded' || status == 'refund_pending') return 'skipped';
      if (status == 'pending' || status == 'rejected' || status == 'failed') {
        return 'skipped'; // nothing was actually collected
      }

      final method = (data['paymentMethod'] as String? ?? '').toLowerCase();
      final txId = (data['transactionId'] as String? ?? '').trim();
      final amount = ((data['amount'] ?? 0) as num).toDouble();
      final cleanReason = reason.trim().isNotEmpty
          ? reason.trim()
          : 'Booking cancelled after payment';

      String newStatus = 'refund_pending';
      final updates = <String, dynamic>{
        'refundReason': cleanReason,
        'refundRequestedAt': FieldValue.serverTimestamp(),
      };

      if (method == 'chapa' && ApiConfig.hasChapaKeys && txId.isNotEmpty) {
        // Resolve Chapa's own reference — verify accepts our merchant
        // reference (transactionId) and returns chapa_reference.
        var paymentRef = (data['chapaReference'] as String? ?? '').trim();
        if (paymentRef.isEmpty) {
          final verify = await _chapa.verifyTransaction(txId);
          paymentRef = verify.chapaReference?.trim() ?? '';
        }
        if (paymentRef.isEmpty) paymentRef = txId;

        // Deterministic idempotency key per payment doc (max 20 chars).
        final suffix = paymentId.length > 15
            ? paymentId.substring(0, 15)
            : paymentId;
        final merchantRef = 'RFND-$suffix';

        final refund = await _chapa.refundPayment(
          paymentReference: paymentRef,
          amount: amount > 0 ? amount : null,
          reason: cleanReason,
          merchantReference: merchantRef,
        );

        updates['refundReference'] = refund.refundReference ?? merchantRef;
        updates['refundGatewayStatus'] = refund.status;
        if (refund.success) {
          newStatus = 'refunded';
          updates['refundedAt'] = FieldValue.serverTimestamp();
        } else {
          updates['adminNotes'] =
              'Auto-refund failed: ${refund.message}';
        }
      } else {
        updates['adminNotes'] =
            'Manual refund required (${method.isEmpty ? 'unknown method' : method}). $cleanReason';
      }

      updates['status'] = newStatus;
      await ref.update(updates);
      return newStatus;
    } catch (_) {
      return 'refund_pending';
    }
  }

  /// Refunds every payment linked to a booking/reservation id.
  /// Returns the worst-case outcome: 'refunded' only if all succeeded.
  Future<String> refundPaymentsForBooking(
    String bookingId, {
    String reason = '',
  }) async {
    if (bookingId.isEmpty) return 'skipped';
    try {
      final snap = await _db
          .collection('payments')
          .where('bookingId', isEqualTo: bookingId)
          .get();
      var anyPending = false;
      var anyRefunded = false;
      for (final doc in snap.docs) {
        final outcome = await refundPaymentDoc(doc.id, reason: reason);
        if (outcome == 'refund_pending') anyPending = true;
        if (outcome == 'refunded') anyRefunded = true;
      }
      if (anyPending) return 'refund_pending';
      if (anyRefunded) return 'refunded';
      return 'skipped';
    } catch (_) {
      return 'refund_pending';
    }
  }

  /// Creates a payment for tourism place entrance fees submitted by a tourist.
  /// Sets status to 'pending' for admin verification.
  Future<String> createEntrancePayment({
    required String userId,
    required double amount,
    required String paymentMethod,
    required String tripId,
    String landmarkId = '',
    required String title,
    String payerName = '',
    String payerPhone = '',
    String transactionId = '',
    String receiptUrl = '',
  }) async {
    final txId = transactionId.trim().isNotEmpty
        ? transactionId.trim()
        : generateTransactionReference(paymentMethod);

    final isSandbox = (paymentMethod == 'chapa' && ApiConfig.isChapaSandbox);

    final paymentDoc = await _db.collection('payments').add({
      'userId': userId,
      'bookingId': tripId,
      'tripId': tripId,
      'landmarkId': landmarkId,
      'title': title,
      'payerName': payerName,
      'payerPhone': payerPhone,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'transactionId': txId,
      'status': 'pending', // Starts pending for Admin verification
      'paymentType': 'entrance_fee',
      'isSandbox': isSandbox,
      'receiptUrl': receiptUrl.isNotEmpty ? receiptUrl : 'https://receipts.ethioar.guide/tx/$txId',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Also update the trip entrance payment status to pending and link paymentId
    if (tripId.isNotEmpty && userId.isNotEmpty) {
      await TripService().updateTripEntrancePayment(
        touristId: userId,
        tripId: tripId,
        status: 'pending',
        paymentId: paymentDoc.id,
      );
    }

    return paymentDoc.id;
  }

  /// Admin verifies or rejects an entrance fee payment.
  Future<void> verifyPayment({
    required String paymentId,
    required String adminUid,
    required bool approved,
    String? adminName,
    String? adminNotes,
    String? tripId,
    String? touristId,
    String? title,
  }) async {
    final status = approved ? 'verified' : 'rejected';
    final now = DateTime.now();
    final permitNumber = approved
        ? Payment.buildPermitNumber(paymentId: paymentId, issuedAt: now)
        : null;

    await _db.collection('payments').doc(paymentId).update({
      'status': status,
      'verifiedBy': adminUid,
      if (adminName != null && adminName.trim().isNotEmpty)
        'verifiedByName': adminName.trim(),
      'verifiedAt': Timestamp.fromDate(now),
      'permitNumber': ?permitNumber,
      if (adminNotes != null) 'adminNotes': adminNotes.trim(),
    });

    // Update associated trip if applicable
    if (touristId != null && touristId.isNotEmpty && tripId != null && tripId.isNotEmpty) {
      await TripService().updateTripEntrancePayment(
        touristId: touristId,
        tripId: tripId,
        status: status,
        paymentId: paymentId,
      );
    }

    // Send notification to tourist
    if (touristId != null && touristId.isNotEmpty) {
      final tripName = (title != null && title.isNotEmpty) ? title : 'your trip entrance fee';
      if (approved) {
        await NotificationService().sendNotification(
          userId: touristId,
          title: 'Entrance Payment Verified — Official Entry Letter Ready',
          message:
              'Your entrance fee payment for $tripName has been verified ($permitNumber). Open My Payments or your Trip page to present your official Entry Verification Letter at the gate.',
          type: 'payment_success',
          relatedId: paymentId,
        );
      } else {
        await NotificationService().sendNotification(
          userId: touristId,
          title: 'Entrance Payment Not Verified',
          message: 'Your entrance payment for $tripName was not verified.${adminNotes != null && adminNotes.isNotEmpty ? " Reason: $adminNotes" : " Please check your transaction details and resubmit."}',
          type: 'payment_declined',
          relatedId: paymentId,
        );
      }
    }
  }

  /// Initiates a payment for provider services (hotel, dining, tour).
  /// Returns the payment document ID.
  Future<String> initiatePayment({
    required String reservationId,
    required double amount,
    required String userId,
    String paymentMethod = 'chapa',
    String phone = '',
    String transactionId = '',
    String providerId = '',
  }) async {
    final txId = transactionId.isNotEmpty ? transactionId : generateTransactionReference(paymentMethod);
    final isSandbox = (paymentMethod == 'chapa' && ApiConfig.isChapaSandbox);

    final paymentDoc = await _db.collection('payments').add({
      'userId': userId,
      'bookingId': reservationId,
      'reservationId': reservationId,
      'providerId': providerId,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'transactionId': txId,
      'status': 'completed',
      'isSandbox': isSandbox,
      'paymentType': 'provider_service',
      'receiptUrl': 'https://receipts.ethioar.guide/tx/$txId',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return paymentDoc.id;
  }

  /// Stream of entrance fee payments for admin verification.
  Stream<List<Payment>> getEntrancePaymentsStream({String? statusFilter}) {
    Query<Map<String, dynamic>> query = _db.collection('payments');
    if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'all') {
      query = query.where('status', isEqualTo: statusFilter);
    }

    return query.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((d) => Payment.fromMap(d.id, d.data()))
          .where((p) => p.paymentType == 'entrance_fee' || p.tripId.isNotEmpty)
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  /// Stream of all payments (for admin overview).
  Stream<List<Payment>> getAllPaymentsStream({String? statusFilter}) {
    Query<Map<String, dynamic>> query = _db.collection('payments');
    if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'all') {
      query = query.where('status', isEqualTo: statusFilter);
    }

    return query.snapshots().map((snapshot) {
      final list = snapshot.docs.map((d) => Payment.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  /// Stream of payment updates for a given reservation or trip.
  Stream<Payment?> paymentUpdates(String reservationId) {
    return _db
        .collection('payments')
        .where('bookingId', isEqualTo: reservationId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return Payment.fromMap(snapshot.docs.first.id, snapshot.docs.first.data());
    });
  }
}
