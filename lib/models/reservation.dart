import 'package:cloud_firestore/cloud_firestore.dart';

class Reservation {
  final String id; // reservationId
  final String touristId;
  final String providerId;
  final String serviceId;
  final String serviceType;
  final DateTime checkInDate;
  final DateTime? checkOutDate;
  final int numberOfGuests;
  final double totalAmount;
  final String status; // 'pending', 'awaiting_payment', 'confirmed', 'completed', 'declined', 'cancelled'
  final String paymentStatus; // 'unpaid', 'paid', 'refunded'
  final String paymentMethod;
  final String paymentTransactionId;
  final String qrCodeToken;
  final bool qrUsed;
  final DateTime? qrScannedAt;
  final DateTime? createdAt;
  final String paymentId; // reference to Payment document
  // Optional UI / review fields
  final String serviceName;
  final String providerName;
  final String touristName;
  final String touristPhone;
  final String touristEmail;
  final String specialRequests;
  final double? ratingGiven;
  final String? reviewText;

  Reservation({
    required this.id,
    required this.touristId,
    required this.providerId,
    required this.serviceId,
    required this.serviceType,
    required this.checkInDate,
    this.checkOutDate,
    this.numberOfGuests = 1,
    this.totalAmount = 0.0,
    this.status = 'pending',
    this.paymentStatus = 'unpaid',
    this.paymentMethod = '',
    this.paymentTransactionId = '',
    this.qrCodeToken = '',
    this.qrUsed = false,
    this.qrScannedAt,
    this.createdAt,
    this.paymentId = '',
    this.serviceName = '',
    this.providerName = '',
    this.touristName = '',
    this.touristPhone = '',
    this.touristEmail = '',
    this.specialRequests = '',
    this.ratingGiven,
    this.reviewText,
  });

  factory Reservation.fromMap(String id, Map<String, dynamic> map) {
    DateTime parse(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    DateTime? parseNullable(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    final status = (map['status'] as String?) ?? 'pending';
    final paymentId = map['paymentId'] as String? ?? '';
    final rawPayStatus = map['paymentStatus'] as String?;
    // Backward compatibility: legacy paid/confirmed reservations with paymentId are paid.
    final resolvedPayStatus = rawPayStatus != null && rawPayStatus.isNotEmpty
        ? rawPayStatus
        : (paymentId.isNotEmpty || status == 'confirmed' || status == 'completed')
            ? 'paid'
            : 'unpaid';

    return Reservation(
      id: id,
      touristId: map['touristId'] as String? ?? '',
      providerId: map['providerId'] as String? ?? '',
      serviceId: map['serviceId'] as String? ?? '',
      serviceType: map['serviceType'] as String? ?? '',
      checkInDate: parse(map['checkInDate']),
      checkOutDate: map['checkOutDate'] != null ? parse(map['checkOutDate']) : null,
      numberOfGuests: (map['numberOfGuests'] ?? 1) as int,
      totalAmount: (map['totalAmount'] ?? 0.0).toDouble(),
      status: status,
      paymentStatus: resolvedPayStatus,
      paymentMethod: map['paymentMethod'] as String? ?? '',
      paymentTransactionId: map['paymentTransactionId'] as String? ?? '',
      qrCodeToken: map['qrCodeToken'] as String? ?? '',
      qrUsed: map['qrUsed'] as bool? ?? (status == 'completed'),
      qrScannedAt: parseNullable(map['qrScannedAt']),
      createdAt: map['createdAt'] != null ? parse(map['createdAt']) : null,
      paymentId: paymentId,
      // optional UI / review fields
      serviceName: (map['serviceName'] as String?) ?? '',
      providerName: (map['providerName'] as String?) ?? '',
      touristName: (map['touristName'] as String?) ?? '',
      touristPhone: (map['touristPhone'] as String?) ?? '',
      touristEmail: (map['touristEmail'] as String?) ?? '',
      specialRequests: (map['specialRequests'] as String?) ?? '',
      ratingGiven: map['ratingGiven'] != null ? (map['ratingGiven'] as num).toDouble() : null,
      reviewText: map['reviewText'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'touristId': touristId,
      'providerId': providerId,
      'serviceId': serviceId,
      'serviceType': serviceType,
      'checkInDate': Timestamp.fromDate(checkInDate),
      'checkOutDate': checkOutDate != null ? Timestamp.fromDate(checkOutDate!) : null,
      'numberOfGuests': numberOfGuests,
      'totalAmount': totalAmount,
      'status': status,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'paymentTransactionId': paymentTransactionId,
      'qrCodeToken': qrCodeToken,
      'qrUsed': qrUsed,
      if (qrScannedAt != null) 'qrScannedAt': Timestamp.fromDate(qrScannedAt!),
      'paymentId': paymentId,
      // optional UI / review fields
      'serviceName': serviceName,
      'providerName': providerName,
      'touristName': touristName,
      'touristPhone': touristPhone,
      'touristEmail': touristEmail,
      'specialRequests': specialRequests,
      if (ratingGiven != null) 'ratingGiven': ratingGiven,
      if (reviewText != null) 'reviewText': reviewText,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Reservation copyWith({
    String? id,
    String? status,
    String? paymentStatus,
    String? paymentMethod,
    String? paymentTransactionId,
    String? qrCodeToken,
    bool? qrUsed,
    DateTime? qrScannedAt,
    String? paymentId,
    double? ratingGiven,
    String? reviewText,
  }) {
    return Reservation(
      id: id ?? this.id,
      touristId: touristId,
      providerId: providerId,
      serviceId: serviceId,
      serviceType: serviceType,
      checkInDate: checkInDate,
      checkOutDate: checkOutDate,
      numberOfGuests: numberOfGuests,
      totalAmount: totalAmount,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentTransactionId: paymentTransactionId ?? this.paymentTransactionId,
      qrCodeToken: qrCodeToken ?? this.qrCodeToken,
      qrUsed: qrUsed ?? this.qrUsed,
      qrScannedAt: qrScannedAt ?? this.qrScannedAt,
      createdAt: createdAt,
      paymentId: paymentId ?? this.paymentId,
      serviceName: serviceName,
      providerName: providerName,
      touristName: touristName,
      touristPhone: touristPhone,
      touristEmail: touristEmail,
      specialRequests: specialRequests,
      ratingGiven: ratingGiven ?? this.ratingGiven,
      reviewText: reviewText ?? this.reviewText,
    );
  }

  // UI helper getters
  String get formattedDates {
    final checkIn = '${checkInDate.day}/${checkInDate.month}/${checkInDate.year}';
    if (checkOutDate != null) {
      final checkOut = '${checkOutDate!.day}/${checkOutDate!.month}/${checkOutDate!.year}';
      return '$checkIn - $checkOut';
    }
    return checkIn;
  }

  String get formattedTotal {
    return '${totalAmount.toStringAsFixed(0)} ETB';
  }

  String get effectiveQrToken =>
      qrCodeToken.isNotEmpty ? qrCodeToken : 'ETHIOAR-RES-$id';

  bool get isPending => status == 'pending';
  bool get isAwaitingPayment => status == 'awaiting_payment';
  bool get isConfirmed => status == 'confirmed';
  bool get isCompleted => status == 'completed';
  bool get isDeclined => status == 'declined';
  bool get isCancelled => status == 'cancelled';
  bool get isPaid => paymentStatus == 'paid';
  bool get isRefunded => paymentStatus == 'refunded';
  bool get hasReview => ratingGiven != null;
}
