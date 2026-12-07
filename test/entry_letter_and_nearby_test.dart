import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ethioar_guide/models/payment.dart';
import 'package:ethioar_guide/models/service_provider.dart';
import 'package:ethioar_guide/services/service_provider_service.dart';
import 'package:ethioar_guide/widgets/entry_verification_letter_dialog.dart';

void main() {
  group('ServiceProviderService.filterNearbyProviders', () {
    const lalibelaLat = 12.0319;
    const lalibelaLon = 39.0472;

    final providers = [
      ServiceProvider(
        id: 'far-bishoftu',
        userId: 'owner-far',
        businessName: 'Kuriftu Resort & Spa',
        businessType: 'hotel',
        city: 'Bishoftu',
        latitude: 8.7522,
        longitude: 38.9785,
        approvalStatus: 'approved',
      ),
      ServiceProvider(
        id: 'near-lalibela-2',
        userId: 'owner-near-2',
        businessName: 'Ben Abeba Restaurant',
        businessType: 'restaurant',
        city: 'Lalibela',
        latitude: 12.0410,
        longitude: 39.0510,
        approvalStatus: 'approved',
      ),
      ServiceProvider(
        id: 'near-lalibela-1',
        userId: 'owner-near-1',
        businessName: 'Maribela Hotel Lalibela',
        businessType: 'hotel',
        city: 'Lalibela',
        latitude: 12.0345,
        longitude: 39.0490,
        approvalStatus: 'approved',
      ),
      ServiceProvider(
        id: 'pending-lalibela',
        userId: 'owner-pending',
        businessName: 'Unapproved Guest House',
        businessType: 'hotel',
        city: 'Lalibela',
        latitude: 12.0325,
        longitude: 39.0475,
        approvalStatus: 'pending',
      ),
      ServiceProvider(
        id: 'zero-coords',
        userId: 'owner-zero',
        businessName: 'Missing Location Cafe',
        businessType: 'restaurant',
        city: 'Lalibela',
        latitude: 0.0,
        longitude: 0.0,
        approvalStatus: 'approved',
      ),
    ];

    test('includes only approved providers with valid coords within 30 km sorted nearest first', () {
      final nearby = ServiceProviderService.filterNearbyProviders(
        providers: providers,
        originLatitude: lalibelaLat,
        originLongitude: lalibelaLon,
      );

      expect(nearby.map((e) => e.provider.id).toList(), [
        'near-lalibela-1',
        'near-lalibela-2',
      ]);
      expect(nearby.first.distanceKm, lessThan(nearby.last.distanceKm));
      expect(nearby.every((e) => e.distanceKm <= 30.0), isTrue);
    });

    test('excludes distant providers even when radius is expanded to 50 km', () {
      final nearby = ServiceProviderService.filterNearbyProviders(
        providers: providers,
        originLatitude: lalibelaLat,
        originLongitude: lalibelaLon,
        maxDistanceKm: 50.0,
      );

      expect(nearby.any((e) => e.provider.id == 'far-bishoftu'), isFalse);
      expect(nearby.length, 2);
    });
  });

  group('EntryPermitLetterData business rules', () {
    test('blocks official letter generation until admin verification succeeds', () {
      final pendingPayment = Payment(
        id: 'pay12345pending',
        userId: 'tourist-1',
        amount: 1500,
        status: 'pending',
        paymentType: 'entrance_fee',
        title: 'Lalibela Heritage Trip',
        payerName: 'Abebe Bikila',
      );
      final rejectedPayment = Payment(
        id: 'pay12345rejected',
        userId: 'tourist-1',
        amount: 1500,
        status: 'rejected',
        paymentType: 'entrance_fee',
        title: 'Lalibela Heritage Trip',
      );
      final unverifiedCompleted = Payment(
        id: 'pay12345comp',
        userId: 'tourist-1',
        amount: 1500,
        status: 'completed',
        paymentType: 'entrance_fee',
      );

      expect(EntryPermitLetterData.tryFromPayment(pendingPayment), isNull);
      expect(EntryPermitLetterData.tryFromPayment(rejectedPayment), isNull);
      expect(EntryPermitLetterData.tryFromPayment(unverifiedCompleted), isNull);
    });

    test('generates complete official entry verification letter for admin-verified payment', () {
      final verifiedAt = DateTime(2026, 12, 7, 10, 30);
      final verifiedPayment = Payment(
        id: 'ab12cd34ef56',
        userId: 'tourist-42',
        amount: 2400,
        paymentMethod: 'telebirr',
        transactionId: 'TEL-998877',
        status: 'verified',
        paymentType: 'entrance_fee',
        tripId: 'trip-9',
        title: 'Northern Historic Route',
        payerName: 'Hanna Tadesse',
        payerPhone: '+251911223344',
        verifiedBy: 'admin-uid-1',
        verifiedByName: 'Dawit Admin',
        verifiedAt: verifiedAt,
        createdAt: verifiedAt,
      );

      final letter = EntryPermitLetterData.tryFromPayment(
        verifiedPayment,
        authorizedPlaces: ['Lalibela Rock-Hewn Churches', 'Fasil Ghebbi'],
        tripStartDate: DateTime(2026, 12, 7),
        tripEndDate: DateTime(2026, 12, 10),
        now: DateTime(2026, 12, 8),
      );

      expect(letter, isNotNull);
      expect(letter!.permitNumber, 'ETHIO-ENTRY-2026-AB12CD34');
      expect(letter.isCurrentlyValid, isTrue);
      expect(letter.clearanceStatusLabel, 'CLEARED FOR ENTRY');
      expect(letter.bearerName, 'Hanna Tadesse');
      expect(letter.verifiedByLabel, 'Dawit Admin');
      expect(letter.gateQrPayload, 'ab12cd34ef56');

      final plain = letter.toPlainTextLetter();
      expect(plain, contains('OFFICIAL ENTRY VERIFICATION LETTER'));
      expect(plain, contains('ETHIO-ENTRY-2026-AB12CD34'));
      expect(plain, contains('Lalibela Rock-Hewn Churches, Fasil Ghebbi'));
      expect(plain, contains('Dawit Admin'));
      expect(plain, contains('GATE ENTRY TERMS & CONDITIONS:'));
    });

    test('marks scanned or expired permits as no longer valid for entry', () {
      final scannedPayment = Payment(
        id: 'scan1234',
        userId: 'tourist-42',
        amount: 1000,
        status: 'verified_scanned',
        paymentType: 'entrance_fee',
        title: 'Aksum Stelae',
        verifiedAt: DateTime(2026, 12, 7),
      );

      final scannedLetter = EntryPermitLetterData.tryFromPayment(
        scannedPayment,
        now: DateTime(2026, 12, 8),
      );

      expect(scannedLetter, isNotNull);
      expect(scannedLetter!.isScannedAtGate, isTrue);
      expect(scannedLetter.isCurrentlyValid, isFalse);
      expect(scannedLetter.clearanceStatusLabel, 'USED AT ENTRY GATE');

      final expiredPayment = Payment(
        id: 'exp12345',
        userId: 'tourist-42',
        amount: 1000,
        status: 'verified',
        paymentType: 'entrance_fee',
        title: 'Aksum Stelae',
        verifiedAt: DateTime(2026, 11, 1),
      );

      final expiredLetter = EntryPermitLetterData.tryFromPayment(
        expiredPayment,
        tripStartDate: DateTime(2026, 11, 1),
        tripEndDate: DateTime(2026, 11, 3),
        now: DateTime(2026, 12, 7),
      );

      expect(expiredLetter, isNotNull);
      expect(expiredLetter!.isExpiredByDate, isTrue);
      expect(expiredLetter.isCurrentlyValid, isFalse);
      expect(expiredLetter.clearanceStatusLabel, 'EXPIRED PERMIT');
    });

    testWidgets('EntryVerificationLetterDialog renders official clearance letter and terms', (tester) async {
      final verifiedAt = DateTime(2026, 12, 7, 10, 30);
      final payment = Payment(
        id: 'dlg9988aabb',
        userId: 'tourist-42',
        amount: 1800,
        paymentMethod: 'telebirr',
        transactionId: 'TEL-554433',
        status: 'verified',
        paymentType: 'entrance_fee',
        title: 'Lalibela Churches Visit',
        payerName: 'Yonas Bekele',
        verifiedBy: 'admin-1',
        verifiedByName: 'Sara Admin',
        verifiedAt: verifiedAt,
        createdAt: verifiedAt,
      );

      final data = EntryPermitLetterData.tryFromPayment(
        payment,
        authorizedPlaces: ['Bete Giyorgis', 'Bete Medhane Alem'],
        tripStartDate: DateTime(2026, 12, 7),
        tripEndDate: DateTime(2026, 12, 10),
        now: DateTime(2026, 12, 8),
      )!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EntryVerificationLetterDialog(data: data),
          ),
        ),
      );

      expect(find.text('OFFICIAL ENTRY VERIFICATION LETTER'), findsOneWidget);
      expect(find.text('Ref: ETHIO-ENTRY-2026-DLG9988A'), findsOneWidget);
      expect(find.text('CLEARED FOR ENTRY'), findsOneWidget);
      expect(find.text('Yonas Bekele'), findsOneWidget);
      expect(find.text('Bete Giyorgis, Bete Medhane Alem'), findsOneWidget);
      expect(find.text('Copy Letter'), findsOneWidget);
    });
  });
}
