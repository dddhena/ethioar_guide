import 'package:flutter_test/flutter_test.dart';
import 'package:ethioar_guide/models/payment.dart';
import 'package:ethioar_guide/models/reservation.dart';
import 'package:ethioar_guide/models/service_provider.dart';
import 'package:ethioar_guide/services/service_provider_service.dart';

void main() {
  group('Reservation workflow model', () {
    test('defaults new reservation requests to pending & unpaid in ETB', () {
      final res = Reservation(
        id: 'res-101',
        touristId: 'tourist-1',
        providerId: 'prov-1',
        serviceId: 'srv-1',
        serviceType: 'hotel',
        checkInDate: DateTime(2026, 12, 10),
        checkOutDate: DateTime(2026, 12, 12),
        numberOfGuests: 2,
        totalAmount: 9500,
        serviceName: 'Lakefront Suite',
        providerName: 'Kuriftu Resort',
      );

      expect(res.isPending, isTrue);
      expect(res.isAwaitingPayment, isFalse);
      expect(res.isPaid, isFalse);
      expect(res.qrUsed, isFalse);
      expect(res.formattedTotal, '9500 ETB');
      expect(res.effectiveQrToken, 'ETHIOAR-RES-res-101');
    });

    test('transitions through awaiting_payment -> confirmed/paid -> completed/expired -> reviewed', () {
      final awaitingPay = Reservation.fromMap('res-202', {
        'touristId': 't1',
        'providerId': 'p1',
        'serviceId': 's1',
        'serviceType': 'restaurant',
        'checkInDate': '2026-12-15T18:00:00.000',
        'numberOfGuests': 4,
        'totalAmount': 2400.0,
        'status': 'awaiting_payment',
        'paymentStatus': 'unpaid',
      });

      expect(awaitingPay.isAwaitingPayment, isTrue);
      expect(awaitingPay.isPaid, isFalse);

      final paidReady = awaitingPay.copyWith(
        status: 'confirmed',
        paymentStatus: 'paid',
        qrCodeToken: 'ETHIOAR-RES-res-202',
        qrUsed: false,
      );
      expect(paidReady.isConfirmed, isTrue);
      expect(paidReady.isPaid, isTrue);
      expect(paidReady.qrUsed, isFalse);

      final scannedExpired = paidReady.copyWith(
        status: 'completed',
        qrUsed: true,
        qrScannedAt: DateTime(2026, 12, 15, 18, 5),
      );
      expect(scannedExpired.isCompleted, isTrue);
      expect(scannedExpired.qrUsed, isTrue);
      expect(scannedExpired.hasReview, isFalse);

      final reviewed = scannedExpired.copyWith(
        ratingGiven: 5.0,
        reviewText: 'Great hospitality!',
      );
      expect(reviewed.hasReview, isTrue);
      expect(reviewed.ratingGiven, 5.0);
    });

    test('infers legacy paid state when paymentId is present without paymentStatus', () {
      final legacy = Reservation.fromMap('res-old', {
        'touristId': 't1',
        'providerId': 'p1',
        'serviceId': 's1',
        'serviceType': 'transport',
        'checkInDate': '2026-12-01T08:00:00.000',
        'status': 'confirmed',
        'paymentId': 'pay-999',
        'totalAmount': 3500,
      });

      expect(legacy.isPaid, isTrue);
      expect(legacy.qrUsed, isFalse);
    });

    test('recognizes refunded state on declined or cancelled reservations', () {
      final declinedRefunded = Reservation.fromMap('res-303', {
        'touristId': 't1',
        'providerId': 'p1',
        'serviceId': 's1',
        'serviceType': 'hotel',
        'checkInDate': '2026-12-20T12:00:00.000',
        'status': 'declined',
        'paymentStatus': 'refunded',
        'totalAmount': 4500,
      });

      expect(declinedRefunded.isDeclined, isTrue);
      expect(declinedRefunded.isRefunded, isTrue);
    });
  });

  group('Provider dashboard dynamic earnings calculation', () {
    test('sums today, week, and all-time earnings without double counting or refunded payments', () {
      final now = DateTime(2026, 12, 2, 16, 0);
      final provider = ServiceProvider(
        id: 'prov-1',
        userId: 'u-prov-1',
        businessName: 'Kuriftu Lodge',
        businessType: 'hotel',
        rating: 4.8,
        reviewCount: 12,
        approvalStatus: 'approved',
      );

      final reservations = [
        // Paid via Payment doc today
        Reservation(
          id: 'r1',
          touristId: 't1',
          providerId: 'prov-1',
          serviceId: 's1',
          serviceType: 'hotel',
          checkInDate: DateTime(2026, 12, 5),
          totalAmount: 5000,
          status: 'confirmed',
          paymentStatus: 'paid',
          paymentId: 'pay-1',
          createdAt: now,
        ),
        // Paid reservation without matching payment doc (fallback counts once for week/all-time)
        Reservation(
          id: 'r2',
          touristId: 't2',
          providerId: 'prov-1',
          serviceId: 's1',
          serviceType: 'hotel',
          checkInDate: DateTime(2026, 11, 29),
          totalAmount: 3000,
          status: 'completed',
          paymentStatus: 'paid',
          qrUsed: true,
          qrScannedAt: DateTime(2026, 11, 29, 10, 0),
          createdAt: DateTime(2026, 11, 28),
        ),
        // Refunded reservation (must be excluded)
        Reservation(
          id: 'r3',
          touristId: 't3',
          providerId: 'prov-1',
          serviceId: 's1',
          serviceType: 'hotel',
          checkInDate: DateTime(2026, 12, 2),
          totalAmount: 2000,
          status: 'declined',
          paymentStatus: 'refunded',
          paymentId: 'pay-3',
          createdAt: now,
        ),
      ];

      final payments = [
        Payment(
          id: 'pay-1',
          userId: 't1',
          bookingId: 'r1',
          providerId: 'prov-1',
          amount: 5000,
          status: 'completed',
          createdAt: null, // optimistic local write counts as today
        ),
        Payment(
          id: 'pay-3',
          userId: 't3',
          bookingId: 'r3',
          providerId: 'prov-1',
          amount: 2000,
          status: 'refunded',
          createdAt: now,
        ),
      ];

      final stats = ServiceProviderService.computeProviderDashboardStats(
        reservations: reservations,
        payments: payments,
        providerProfile: provider,
        unreadMessagesCount: 3,
        nowOverride: now,
      );

      expect(stats['todayEarnings'], 5000.0);
      expect(stats['weekEarnings'], 8000.0);
      expect(stats['totalEarnings'], 8000.0);
      expect(stats['readyQrCount'], 1);
      expect(stats['completedCount'], 1);
      expect(stats['unreadMessagesCount'], 3);
      expect(stats['rating'], 4.8);
      expect(stats['reviewCount'], 12);
    });
  });
}
