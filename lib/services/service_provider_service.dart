import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/api_config.dart';
import '../models/service_provider.dart';
import '../models/provider_service.dart';
import '../models/reservation.dart';
import '../models/payment.dart';
import '../models/review.dart';
import 'notification_service.dart';
import 'chat_service.dart';
import 'location_service.dart';
import 'payment_service.dart';

class NearbyServiceEntry {
  final ServiceProvider provider;
  final double distanceKm;

  const NearbyServiceEntry({
    required this.provider,
    required this.distanceKm,
  });
}

class ServiceProviderService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ==========================================
  // SERVICE PROVIDER BUSINESS PROFILE
  // ==========================================

  /// Register a new service provider business (starts in 'approved' or 'pending' state).
  Future<String> registerServiceProvider(ServiceProvider provider) async {
    final docRef = await _db.collection('service_providers').add(provider.toMap());
    // Also update the user's role to 'provider' in Firestore
    if (provider.userId.isNotEmpty) {
      await _db.collection('users').doc(provider.userId).set({
        'role': 'provider',
        'providerId': docRef.id,
      }, SetOptions(merge: true));
    }
    return docRef.id;
  }

  /// Update existing service provider information.
  Future<void> updateServiceProvider(ServiceProvider provider) async {
    await _db.collection('service_providers').doc(provider.id).update(provider.toMap());
  }

  /// Fetch provider profile for a specific authenticated user.
  Future<ServiceProvider?> getProviderByUserId(String uid) async {
    try {
      final snapshot = await _db
          .collection('service_providers')
          .where('userId', isEqualTo: uid)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        return ServiceProvider.fromMap(doc.id, doc.data());
      }
    } catch (_) {}
    return null;
  }

  /// Fetch a single provider by document ID.
  Future<ServiceProvider?> getProviderById(String id) async {
    try {
      final doc = await _db.collection('service_providers').doc(id).get();
      if (doc.exists && doc.data() != null) {
        return ServiceProvider.fromMap(doc.id, doc.data()!);
      }
    } catch (_) {}

    // Check demo providers fallback
    try {
      return _demoProviders.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  static const double defaultNearbyRadiusKm = 30.0;

  /// Filters approved service providers to those physically located near
  /// [originLatitude], [originLongitude] within [maxDistanceKm], skipping
  /// providers without valid coordinates (0, 0), and returns them sorted nearest-first.
  static List<NearbyServiceEntry> filterNearbyProviders({
    required List<ServiceProvider> providers,
    required double originLatitude,
    required double originLongitude,
    double maxDistanceKm = defaultNearbyRadiusKm,
  }) {
    final matches = <NearbyServiceEntry>[];
    for (final provider in providers) {
      if (!provider.isApproved) continue;
      if (provider.latitude == 0.0 && provider.longitude == 0.0) continue;
      final distKm = LocationService.calculateDistanceKm(
        originLatitude,
        originLongitude,
        provider.latitude,
        provider.longitude,
      );
      if (distKm <= maxDistanceKm) {
        matches.add(NearbyServiceEntry(provider: provider, distanceKm: distKm));
      }
    }
    matches.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return matches;
  }

  /// Fetch all approved service providers for tourists, with optional category/city filtering.
  Future<List<ServiceProvider>> fetchApprovedProviders({
    String? businessType,
    String? city,
  }) async {
    try {
      Query query = _db.collection('service_providers');

      if (businessType != null && businessType.isNotEmpty && businessType.toLowerCase() != 'all') {
        query = query.where('businessType', isEqualTo: businessType.toLowerCase());
      }

      final snapshot = await query.get();
      final list = snapshot.docs
          .map((d) => ServiceProvider.fromMap(d.id, d.data() as Map<String, dynamic>))
          .where((p) => p.isApproved)
          .toList();

      if (list.isNotEmpty) return list;
    } catch (_) {
      // Fall through to demo data
    }

    // Return filtered sample providers for browser testing/offline
    var sample = _demoProviders;
    if (businessType != null && businessType.isNotEmpty && businessType.toLowerCase() != 'all') {
      sample = sample.where((p) => p.businessType.toLowerCase() == businessType.toLowerCase()).toList();
    }
    if (city != null && city.isNotEmpty) {
      sample = sample.where((p) => p.city.toLowerCase().contains(city.toLowerCase())).toList();
    }
    return sample;
  }

  /// Admin: Fetch all providers (pending & approved).
  Future<List<ServiceProvider>> fetchAllProvidersAdmin() async {
    try {
      final snapshot = await _db.collection('service_providers').get();
      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs
            .map((d) => ServiceProvider.fromMap(d.id, d.data()))
            .toList();
      }
    } catch (_) {}
    return _demoProviders;
  }

  /// Admin: Approve or Reject a service provider.
  Future<void> updateProviderApprovalStatus(String providerId, String status) async {
    await _db.collection('service_providers').doc(providerId).update({
      'approvalStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // SERVICES (Rooms, Dining, Vehicles)
  // ==========================================

  /// Add a service offered by a provider.
  Future<String> addService(ProviderService service) async {
    final docRef = await _db.collection('services').add(service.toMap());
    return docRef.id;
  }

  /// Update an existing service.
  Future<void> updateService(ProviderService service) async {
    await _db.collection('services').doc(service.id).update(service.toMap());
  }

  /// Delete a service.
  /// Cascades to reservations made against it, their payment records,
  /// and reviews targeting the service.
  Future<void> deleteService(String serviceId) async {
    // 1. Find reservations booked against this service
    final resSnap = await _db
        .collection('reservations')
        .where('serviceId', isEqualTo: serviceId)
        .get();
    final resIds = resSnap.docs.map((d) => d.id).toList();

    // 2. Delete payment records linked to those reservations
    for (var i = 0; i < resIds.length; i += 30) {
      final chunk = resIds.sublist(i, i + 30 > resIds.length ? resIds.length : i + 30);
      final pays = await _db
          .collection('payments')
          .where('bookingId', whereIn: chunk)
          .get();
      final batch = _db.batch();
      for (final p in pays.docs) {
        batch.delete(p.reference);
      }
      if (pays.docs.isNotEmpty) await batch.commit();
    }

    // 3. Delete the reservations themselves
    for (final d in resSnap.docs) {
      await d.reference.delete();
    }

    // 4. Delete reviews targeting this service
    final reviews = await _db
        .collection('reviews')
        .where('targetType', isEqualTo: 'service')
        .where('targetId', isEqualTo: serviceId)
        .get();
    for (final d in reviews.docs) {
      await d.reference.delete();
    }

    // 5. Delete the service
    await _db.collection('services').doc(serviceId).delete();
  }

  /// Fetch all services for a specific provider.
  Future<List<ProviderService>> fetchServicesForProvider(String providerId) async {
    try {
      final snapshot = await _db
          .collection('services')
          .where('providerId', isEqualTo: providerId)
          .get();

      final list = snapshot.docs
          .map((d) => ProviderService.fromMap(d.id, d.data()))
          .toList();

      if (list.isNotEmpty) return list;
    } catch (_) {}

    // Fallback sample services
    return _demoServices.where((s) => s.providerId == providerId).toList();
  }

  /// Live count of services actually registered in Firestore for a provider.
  /// Unlike [getServicesStream], this does NOT fall back to demo data — used
  /// to enforce that verified providers must list services before booking.
  Stream<int> getServiceCountStream(String providerId) {
    return _db
        .collection('services')
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Stream of services for a provider.
  Stream<List<ProviderService>> getServicesStream(String providerId) {
    return _db
        .collection('services')
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return _demoServices.where((s) => s.providerId == providerId).toList();
      }
      return snapshot.docs
          .map((d) => ProviderService.fromMap(d.id, d.data()))
          .toList();
    });
  }

  // ==========================================
  // RESERVATIONS & BOOKINGS
  // ==========================================

  Future<Set<String>> _resolveProviderTargetIds(String providerIdOrUserId) async {
    final Set<String> targetIds = {};
    if (providerIdOrUserId.isEmpty) return targetIds;
    targetIds.add(providerIdOrUserId);
    try {
      final provDoc = await _db.collection('service_providers').doc(providerIdOrUserId).get();
      if (provDoc.exists && provDoc.data() != null) {
        final uid = provDoc.data()!['userId'] as String? ?? '';
        if (uid.isNotEmpty) targetIds.add(uid);
      }
      final byUser = await _db
          .collection('service_providers')
          .where('userId', isEqualTo: providerIdOrUserId)
          .get();
      for (final doc in byUser.docs) {
        targetIds.add(doc.id);
      }
    } catch (_) {}
    return targetIds;
  }

  Future<String> _resolveProviderUserId(String providerId) async {
    if (providerId.isEmpty) return '';
    try {
      final provDoc = await _db.collection('service_providers').doc(providerId).get();
      if (provDoc.exists && provDoc.data() != null) {
        final uid = provDoc.data()!['userId'] as String? ?? '';
        if (uid.isNotEmpty) return uid;
      }
    } catch (_) {}
    return providerId;
  }

  /// Validates availability, guest capacity, and duplicate overlapping bookings
  /// before placing a reservation request. Returns an error message or null if valid.
  Future<String?> checkServiceAvailability({
    required ProviderService serviceItem,
    required String touristId,
    required DateTime checkInDate,
    DateTime? checkOutDate,
    required int numberOfGuests,
  }) async {
    if (!serviceItem.isAvailable) {
      return '"${serviceItem.name}" is currently marked unavailable by the provider.';
    }
    if (serviceItem.capacity > 0 && numberOfGuests > serviceItem.capacity) {
      return 'Maximum capacity for "${serviceItem.name}" is ${serviceItem.capacity} guests.';
    }
    if (serviceItem.id.isEmpty || serviceItem.id == 'general-booking') {
      return null;
    }

    try {
      final snap = await _db
          .collection('reservations')
          .where('serviceId', isEqualTo: serviceItem.id)
          .get();

      final end = checkOutDate ?? checkInDate;
      for (final doc in snap.docs) {
        final r = Reservation.fromMap(doc.id, doc.data());
        if (r.isCancelled || r.isDeclined || r.isCompleted) continue;

        final rEnd = r.checkOutDate ?? r.checkInDate;
        final overlaps = !(end.isBefore(r.checkInDate) || checkInDate.isAfter(rEnd));
        if (overlaps && r.touristId == touristId) {
          return 'You already have an active reservation for "${serviceItem.name}" on these dates.';
        }
      }
    } catch (_) {}
    return null;
  }

  /// Tourist creates a service reservation request and notifies both parties.
  Future<String> createReservation(Reservation reservation) async {
    final docRef = await _db.collection('reservations').add(reservation.toMap());
    final resId = docRef.id;

    try {
      final svcLabel = reservation.serviceName.isNotEmpty ? reservation.serviceName : 'Service';
      final provLabel = reservation.providerName.isNotEmpty ? reservation.providerName : 'Provider';

      if (reservation.touristId.isNotEmpty) {
        await NotificationService().sendNotification(
          userId: reservation.touristId,
          title: 'Reservation Request Sent',
          message: 'Your request for $svcLabel at $provLabel was submitted. Once accepted, you can complete payment to receive your QR ticket.',
          type: 'reservation_created',
          relatedId: resId,
        );
      }

      if (reservation.providerId.isNotEmpty) {
        final provUserId = await _resolveProviderUserId(reservation.providerId);
        await NotificationService().sendNotification(
          userId: provUserId,
          title: 'New Reservation Request',
          message: '${reservation.touristName.isNotEmpty ? reservation.touristName : 'A tourist'} requested $svcLabel (${reservation.formattedDates}). Review and accept to request payment.',
          type: 'provider_reservation_created',
          relatedId: resId,
        );
      }
    } catch (_) {}

    return resId;
  }

  /// Step 2 of workflow: Provider accepts the reservation request and asks the tourist to pay.
  Future<void> acceptAndRequestPayment(Reservation reservation) async {
    if (reservation.isPaid) {
      await _db.collection('reservations').doc(reservation.id).update({
        'status': 'confirmed',
        'qrCodeToken': reservation.effectiveQrToken,
        'qrUsed': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await _db.collection('reservations').doc(reservation.id).update({
        'status': 'awaiting_payment',
        'paymentStatus': 'unpaid',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    try {
      if (reservation.touristId.isNotEmpty) {
        await NotificationService().sendNotification(
          userId: reservation.touristId,
          title: reservation.isPaid
              ? 'Reservation Confirmed'
              : 'Reservation Accepted — Payment Requested',
          message: reservation.isPaid
              ? '${reservation.providerName} confirmed your reservation for ${reservation.serviceName}. Open My Reservations to view your QR Entry Pass.'
              : '${reservation.providerName} accepted your reservation for ${reservation.serviceName} (${reservation.formattedDates}). Pay ${reservation.formattedTotal} in My Reservations to unlock your QR Entry Pass.',
          type: reservation.isPaid ? 'reservation_confirmed' : 'reservation_payment_requested',
          relatedId: reservation.id,
        );
      }
    } catch (_) {}
  }

  /// Step 3 of workflow: Tourist pays for an accepted reservation and unlocks single-use QR Pass.
  Future<String> completeReservationPayment({
    required Reservation reservation,
    required String paymentMethod,
    required String transactionId,
  }) async {
    final qrToken = 'ETHIOAR-RES-${reservation.id}';
    final isSandbox = (paymentMethod == 'chapa' && ApiConfig.isChapaSandbox);

    String paymentId = '';
    try {
      final paymentDoc = await _db.collection('payments').add({
        'userId': reservation.touristId,
        'bookingId': reservation.id,
        'reservationId': reservation.id,
        'providerId': reservation.providerId,
        'amount': reservation.totalAmount,
        'paymentMethod': paymentMethod,
        'transactionId': transactionId,
        'status': 'completed',
        'paymentType': 'provider_service',
        'title': '${reservation.serviceName} (${reservation.providerName})',
        'payerName': reservation.touristName,
        'payerPhone': reservation.touristPhone,
        'isSandbox': isSandbox,
        'qrCodeToken': qrToken,
        'receiptUrl': 'https://receipts.ethioar.guide/tx/$transactionId',
        'createdAt': FieldValue.serverTimestamp(),
      });
      paymentId = paymentDoc.id;
    } catch (_) {}

    await _db.collection('reservations').doc(reservation.id).update({
      'status': 'confirmed',
      'paymentStatus': 'paid',
      'paymentMethod': paymentMethod,
      'paymentTransactionId': transactionId,
      if (paymentId.isNotEmpty) 'paymentId': paymentId,
      'qrCodeToken': qrToken,
      'qrUsed': false,
      'paidAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    try {
      if (reservation.touristId.isNotEmpty) {
        await NotificationService().sendNotification(
          userId: reservation.touristId,
          title: 'Payment Successful — QR Pass Ready',
          message: 'Paid ${reservation.formattedTotal} (${reservation.serviceName}). Your single-use QR Pass is ready in My Reservations.',
          type: 'payment_success',
          relatedId: reservation.id,
        );
      }

      if (reservation.providerId.isNotEmpty) {
        final provUserId = await _resolveProviderUserId(reservation.providerId);
        await NotificationService().sendNotification(
          userId: provUserId,
          title: 'Reservation Paid — QR Pass Active',
          message: '${reservation.touristName.isNotEmpty ? reservation.touristName : 'Tourist'} paid ${reservation.formattedTotal} for ${reservation.serviceName}. Scan their QR Pass at check-in.',
          type: 'provider_reservation_paid',
          relatedId: reservation.id,
        );
      }
    } catch (_) {}

    return qrToken;
  }

  /// Record a standalone payment in Firestore and trigger notifications.
  Future<String> createPayment(Payment payment) async {
    final docRef = await _db.collection('payments').add(payment.toMap());
    final paymentId = docRef.id;

    try {
      if (payment.userId.isNotEmpty) {
        await NotificationService().sendNotification(
          userId: payment.userId,
          title: 'Payment Successful',
          message: 'Payment of ${payment.formattedAmount} via ${payment.formattedMethod} (Tx: ${payment.transactionId}) was successful.',
          type: 'payment_success',
          relatedId: payment.bookingId,
        );
      }
    } catch (_) {}

    return paymentId;
  }

  /// Provider confirms, declines, cancels, or completes a reservation.
  /// Automatically marks any linked completed payment as refunded when declining or cancelling.
  Future<void> updateReservationStatus(String reservationId, String status) async {
    final resRef = _db.collection('reservations').doc(reservationId);
    final existingDoc = await resRef.get();
    final existing = (existingDoc.exists && existingDoc.data() != null)
        ? Reservation.fromMap(existingDoc.id, existingDoc.data()!)
        : null;

    final isTermination = status == 'declined' || status == 'cancelled';
    final shouldRefund = isTermination &&
        existing != null &&
        (existing.isPaid || existing.paymentId.isNotEmpty);

    await resRef.update({
      'status': status,
      if (shouldRefund) 'paymentStatus': 'refunded',
      if (status == 'completed') 'qrUsed': true,
      if (status == 'completed') 'qrScannedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (shouldRefund) {
      try {
        // Real gateway refund (Chapa) / manual-refund flag for other methods.
        await PaymentService().refundPaymentsForBooking(
          reservationId,
          reason: 'Reservation $status by provider',
        );
      } catch (_) {}
    }

    // Notify the tourist about status change
    try {
      if (existing != null && existing.touristId.isNotEmpty) {
        final isConf = status == 'confirmed';
        final isDecl = status == 'declined';
        final isCanc = status == 'cancelled';
        final title = isConf
            ? 'Reservation Confirmed'
            : isDecl
                ? 'Reservation Declined'
                : isCanc
                    ? 'Reservation Cancelled'
                    : 'Reservation Status: ${status.toUpperCase()}';
        final refundNote = shouldRefund ? ' Your payment of ${existing.formattedTotal} has been marked for refund.' : '';
        final msg = isConf
            ? '${existing.providerName.isNotEmpty ? existing.providerName : 'The provider'} confirmed your reservation for ${existing.serviceName}.'
            : isDecl
                ? 'Your reservation request for ${existing.serviceName} was declined by the provider.$refundNote'
                : isCanc
                    ? 'Your reservation for ${existing.serviceName} was cancelled.$refundNote'
                    : 'Your reservation is now $status.';

        await NotificationService().sendNotification(
          userId: existing.touristId,
          title: title,
          message: msg,
          type: isConf
              ? 'reservation_confirmed'
              : isDecl
                  ? 'reservation_declined'
                  : isCanc
                      ? 'reservation_cancelled'
                      : 'reservation_update',
          relatedId: reservationId,
        );
      }
    } catch (_) {}
  }

  /// Tourist cancels their own reservation — allowed any time before
  /// check-in/completion. If the reservation was paid, all linked payments
  /// are refunded (Chapa API for Chapa payments, manual flag otherwise).
  /// Returns 'refunded', 'refund_pending', or '' (unpaid) so the UI can
  /// show a localized message.
  Future<String> cancelReservationByTourist({
    required String reservationId,
    required String touristId,
  }) async {
    final resRef = _db.collection('reservations').doc(reservationId);
    final snap = await resRef.get();
    if (!snap.exists || snap.data() == null) {
      throw Exception('Reservation not found.');
    }
    final r = Reservation.fromMap(snap.id, snap.data()!);
    if (r.touristId != touristId) {
      throw Exception('This reservation does not belong to you.');
    }
    if (r.isCompleted || r.qrUsed) {
      throw Exception('This reservation was already checked in and cannot be cancelled.');
    }
    if (r.isCancelled) {
      throw Exception('This reservation is already cancelled.');
    }

    final wasPaid = r.isPaid || r.paymentId.isNotEmpty || r.paymentStatus == 'paid';

    await resRef.update({
      'status': 'cancelled',
      'paymentStatus': wasPaid ? 'refund_pending' : r.paymentStatus,
      'cancelledBy': 'tourist',
      'cancelledAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    String refundNote = '';
    String refundOutcome = '';
    if (wasPaid) {
      final outcome = await PaymentService().refundPaymentsForBooking(
        reservationId,
        reason: 'Tourist cancelled reservation: ${r.serviceName}',
      );
      final paymentStatus =
          outcome == 'refunded' ? 'refunded' : 'refund_pending';
      await resRef.update({'paymentStatus': paymentStatus});
      refundOutcome = paymentStatus;
      refundNote = outcome == 'refunded'
          ? ' Your payment of ${r.formattedTotal} was refunded.'
          : ' Your refund of ${r.formattedTotal} is being processed.';
    }

    // Notify the provider
    try {
      final provUserId = await _resolveProviderUserId(r.providerId);
      if (provUserId.isNotEmpty) {
        await NotificationService().sendNotification(
          userId: provUserId,
          title: 'Reservation Cancelled by Tourist',
          message:
              '${r.touristName.isNotEmpty ? r.touristName : 'A tourist'} cancelled their reservation for ${r.serviceName}.$refundNote',
          type: 'reservation_cancelled',
          relatedId: reservationId,
        );
      }
    } catch (_) {}

    return refundOutcome;
  }

  /// Step 4 of workflow: Provider atomically verifies & redeems a single-use QR ticket
  /// inside a Firestore transaction, marking the reservation completed and permanently expired.
  /// Also supports fallback verification of standalone payment docs (e.g. entrance fees).
  Future<Map<String, dynamic>> verifyAndExpireReservationQr({
    required String scannedCode,
    required String providerId,
    String providerUserId = '',
  }) async {
    final trimmed = scannedCode.trim();
    if (trimmed.isEmpty) {
      return {
        'status': 'invalid',
        'reservation': null,
        'message': 'Please select a paid reservation or enter a QR Ticket code.',
      };
    }

    final targetIds = await _resolveProviderTargetIds(providerId);
    if (providerUserId.isNotEmpty) targetIds.add(providerUserId);

    String resDocId = trimmed.startsWith('ETHIOAR-RES-')
        ? trimmed.substring('ETHIOAR-RES-'.length)
        : trimmed;

    var resRef = _db.collection('reservations').doc(resDocId);
    var resSnap = await resRef.get();

    if (!resSnap.exists) {
      final byToken = await _db
          .collection('reservations')
          .where('qrCodeToken', isEqualTo: trimmed)
          .limit(1)
          .get();
      if (byToken.docs.isNotEmpty) {
        resDocId = byToken.docs.first.id;
        resRef = _db.collection('reservations').doc(resDocId);
        resSnap = byToken.docs.first;
      }
    }

    if (resSnap.exists) {
      final txResult = await _db.runTransaction<Map<String, dynamic>>((tx) async {
        final snap = await tx.get(resRef);
        if (!snap.exists || snap.data() == null) {
          return {
            'status': 'invalid',
            'reservation': null,
            'message': 'Reservation record no longer exists.',
          };
        }

        final r = Reservation.fromMap(snap.id, snap.data()!);

        if (targetIds.isNotEmpty && !targetIds.contains(r.providerId)) {
          return {
            'status': 'invalid',
            'reservation': r,
            'message': 'This ticket belongs to another provider (${r.providerName.isNotEmpty ? r.providerName : r.providerId}).',
          };
        }

        if (r.qrUsed || r.isCompleted) {
          return {
            'status': 'expired',
            'reservation': r,
            'message': 'This QR Ticket has already been scanned and is permanently expired.',
          };
        }

        if (r.isCancelled || r.isDeclined) {
          return {
            'status': 'invalid',
            'reservation': r,
            'message': 'This reservation was ${r.status.toUpperCase()} and cannot be redeemed.',
          };
        }

        if (!r.isConfirmed || !r.isPaid) {
          return {
            'status': 'invalid',
            'reservation': r,
            'message': 'Reservation status is "${r.status.toUpperCase()}" (${r.paymentStatus.toUpperCase()}). Tickets can only be redeemed once PAID and CONFIRMED.',
          };
        }

        tx.update(resRef, {
          'status': 'completed',
          'qrUsed': true,
          'qrScannedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final updated = r.copyWith(
          status: 'completed',
          qrUsed: true,
          qrScannedAt: DateTime.now(),
        );

        return {
          'status': 'success',
          'reservation': updated,
          'message': 'Ticket verified! Check-in completed for ${r.touristName}. QR code is now permanently expired.',
        };
      });

      if (txResult['status'] == 'success' && txResult['reservation'] is Reservation) {
        final r = txResult['reservation'] as Reservation;
        if (r.touristId.isNotEmpty) {
          try {
            await NotificationService().sendNotification(
              userId: r.touristId,
              title: 'QR Entry Pass Checked In & Expired',
              message: '${r.providerName.isNotEmpty ? r.providerName : 'Provider'} verified your QR Pass for ${r.serviceName}. You can now leave a review in My Reservations.',
              type: 'reservation_qr_verified',
              relatedId: r.id,
            );
          } catch (_) {}
        }
      }

      return txResult;
    }

    // Fallback: Atomic verification for standalone payment receipts (e.g. entrance fees)
    final payRef = _db.collection('payments').doc(trimmed);
    return _db.runTransaction<Map<String, dynamic>>((tx) async {
      final payDoc = await tx.get(payRef);
      if (!payDoc.exists || payDoc.data() == null) {
        return {
          'status': 'invalid',
          'reservation': null,
          'message': 'Ticket not found. Reference "$trimmed" does not match any reservation or payment receipt.',
        };
      }

      final payData = payDoc.data()!;
      final payStatus = payData['status'] as String? ?? '';
      final payTitle = payData['title'] as String? ?? 'Payment Receipt';
      final payAmount = ((payData['amount'] ?? 0) as num).toDouble();
      final payerName = payData['payerName'] as String? ?? 'Tourist';

      final previewRes = Reservation(
        id: trimmed,
        touristId: '',
        providerId: payData['providerId'] as String? ?? '',
        serviceId: '',
        serviceType: '',
        checkInDate: DateTime.now(),
        status: 'completed',
        paymentStatus: 'paid',
        qrUsed: true,
        serviceName: payTitle,
        touristName: payerName,
        totalAmount: payAmount,
      );

      if (payStatus == 'completed_scanned' || payStatus == 'verified_scanned') {
        return {
          'status': 'expired',
          'reservation': previewRes,
          'message': 'This QR receipt has already been scanned and expired.',
        };
      }

      if (payStatus == 'completed' || payStatus == 'verified' || payStatus == 'paid') {
        tx.update(payRef, {
          'status': 'completed_scanned',
          'verifiedAt': FieldValue.serverTimestamp(),
        });
        return {
          'status': 'success',
          'reservation': previewRes,
          'message': 'Payment receipt verified and marked used.',
        };
      }

      return {
        'status': 'invalid',
        'reservation': null,
        'message': 'Payment status is "${payStatus.toUpperCase()}". Verification declined.',
      };
    });
  }

  /// Verified post-check-in review submission: updates reservation and recalculates
  /// the ServiceProvider's rating & reviewCount transactionally.
  Future<void> submitProviderReview({
    required Reservation reservation,
    required double rating,
    required String comment,
  }) async {
    final resRef = _db.collection('reservations').doc(reservation.id);
    final provRef = _db.collection('service_providers').doc(reservation.providerId);
    final reviewRef = provRef.collection('reviews').doc(reservation.id);

    await _db.runTransaction((tx) async {
      final resSnap = await tx.get(resRef);
      if (!resSnap.exists || resSnap.data() == null) {
        throw Exception('Reservation not found.');
      }
      final currentRes = Reservation.fromMap(resSnap.id, resSnap.data()!);
      if (!currentRes.isCompleted) {
        throw Exception('Reviews can only be submitted after check-in is completed.');
      }
      if (currentRes.hasReview) {
        throw Exception('You have already reviewed this reservation.');
      }

      final provSnap = await tx.get(provRef);
      if (provSnap.exists && provSnap.data() != null) {
        final pData = provSnap.data()!;
        final oldCount = (pData['reviewCount'] ?? 0) as int;
        final oldRating = (pData['rating'] ?? 4.5).toDouble();
        final newCount = oldCount + 1;
        // Weight initial seed smoothly once real reviews accumulate
        final newAvg = oldCount == 0 ? rating : ((oldRating * oldCount) + rating) / newCount;

        tx.update(provRef, {
          'rating': double.parse(newAvg.toStringAsFixed(2)),
          'reviewCount': newCount,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      tx.update(resRef, {
        'ratingGiven': rating,
        'reviewText': comment.trim(),
        'reviewedAt': FieldValue.serverTimestamp(),
      });

      tx.set(reviewRef, {
        'reservationId': reservation.id,
        'touristId': reservation.touristId,
        'touristName': reservation.touristName,
        'serviceName': reservation.serviceName,
        'rating': rating,
        'comment': comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      final unifiedReviewId = Review.buildReviewDocId(
        targetType: ReviewTargetType.service,
        targetId: reservation.providerId,
        userId: reservation.touristId,
      );
      tx.set(_db.collection('reviews').doc(unifiedReviewId), {
        'targetType': ReviewTargetType.service.collectionKey,
        'targetId': reservation.providerId,
        'targetName': reservation.providerName,
        'userId': reservation.touristId,
        'userName': reservation.touristName,
        'rating': rating,
        'comment': comment.trim(),
        'verifiedBookingId': reservation.id,
        'isVerifiedVisit': true,
        'clientUpdatedMs': DateTime.now().millisecondsSinceEpoch,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Fetch a single reservation by ID
  Future<Reservation?> getReservationById(String reservationId) async {
    try {
      final doc = await _db.collection('reservations').doc(reservationId).get();
      if (doc.exists && doc.data() != null) {
        return Reservation.fromMap(doc.id, doc.data()!);
      }
    } catch (_) {}
    return null;
  }

  /// Filtered stream of reservations for a specific provider business or user account.
  Stream<List<Reservation>> getProviderReservationsStream(String providerIdOrUserId) {
    if (providerIdOrUserId.isEmpty) return Stream.value([]);

    return Stream.fromFuture(_resolveProviderTargetIds(providerIdOrUserId)).asyncExpand((targetIds) {
      if (targetIds.isEmpty) return Stream.value([]);
      return _db
          .collection('reservations')
          .where('providerId', whereIn: targetIds.take(10).toList())
          .snapshots()
          .map((snapshot) {
        final list = snapshot.docs
            .map((d) => Reservation.fromMap(d.id, d.data()))
            .toList();
        list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
        return list;
      });
    });
  }

  /// Filtered stream of payments for a specific provider business or user account.
  Stream<List<Payment>> getProviderPaymentsStream(String providerIdOrUserId) {
    if (providerIdOrUserId.isEmpty) return Stream.value([]);

    return Stream.fromFuture(_resolveProviderTargetIds(providerIdOrUserId)).asyncExpand((targetIds) {
      if (targetIds.isEmpty) return Stream.value([]);
      return _db
          .collection('payments')
          .where('providerId', whereIn: targetIds.take(10).toList())
          .snapshots()
          .map((snapshot) {
        final list = snapshot.docs
            .map((d) => Payment.fromMap(d.id, d.data()))
            .toList();
        list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
        return list;
      });
    });
  }

  /// Stream of payments made by a tourist user.
  Stream<List<Payment>> getTouristPaymentsStream(String userId) {
    return _db
        .collection('payments')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((d) => Payment.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  /// Stream of reservations made by a tourist.
  Stream<List<Reservation>> getTouristReservationsStream(String touristId) {
    return _db
        .collection('reservations')
        .where('touristId', isEqualTo: touristId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((d) => Reservation.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  // ==========================================
  // DASHBOARD STATISTICS
  // ==========================================

  /// Pure helper to compute provider dashboard metrics & period-filtered earnings.
  static Map<String, dynamic> computeProviderDashboardStats({
    required List<Reservation> reservations,
    required List<Payment> payments,
    required ServiceProvider? providerProfile,
    int unreadMessagesCount = 0,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    final weekStart = todayStart.subtract(const Duration(days: 6));

    bool isSameDay(DateTime d) => !d.isBefore(todayStart) && d.isBefore(todayEnd);
    bool isThisWeek(DateTime d) => !d.isBefore(weekStart) && d.isBefore(todayEnd);

    final pendingCount = reservations.where((r) => r.isPending).length;
    final awaitingPaymentCount = reservations.where((r) => r.isAwaitingPayment).length;
    final readyQrCount = reservations.where((r) => r.isConfirmed && r.isPaid && !r.qrUsed).length;
    final completedCount = reservations.where((r) => r.isCompleted || r.qrUsed).length;

    final todayReservationsCount = reservations.where((r) {
      final ts = r.createdAt ?? now;
      return isSameDay(ts) || isSameDay(r.checkInDate);
    }).length;

    final weekReservationsCount = reservations.where((r) {
      final ts = r.createdAt ?? now;
      return isThisWeek(ts) || isThisWeek(r.checkInDate);
    }).length;

    // Collect refunded / failed reservation references so cancelled/refunded items never count.
    final Set<String> revokedBookingIds = {};
    final Set<String> revokedPaymentIds = {};
    for (final p in payments) {
      final st = p.status.toLowerCase();
      if (st == 'refunded' || st == 'failed' || st == 'rejected' || st == 'cancelled') {
        if (p.bookingId.isNotEmpty) revokedBookingIds.add(p.bookingId);
        if (p.id.isNotEmpty) revokedPaymentIds.add(p.id);
      }
    }

    double totalEarnings = 0.0;
    double todayEarnings = 0.0;
    double weekEarnings = 0.0;

    final Set<String> countedBookingIds = {};
    final Set<String> countedPaymentIds = {};

    for (final p in payments) {
      final isEarned = p.isVerified ||
          p.status == 'paid' ||
          p.status == 'completed_scanned' ||
          p.status == 'verified_scanned';
      if (!isEarned) continue;

      totalEarnings += p.amount;
      final dt = p.createdAt ?? now;
      if (isSameDay(dt)) todayEarnings += p.amount;
      if (isThisWeek(dt)) weekEarnings += p.amount;

      if (p.bookingId.isNotEmpty) countedBookingIds.add(p.bookingId);
      if (p.id.isNotEmpty) countedPaymentIds.add(p.id);
    }

    // Fallback for paid reservations whose payment doc uses another target ID or isn't synced yet.
    for (final r in reservations) {
      if (!r.isPaid || r.isRefunded || r.isDeclined || r.isCancelled) continue;
      if (!(r.isConfirmed || r.isCompleted || r.qrUsed)) continue;
      if (countedBookingIds.contains(r.id) || revokedBookingIds.contains(r.id)) continue;
      if (r.paymentId.isNotEmpty &&
          (countedPaymentIds.contains(r.paymentId) || revokedPaymentIds.contains(r.paymentId))) {
        continue;
      }

      totalEarnings += r.totalAmount;
      final dt = r.qrScannedAt ?? r.createdAt ?? now;
      if (isSameDay(dt)) todayEarnings += r.totalAmount;
      if (isThisWeek(dt)) weekEarnings += r.totalAmount;
    }

    return {
      'reservationsCount': reservations.length,
      'confirmedReservations': readyQrCount + completedCount,
      'pendingCount': pendingCount,
      'awaitingPaymentCount': awaitingPaymentCount,
      'readyQrCount': readyQrCount,
      'completedCount': completedCount,
      'todayReservationsCount': todayReservationsCount,
      'weekReservationsCount': weekReservationsCount,
      'totalEarnings': totalEarnings,
      'todayEarnings': todayEarnings,
      'weekEarnings': weekEarnings,
      'unreadMessagesCount': unreadMessagesCount,
      'rating': providerProfile?.rating ?? 0.0,
      'reviewCount': providerProfile?.reviewCount ?? 0,
      'approvalStatus': providerProfile?.approvalStatus ?? 'approved',
    };
  }

  /// Real-time dashboard statistics stream for a provider.
  /// Subscribes simultaneously to filtered `reservations`, `payments`, `service_providers`,
  /// and unread messages streams so Earnings and counts update immediately on any change.
  Stream<Map<String, dynamic>> getProviderDashboardStatsStream(String providerIdOrUserId) {
    if (providerIdOrUserId.isEmpty) return Stream.value({});

    late StreamController<Map<String, dynamic>> controller;
    final List<StreamSubscription<dynamic>> subs = [];

    controller = StreamController<Map<String, dynamic>>.broadcast(
      onListen: () async {
        final targetIds = await _resolveProviderTargetIds(providerIdOrUserId);
        if (controller.isClosed) return;
        if (targetIds.isEmpty) {
          controller.add({});
          return;
        }

        final targetList = targetIds.take(10).toList();
        List<Reservation> latestReservations = [];
        List<Payment> latestPayments = [];
        ServiceProvider? latestProvider;
        int latestUnread = 0;

        String resolvedProviderUserUid = providerIdOrUserId;
        for (final id in targetList) {
          try {
            final provDoc = await _db.collection('service_providers').doc(id).get();
            if (provDoc.exists && provDoc.data() != null) {
              latestProvider = ServiceProvider.fromMap(provDoc.id, provDoc.data()!);
              if (latestProvider.userId.isNotEmpty) {
                resolvedProviderUserUid = latestProvider.userId;
              }
              break;
            }
          } catch (_) {}
        }

        void emitStats() {
          if (controller.isClosed) return;
          controller.add(
            computeProviderDashboardStats(
              reservations: latestReservations,
              payments: latestPayments,
              providerProfile: latestProvider,
              unreadMessagesCount: latestUnread,
            ),
          );
        }

        emitStats();

        subs.add(
          _db
              .collection('reservations')
              .where('providerId', whereIn: targetList)
              .snapshots()
              .listen(
            (snap) {
              latestReservations = snap.docs
                  .map((d) => Reservation.fromMap(d.id, d.data()))
                  .toList();
              emitStats();
            },
            onError: (_) {},
          ),
        );

        subs.add(
          _db
              .collection('payments')
              .where('providerId', whereIn: targetList)
              .snapshots()
              .listen(
            (snap) {
              latestPayments = snap.docs
                  .map((d) => Payment.fromMap(d.id, d.data()))
                  .toList();
              emitStats();
            },
            onError: (_) {},
          ),
        );

        subs.add(
          _db
              .collection('service_providers')
              .where(FieldPath.documentId, whereIn: targetList)
              .snapshots()
              .listen(
            (snap) {
              if (snap.docs.isNotEmpty) {
                final doc = snap.docs.first;
                latestProvider = ServiceProvider.fromMap(doc.id, doc.data());
                emitStats();
              }
            },
            onError: (_) {},
          ),
        );

        subs.add(
          ChatService()
              .getTotalUnreadMessagesCountStream(resolvedProviderUserUid)
              .listen(
            (unread) {
              latestUnread = unread;
              emitStats();
            },
            onError: (_) {},
          ),
        );
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
        subs.clear();
      },
    );

    return controller.stream;
  }

  // ==========================================
  // SAMPLE ETHIOPIAN DEMO DATA FOR WEB / OFFLINE
  // ==========================================

  static final List<ServiceProvider> _demoProviders = [
    ServiceProvider(
      id: 'demo-kuriftu-bishoftu',
      userId: 'demo-user-1',
      businessName: 'Kuriftu Resort & Spa',
      businessType: 'hotel',
      description: 'Luxury lakeside resort with private cottages, swimming pool, organic dining, and wellness spa.',
      address: 'Lake Kuriftu, Bishoftu',
      city: 'Bishoftu / Addis Ababa',
      region: 'Oromia',
      latitude: 8.7522,
      longitude: 38.9785,
      phone: '+251 11 433 9000',
      facilities: ['Free WiFi', 'Swimming Pool', 'Spa & Massage', 'Lake View', 'Breakfast Included', 'Airport Transfer'],
      priceRange: r'$$$',
      openingHours: '24/7 Front Desk',
      rating: 4.8,
      reviewCount: 142,
      approvalStatus: 'approved',
    ),
    ServiceProvider(
      id: 'demo-maribela-lalibela',
      userId: 'demo-user-2',
      businessName: 'Maribela Hotel Lalibela',
      businessType: 'hotel',
      description: 'Breathtaking mountain-view hotel located 5 minutes from the UNESCO Lalibela Rock-Hewn Churches.',
      address: 'Lalibela Mountain Ridge',
      city: 'Lalibela',
      region: 'Amhara',
      latitude: 12.0345,
      longitude: 39.0490,
      phone: '+251 33 336 0038',
      facilities: ['Free WiFi', 'Mountain View', 'Restaurant & Bar', 'Tour Guides', 'Airport Shuttle', 'Free Breakfast'],
      priceRange: r'$$',
      openingHours: '24/7',
      rating: 4.9,
      reviewCount: 98,
      approvalStatus: 'approved',
    ),
    ServiceProvider(
      id: 'demo-yod-abyssinia',
      userId: 'demo-user-3',
      businessName: 'Yod Abyssinia Cultural Restaurant',
      businessType: 'restaurant',
      description: 'Authentic Ethiopian cultural dining with live traditional music, dance shows, and traditional coffee ceremonies.',
      address: 'Bole Medhanialem, Addis Ababa',
      city: 'Addis Ababa',
      region: 'Addis Ababa',
      latitude: 8.9986,
      longitude: 38.7892,
      phone: '+251 11 661 2179',
      facilities: ['Live Cultural Music', 'Vegetarian/Fasting Menu', 'Traditional Coffee', 'Group Seating', 'Parking'],
      priceRange: r'$$',
      openingHours: '12:00 PM - 11:30 PM',
      rating: 4.7,
      reviewCount: 310,
      approvalStatus: 'approved',
    ),
    ServiceProvider(
      id: 'demo-ethiotour-transport',
      userId: 'demo-user-4',
      businessName: 'EthioTour Transport & Van Hire',
      businessType: 'transport',
      description: 'Reliable 4WD land cruisers, modern tourist minivans, and airport pickup services across Ethiopia.',
      address: 'Bole Airport Road, Addis Ababa',
      city: 'Addis Ababa',
      region: 'Addis Ababa',
      latitude: 9.0054,
      longitude: 38.7750,
      phone: '+251 91 123 4567',
      facilities: ['4WD Land Cruisers', 'AC Minivans', 'English Speaking Drivers', 'Airport Pickup', 'Luggage Assistance'],
      priceRange: r'$$',
      openingHours: '6:00 AM - 10:00 PM',
      rating: 4.8,
      reviewCount: 76,
      approvalStatus: 'approved',
    ),
  ];

  static final List<ProviderService> _demoServices = [
    ProviderService(
      id: 'srv-k1',
      providerId: 'demo-kuriftu-bishoftu',
      name: 'Executive Lakefront Presidential Suite',
      serviceType: 'room',
      description: 'King-size bed, private wooden balcony overlooking Lake Kuriftu, jacuzzi bath, and complimentary wine.',
      price: 9500.0,
      capacity: 2,
      isAvailable: true,
    ),
    ProviderService(
      id: 'srv-k2',
      providerId: 'demo-kuriftu-bishoftu',
      name: 'Deluxe Garden Cottage',
      serviceType: 'room',
      description: 'Spacious cottage amidst lush botanical gardens with rain shower and fireplace.',
      price: 6500.0,
      capacity: 2,
      isAvailable: true,
    ),
    ProviderService(
      id: 'srv-m1',
      providerId: 'demo-maribela-lalibela',
      name: 'Panoramic Valley View Deluxe Room',
      serviceType: 'room',
      description: 'Private balcony facing the Lalibela valley with sunset views, luxury en-suite bathroom, and heated blankets.',
      price: 4800.0,
      capacity: 2,
      isAvailable: true,
    ),
    ProviderService(
      id: 'srv-y1',
      providerId: 'demo-yod-abyssinia',
      name: 'Cultural Feast & Dance Night (VIP Table)',
      serviceType: 'dining',
      description: 'Prime front-row table for traditional dance show, mixed Beyaynetu / Tibs feast, and Tej honey wine.',
      price: 1800.0,
      capacity: 4,
      isAvailable: true,
    ),
    ProviderService(
      id: 'srv-t1',
      providerId: 'demo-ethiotour-transport',
      name: 'Airport VIP Transfer (Bole International Airport)',
      serviceType: 'vehicle',
      description: 'Dedicated greeting at terminal, luggage handling, and transfer to any hotel in Addis Ababa.',
      price: 1200.0,
      capacity: 4,
      isAvailable: true,
    ),
    ProviderService(
      id: 'srv-t2',
      providerId: 'demo-ethiotour-transport',
      name: 'Full Day 4WD Land Cruiser with Driver',
      serviceType: 'vehicle',
      description: 'Rugged luxury Land Cruiser with experienced driver for regional trips (Debre Libanos, Wenchi, etc.).',
      price: 8500.0,
      capacity: 5,
      isAvailable: true,
    ),
  ];
}
