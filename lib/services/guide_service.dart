import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/api_config.dart';
import '../models/guide.dart';
import '../models/guide_profile.dart';
import '../models/tour_package.dart';
import '../models/booking.dart';
import '../models/user_profile.dart';
import 'notification_service.dart';
import 'chat_service.dart';
import 'payment_service.dart';

class GuideService {
  static final GuideService _instance = GuideService._internal();
  factory GuideService() => _instance;
  GuideService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ==========================================
  // GUIDES
  // ==========================================

  Guide convertProfileToGuide(GuideProfile profile) {
    final days = (profile.availability['days'] as List<dynamic>? ?? [])
        .map((d) => d.toString())
        .toList();
    return Guide(
      id: profile.userId,
      userId: profile.userId,
      name: profile.displayName.isNotEmpty ? profile.displayName : profile.fullName,
      email: profile.email,
      phone: profile.phoneNumber ?? '',
      profileImageUrl: profile.profileImageUrl ?? '',
      bio: profile.bio,
      languages: profile.languages.isNotEmpty ? profile.languages : const ['English'],
      qualifications: profile.specialties,
      experienceYears: profile.yearsOfExperience,
      price: (profile.pricing['amount'] as num?)?.toDouble() ?? 0.0,
      rating: 5.0,
      reviewCount: 0,
      availability: {
        for (final day in Guide.weekdays)
          day: days.contains(day),
      },
      status: 'active',
      createdAt: profile.createdAt,
    );
  }

  Future<Guide?> getGuideByUserId(String uid) async {
    if (uid.isEmpty) return null;
    try {
      final snapshot = await _db
          .collection('guides')
          .where('userId', isEqualTo: uid)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        return Guide.fromMap(doc.id, doc.data());
      }

      final directDoc = await _db.collection('guides').doc(uid).get();
      if (directDoc.exists && directDoc.data() != null) {
        return Guide.fromMap(directDoc.id, directDoc.data()!);
      }

      final profile = await getGuideProfile(uid);
      if (profile != null) {
        final syncedGuide = convertProfileToGuide(profile);
        await _db.collection('guides').doc(uid).set(syncedGuide.toMap(), SetOptions(merge: true));
        return syncedGuide;
      }
    } catch (_) {}
    return null;
  }

  Future<Guide?> getGuideById(String id) async {
    try {
      final doc = await _db.collection('guides').doc(id).get();
      if (doc.exists && doc.data() != null) {
        return Guide.fromMap(doc.id, doc.data()!);
      }
    } catch (_) {}
    try {
      return _demoGuides.firstWhere((g) => g.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<String> createGuideProfile(Guide guide) async {
    final docRef = await _db.collection('guides').add(guide.toMap());
    if (guide.userId.isNotEmpty) {
      await _db.collection('users').doc(guide.userId).set({
        'role': 'tour_guide',
        'guideId': docRef.id,
      }, SetOptions(merge: true));
    }
    return docRef.id;
  }

  Future<void> updateGuideProfile(Guide guide) async {
    await _db.collection('guides').doc(guide.id).update(guide.toMap());
  }

  Future<void> updateAvailability(String guideId, Map<String, bool> availability) async {
    await _db.collection('guides').doc(guideId).update({'availability': availability});
  }

  Future<List<Guide>> fetchActiveGuides() async {
    try {
      final snapshot = await _db.collection('guides').get();
      final list = snapshot.docs
          .map((d) => Guide.fromMap(d.id, d.data()))
          .where((g) => g.isActive)
          .toList();
      if (list.isNotEmpty) return list;
    } catch (_) {}
    return _demoGuides;
  }

  Stream<List<Guide>> getActiveGuidesStream() {
    return _db.collection('guides').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((d) => Guide.fromMap(d.id, d.data()))
          .where((g) => g.isActive)
          .toList();
      if (list.isEmpty) return _demoGuides;
      return list;
    }).handleError((_) => _demoGuides);
  }

  // ==========================================
  // TOUR PACKAGES
  // ==========================================

  Stream<List<TourPackage>> getToursStream(String guideId) {
    if (guideId.isEmpty) return Stream.value([]);
    return _db
        .collection('tour_packages')
        .where('guideId', isEqualTo: guideId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((d) => TourPackage.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => a.name.compareTo(b.name));
      if (list.isEmpty) {
        return _demoTours.where((t) => t.guideId == guideId).toList();
      }
      return list;
    }).handleError((_) => _demoTours.where((t) => t.guideId == guideId).toList());
  }

  Future<List<TourPackage>> fetchToursForGuide(String guideId) async {
    try {
      final snapshot = await _db
          .collection('tour_packages')
          .where('guideId', isEqualTo: guideId)
          .get();
      final list = snapshot.docs
          .map((d) => TourPackage.fromMap(d.id, d.data()))
          .toList();
      if (list.isNotEmpty) return list;
    } catch (_) {}
    return _demoTours.where((t) => t.guideId == guideId).toList();
  }

  Future<void> addTour(TourPackage tour) async {
    await _db.collection('tour_packages').add(tour.toMap());
  }

  Future<void> updateTour(TourPackage tour) async {
    await _db.collection('tour_packages').doc(tour.id).update(tour.toMap());
  }

  /// Delete a tour package.
  /// Cascades to bookings made against it and their payment records.
  Future<void> deleteTour(String tourId) async {
    // 1. Find bookings referencing this tour package
    final bookingsSnap = await _db
        .collection('bookings')
        .where('tourId', isEqualTo: tourId)
        .get();
    final bookingIds = bookingsSnap.docs.map((d) => d.id).toList();

    // 2. Delete payment records linked to those bookings
    for (var i = 0; i < bookingIds.length; i += 30) {
      final end = i + 30 > bookingIds.length ? bookingIds.length : i + 30;
      final pays = await _db
          .collection('payments')
          .where('bookingId', whereIn: bookingIds.sublist(i, end))
          .get();
      final batch = _db.batch();
      for (final p in pays.docs) {
        batch.delete(p.reference);
      }
      if (pays.docs.isNotEmpty) await batch.commit();
    }

    // 3. Delete the bookings themselves
    for (final d in bookingsSnap.docs) {
      await d.reference.delete();
    }

    // 4. Delete the tour package
    await _db.collection('tour_packages').doc(tourId).delete();
  }

  // ==========================================
  // BOOKINGS
  // ==========================================

  Future<String> createBooking(Booking booking) async {
    final docRef = _db.collection('bookings').doc();
    await docRef.set(booking.toMap());

    final guide = await getGuideById(booking.guideId);
    final recipientUid = (guide != null && guide.userId.isNotEmpty)
        ? guide.userId
        : booking.guideId;
    if (recipientUid.isNotEmpty) {
      await NotificationService().sendNotification(
        userId: recipientUid,
        title: 'New booking request',
        message:
            '${booking.touristName} requested ${booking.tourName} on ${booking.formattedTourDate} (${booking.numberOfParticipants} participants, ${booking.formattedTotal}).',
        type: 'booking_created',
        relatedId: docRef.id,
      );
    }
    return docRef.id;
  }

  Future<void> updateBookingStatus(Booking booking, String status) async {
    await _db.collection('bookings').doc(booking.id).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Cancellation of a paid booking triggers a real refund (Chapa API
    // for Chapa payments, manual-refund flag for other methods).
    if (status == 'cancelled' && booking.isPaid) {
      try {
        await PaymentService().refundPaymentsForBooking(
          booking.id,
          reason: 'Tour booking cancelled: ${booking.tourName}',
        );
      } catch (_) {}
    }

    if (booking.touristId.isEmpty) return;

    final title = status == 'confirmed'
        ? 'Booking confirmed'
        : status == 'cancelled'
            ? 'Booking declined'
            : status == 'completed'
                ? 'Tour marked completed'
                : 'Booking updated';
    final message = status == 'confirmed'
        ? '${booking.guideName} accepted your request for ${booking.tourName} on ${booking.formattedTourDate}.'
        : status == 'cancelled'
            ? '${booking.guideName} declined your request for ${booking.tourName} on ${booking.formattedTourDate}.'
            : status == 'completed'
                ? 'Your tour "${booking.tourName}" was marked completed. Thank you for traveling with EthioAR Guide.'
                : 'Your booking for ${booking.tourName} is now $status.';

    await NotificationService().sendNotification(
      userId: booking.touristId,
      title: title,
      message: message,
      type: 'booking_$status',
      relatedId: booking.id,
    );
  }

  /// Step 2 of workflow: Guide accepts the tour request and requests payment from tourist.
  Future<void> acceptAndRequestPayment(
    Booking booking, {
    double? agreedAmount,
  }) async {
    final finalAmount = agreedAmount ?? booking.totalAmount;
    await _db.collection('bookings').doc(booking.id).update({
      'status': 'awaiting_payment',
      'paymentStatus': 'awaiting_payment',
      'totalAmount': finalAmount,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (booking.touristId.isNotEmpty) {
      await NotificationService().sendNotification(
        userId: booking.touristId,
        title: 'Tour Accepted — Payment Requested',
        message:
            '${booking.guideName} accepted "${booking.tourName}" on ${booking.formattedTourDate}. Please pay ${finalAmount.toStringAsFixed(0)} ETB in My Guide Bookings to receive your QR Tour Pass.',
        type: 'booking_payment_requested',
        relatedId: booking.id,
      );
    }
  }

  /// Tourist cancels their own tour booking — allowed any time before the
  /// tour is completed/checked in. Paid bookings are refunded via
  /// [PaymentService.refundPaymentsForBooking].
  /// Returns a human-readable refund note for the UI.
  Future<String> cancelBookingByTourist({
    required String bookingId,
    required String touristId,
  }) async {
    final ref = _db.collection('bookings').doc(bookingId);
    final snap = await ref.get();
    if (!snap.exists || snap.data() == null) {
      throw Exception('Booking not found.');
    }
    final b = Booking.fromMap(snap.id, snap.data()!);
    if (b.touristId != touristId) {
      throw Exception('This booking does not belong to you.');
    }
    if (b.isCompleted || b.qrUsed) {
      throw Exception('This tour was already completed and cannot be cancelled.');
    }
    if (b.isCancelled) {
      throw Exception('This booking is already cancelled.');
    }

    await ref.update({
      'status': 'cancelled',
      'cancelledBy': 'tourist',
      'cancelledAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    String refundNote = '';
    String refundOutcome = '';
    if (b.isPaid) {
      final outcome = await PaymentService().refundPaymentsForBooking(
        bookingId,
        reason: 'Tourist cancelled tour booking: ${b.tourName}',
      );
      refundOutcome = outcome == 'refunded' ? 'refunded' : 'refund_pending';
      refundNote = refundOutcome == 'refunded'
          ? ' Your payment of ${b.formattedTotal} was refunded.'
          : ' Your refund of ${b.formattedTotal} is being processed.';
    }

    // Notify the guide
    try {
      final guide = await getGuideById(b.guideId);
      final recipientUid = (guide != null && guide.userId.isNotEmpty)
          ? guide.userId
          : b.guideId;
      if (recipientUid.isNotEmpty) {
        await NotificationService().sendNotification(
          userId: recipientUid,
          title: 'Tour Booking Cancelled by Tourist',
          message:
              '${b.touristName.isNotEmpty ? b.touristName : 'A tourist'} cancelled their booking for ${b.tourName} on ${b.formattedTourDate}.$refundNote',
          type: 'booking_cancelled',
          relatedId: bookingId,
        );
      }
    } catch (_) {}

    return refundOutcome;
  }

  /// Step 3 of workflow: Tourist pays for the accepted tour and receives a single-use QR Pass.
  Future<String> completeBookingPayment({
    required Booking booking,
    required String paymentMethod,
    required String transactionId,
  }) async {
    final qrToken = 'ETHIOAR-TOUR-${booking.id}';

    await _db.collection('bookings').doc(booking.id).update({
      'status': 'confirmed',
      'paymentStatus': 'paid',
      'paymentMethod': paymentMethod,
      'paymentTransactionId': transactionId,
      'qrCodeToken': qrToken,
      'qrUsed': false,
      'paidAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Record payment document for audit & receipts
    final isSandbox = (paymentMethod == 'chapa' && ApiConfig.isChapaSandbox);
    try {
      await _db.collection('payments').add({
        'userId': booking.touristId,
        'bookingId': booking.id,
        'guideId': booking.guideId,
        'title': 'Tour Guide: ${booking.tourName} (${booking.guideName})',
        'payerName': booking.touristName,
        'payerPhone': booking.touristPhone,
        'amount': booking.totalAmount,
        'paymentMethod': paymentMethod,
        'transactionId': transactionId,
        'status': 'completed',
        'paymentType': 'tour_guide_booking',
        'isSandbox': isSandbox,
        'qrCodeToken': qrToken,
        'receiptUrl': 'https://receipts.ethioar.guide/tx/$transactionId',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    // Notify guide that payment is completed and QR Pass is active
    final guide = await getGuideById(booking.guideId);
    final recipientUid = (guide != null && guide.userId.isNotEmpty)
        ? guide.userId
        : booking.guideId;
    if (recipientUid.isNotEmpty) {
      await NotificationService().sendNotification(
        userId: recipientUid,
        title: 'Tour Payment Received — QR Pass Active',
        message:
            '${booking.touristName} paid ${booking.formattedTotal} for "${booking.tourName}" on ${booking.formattedTourDate}. Scan their QR Tour Pass when delivering the tour.',
        type: 'booking_paid',
        relatedId: booking.id,
      );
    }

    return qrToken;
  }

  /// Step 4 of workflow: Guide scans the tourist's QR pass, validates single-use,
  /// marks the tour completed/service delivered, and permanently expires the QR code.
  /// Returns a map: {'status': 'success'|'expired'|'invalid', 'booking': Booking?, 'message': String}
  Future<Map<String, dynamic>> verifyAndExpireTourQr({
    required String scannedCode,
    required String guideId,
    String guideUserId = '',
  }) async {
    final trimmed = scannedCode.trim();
    if (trimmed.isEmpty) {
      return {
        'status': 'invalid',
        'booking': null,
        'message': 'Please enter or scan a valid QR Tour Pass code.',
      };
    }

    // Resolve booking doc ID from either raw booking.id or "ETHIOAR-TOUR-<bookingId>"
    String bookingDocId = trimmed.startsWith('ETHIOAR-TOUR-')
        ? trimmed.substring('ETHIOAR-TOUR-'.length)
        : trimmed;

    var docRef = _db.collection('bookings').doc(bookingDocId);
    var directSnap = await docRef.get();

    if (!directSnap.exists) {
      // Fallback: look up by qrCodeToken field
      final byToken = await _db
          .collection('bookings')
          .where('qrCodeToken', isEqualTo: trimmed)
          .limit(1)
          .get();
      if (byToken.docs.isEmpty) {
        return {
          'status': 'invalid',
          'booking': null,
          'message': 'QR Pass "$trimmed" was not found in tour bookings.',
        };
      }
      bookingDocId = byToken.docs.first.id;
      docRef = _db.collection('bookings').doc(bookingDocId);
    }

    final result = await _db.runTransaction<Map<String, dynamic>>((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists || snap.data() == null) {
        return {
          'status': 'invalid',
          'booking': null,
          'message': 'Tour booking record no longer exists.',
        };
      }

      final booking = Booking.fromMap(snap.id, snap.data()!);

      // Ensure QR pass belongs to this guide
      final belongsToGuide = booking.guideId == guideId ||
          (guideUserId.isNotEmpty && booking.guideId == guideUserId);
      if (!belongsToGuide) {
        return {
          'status': 'invalid',
          'booking': booking,
          'message': 'This QR Pass belongs to another guide (${booking.guideName}).',
        };
      }

      // Enforce single-use expiration
      if (booking.qrUsed || booking.isCompleted) {
        return {
          'status': 'expired',
          'booking': booking,
          'message': 'This QR Tour Pass has already been scanned and is permanently expired.',
        };
      }

      if (booking.isCancelled) {
        return {
          'status': 'invalid',
          'booking': booking,
          'message': 'This booking was cancelled and cannot be redeemed.',
        };
      }

      if (!booking.isPaid || !booking.isConfirmed) {
        return {
          'status': 'invalid',
          'booking': booking,
          'message': 'Payment has not been completed yet (Status: ${booking.status.toUpperCase()}).',
        };
      }

      // Atomically mark tour completed & expire QR code
      tx.update(docRef, {
        'status': 'completed',
        'qrUsed': true,
        'qrScannedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final updatedBooking = booking.copyWith(
        status: 'completed',
        qrUsed: true,
        qrScannedAt: DateTime.now(),
      );

      return {
        'status': 'success',
        'booking': updatedBooking,
        'message': 'QR Pass verified! Service started/completed for ${booking.touristName}. This QR Pass is now expired.',
      };
    });

    if (result['status'] == 'success' && result['booking'] is Booking) {
      final b = result['booking'] as Booking;
      if (b.touristId.isNotEmpty) {
        try {
          await NotificationService().sendNotification(
            userId: b.touristId,
            title: 'QR Tour Pass Verified & Expired',
            message:
                '${b.guideName} scanned your QR Pass for "${b.tourName}". Your tour service is verified and the QR Pass is now expired.',
            type: 'booking_qr_verified',
            relatedId: b.id,
          );
        } catch (_) {}
      }
    }

    return result;
  }

  Stream<List<Booking>> getGuideBookingsStream(String guideId, {String? guideUserId}) {
    final ids = <String>{};
    if (guideId.isNotEmpty) ids.add(guideId);
    if (guideUserId != null && guideUserId.isNotEmpty) ids.add(guideUserId);
    if (ids.isEmpty) return Stream.value([]);

    final query = ids.length == 1
        ? _db.collection('bookings').where('guideId', isEqualTo: ids.first)
        : _db.collection('bookings').where('guideId', whereIn: ids.toList());

    return query.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((d) => Booking.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => b.tourDate.compareTo(a.tourDate));
      return list;
    });
  }

  Stream<List<Booking>> getTouristBookingsStream(String touristId) {
    if (touristId.isEmpty) return Stream.value([]);
    return _db
        .collection('bookings')
        .where('touristId', isEqualTo: touristId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((d) => Booking.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => b.tourDate.compareTo(a.tourDate));
      return list;
    });
  }

  Stream<int> getPendingBookingCountStream(String guideId, {String? guideUserId}) {
    return getGuideBookingsStream(guideId, guideUserId: guideUserId).map(
      (list) => list.where((b) => b.isPending).length,
    );
  }

  // ==========================================
  // DASHBOARD STATISTICS
  // ==========================================

  /// Get dashboard statistics for a tour guide
  Stream<Map<String, dynamic>> getGuideDashboardStatsStream(String guideId, {String? guideUserId}) {
    if (guideId.isEmpty && (guideUserId == null || guideUserId.isEmpty)) return Stream.value({});
    final matchingIds = <String>{
      if (guideId.isNotEmpty) guideId,
      if (guideUserId != null && guideUserId.isNotEmpty) guideUserId,
    };

    return _db.collection('bookings').snapshots().asyncMap((snapshot) async {
      // Get today's date
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // Get guide profile for rating
      double rating = 0.0;
      int reviewCount = 0;
      try {
        final guideDoc = await _db.collection('guides').doc(guideId).get();
        if (guideDoc.exists && guideDoc.data() != null) {
          final guide = Guide.fromMap(guideDoc.id, guideDoc.data()!);
          rating = guide.rating;
          reviewCount = guide.reviewCount;
        }
      } catch (_) {}

      // Get all bookings for this guide
      final bookings = snapshot.docs
          .map((d) => Booking.fromMap(d.id, d.data()))
          .where((b) => matchingIds.contains(b.guideId))
          .toList();

      final pendingCount = bookings.where((b) => b.isPending).length;
      final awaitingPaymentCount = bookings.where((b) => b.isAwaitingPayment).length;
      final readyQrCount = bookings.where((b) => b.isConfirmed && b.isPaid && !b.qrUsed).length;

      // Get tour packages first so duration lookup works for packaged tours
      final tourPackages = await fetchToursForGuide(guideId);
      final tourMap = {for (var t in tourPackages) t.id: t};

      bool isSameDay(DateTime? d) =>
          d != null && d.year == today.year && d.month == today.month && d.day == today.day;

      // Today's statistics: include tours scheduled today, booked today, or QR-completed today
      final todayBookings = bookings.where((b) {
        if (b.isCancelled) return false;
        return isSameDay(b.tourDate) || isSameDay(b.qrScannedAt) || isSameDay(b.bookingDate);
      }).toList();

      final todayTours = todayBookings.length;
      final todayTourists = todayBookings.fold<int>(0, (acc, b) => acc + b.numberOfParticipants);
      final todayDuration = todayBookings.fold<double>(
        0.0,
        (acc, b) => acc + (b.tourDurationHours ?? tourMap[b.tourId]?.durationHours ?? 4.0),
      );
      final todayEarnings = todayBookings
          .where((b) => b.isPaid || b.isConfirmed || b.isCompleted)
          .fold<double>(0.0, (acc, b) => acc + b.totalAmount);

      // Calculate total duration in hours and minutes
      final totalHours = todayDuration.floor();
      final totalMinutes = ((todayDuration - totalHours) * 60).round();
      final durationString = '${totalHours}h ${totalMinutes}m';

      // Upcoming tours (awaiting payment, confirmed, or upcoming, from today onwards)
      final upcomingTours = bookings
          .where((b) =>
              (b.isConfirmed || b.isAwaitingPayment || b.isUpcoming) &&
              b.tourDate.isAfter(today.subtract(const Duration(days: 1))))
          .toList();
      upcomingTours.sort((a, b) => a.tourDate.compareTo(b.tourDate));

      // Performance summary (this month)
      final thisMonth = DateTime(now.year, now.month, 1);
      final nextMonth = thisMonth.month == 12 
          ? DateTime(now.year + 1, 1, 1) 
          : DateTime(now.year, thisMonth.month + 1, 1);

      final monthBookings = bookings.where((b) {
        return b.tourDate.isAtSameMomentAs(thisMonth) || 
               (b.tourDate.isAfter(thisMonth) && b.tourDate.isBefore(nextMonth));
      }).toList();

      final totalTours = monthBookings.length;
      final totalTourists = monthBookings.fold<int>(0, (acc, b) => acc + b.numberOfParticipants);
      final totalEarnings = monthBookings
          .where((b) => b.isPaid || b.isConfirmed || b.isCompleted)
          .fold<double>(0.0, (acc, b) => acc + b.totalAmount);

      // Generate monthly data for graph (last 6 months)
      final monthlyData = <int>[];
      for (int i = 5; i >= 0; i--) {
        final monthDate = DateTime(now.year, now.month - i, 1);
        final nextMonthDate = monthDate.month == 12 
            ? DateTime(monthDate.year + 1, 1, 1) 
            : DateTime(monthDate.year, monthDate.month + 1, 1);
        
        final monthTours = bookings.where((b) {
          return b.tourDate.isAtSameMomentAs(monthDate) || 
                 (b.tourDate.isAfter(monthDate) && b.tourDate.isBefore(nextMonthDate));
        }).length;
        
        monthlyData.add(monthTours);
      }

      // Get unread messages count
      int unreadMessagesCount = 0;
      try {
        final chatService = ChatService();
        final guideUser = await getGuideById(guideId);
        if (guideUser != null && guideUser.userId.isNotEmpty) {
          final unreadStream = chatService.getTotalUnreadMessagesCountStream(guideUser.userId);
          final unread = await unreadStream.first;
          unreadMessagesCount = unread;
        }
      } catch (_) {}

      return {
        'todayTours': todayTours,
        'todayTourists': todayTourists,
        'todayDuration': durationString,
        'todayEarnings': todayEarnings,
        'pendingCount': pendingCount,
        'awaitingPaymentCount': awaitingPaymentCount,
        'readyQrCount': readyQrCount,
        'upcomingTours': upcomingTours.take(5).toList(),
        'tourMap': tourMap,
        'totalTours': totalTours,
        'totalTourists': totalTourists,
        'avgRating': rating,
        'reviewCount': reviewCount,
        'totalEarnings': totalEarnings,
        'unreadMessagesCount': unreadMessagesCount,
        'monthlyData': monthlyData,
      };
    });
  }

  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserProfile.fromMap(uid, doc.data()!);
      }
    } catch (_) {}
    return null;
  }

  // ==========================================
  // GUIDE PROFILES (NEW ONBOARDING SYSTEM)
  // ==========================================

  Future<GuideProfile?> getGuideProfile(String userId) async {
    try {
      final doc = await _db.collection('guideProfiles').doc(userId).get();
      if (doc.exists && doc.data() != null) {
        return GuideProfile.fromFirestore(doc);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> hasCompletedGuideProfile(String userId) async {
    final profile = await getGuideProfile(userId);
    return profile?.profileCompleted ?? false;
  }

  Future<void> createGuideProfileDocument(GuideProfile profile) async {
    await _db.collection('guideProfiles').doc(profile.userId).set(profile.toMap());
    final guide = convertProfileToGuide(profile);
    await _db.collection('guides').doc(profile.userId).set(guide.toMap(), SetOptions(merge: true));
    await _db.collection('users').doc(profile.userId).set({
      'role': 'tour_guide',
      'guideId': profile.userId,
      'displayName': guide.name,
      'profileCompleted': true,
    }, SetOptions(merge: true));
  }

  Future<void> updateGuideProfileDocument(GuideProfile profile) async {
    await _db.collection('guideProfiles').doc(profile.userId).set(profile.toMap(), SetOptions(merge: true));
    final guide = convertProfileToGuide(profile);
    await _db.collection('guides').doc(profile.userId).set(guide.toMap(), SetOptions(merge: true));
    await _db.collection('users').doc(profile.userId).set({
      'role': 'tour_guide',
      'guideId': profile.userId,
      'displayName': guide.name,
    }, SetOptions(merge: true));
  }

  Future<List<GuideProfile>> fetchCompletedGuideProfiles() async {
    try {
      final snapshot = await _db
          .collection('guideProfiles')
          .where('profileCompleted', isEqualTo: true)
          .get();
      return snapshot.docs
          .map((d) => GuideProfile.fromFirestore(d))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Stream<List<GuideProfile>> getCompletedGuideProfilesStream() {
    return _db
        .collection('guideProfiles')
        .where('profileCompleted', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((d) => GuideProfile.fromFirestore(d))
          .toList();
    }).handleError((_) => []);
  }

  static final List<Guide> _demoGuides = [
    Guide(
      id: 'demo-guide-abebe',
      userId: 'demo-guide-abebe',
      name: 'Abebe Kebede',
      email: 'abebe.guide@ethioar.demo',
      phone: '+251911000111',
      bio: 'Licensed Lalibela specialist with deep knowledge of rock-hewn churches and Orthodox heritage.',
      languages: const ['English', 'Amharic', 'Italian'],
      qualifications: const ['MoCT Licensed Guide', 'Heritage Interpretation Certificate'],
      experienceYears: 8,
      price: 1500,
      rating: 4.8,
      reviewCount: 42,
      availability: {
        'Monday': true,
        'Tuesday': true,
        'Wednesday': false,
        'Thursday': true,
        'Friday': true,
        'Saturday': true,
        'Sunday': false,
      },
      status: 'active',
    ),
    Guide(
      id: 'demo-guide-hiwot',
      userId: 'demo-guide-hiwot',
      name: 'Hiwot Tadesse',
      email: 'hiwot.guide@ethioar.demo',
      phone: '+251922000222',
      bio: 'Gondar and Simien Mountains guide. Castles, wildlife, and highland trekking.',
      languages: const ['English', 'Amharic', 'French'],
      qualifications: const ['Wildlife First Aid', 'Mountain Guide Level 2'],
      experienceYears: 6,
      price: 1800,
      rating: 4.9,
      reviewCount: 31,
      availability: {
        'Monday': true,
        'Tuesday': true,
        'Wednesday': true,
        'Thursday': true,
        'Friday': true,
        'Saturday': false,
        'Sunday': false,
      },
      status: 'active',
    ),
  ];

  static final List<TourPackage> _demoTours = [
    TourPackage(
      id: 'demo-tour-lalibela',
      guideId: 'demo-guide-abebe',
      name: 'Lalibela Historical Tour',
      tourType: 'cultural-heritage',
      description: 'Walk the rock-hewn churches with narration covering architecture, liturgy, and local life.',
      durationHours: 5,
      price: 1500,
      attractions: const ['Bete Medhane Alem', 'Bete Maryam', 'Bete Giyorgis'],
      language: 'English',
    ),
    TourPackage(
      id: 'demo-tour-gondar',
      guideId: 'demo-guide-hiwot',
      name: 'Fasil Ghebbi & Gondar Castles',
      tourType: 'cultural-heritage',
      description: 'Royal enclosure, Debre Berhan Selassie, and the story of the Ethiopian highland court.',
      durationHours: 4,
      price: 1800,
      attractions: const ['Fasil Ghebbi', 'Debre Berhan Selassie'],
      language: 'English',
    ),
  ];
}
