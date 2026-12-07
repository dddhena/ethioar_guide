import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final String touristId;
  final String guideId;
  final String tourId;
  final DateTime bookingDate;
  final DateTime tourDate;
  final int numberOfParticipants;
  final double totalAmount;
  final String status; // pending / awaiting_payment / confirmed / completed / cancelled
  final DateTime? createdAt;
  final String touristName;
  final String touristEmail;
  final String touristPhone;
  final String guideName;
  final String tourName;
  final String notes;
  final double? tourDurationHours;

  // Payment & Single-Use QR Pass lifecycle
  final String paymentStatus; // unpaid / awaiting_payment / paid
  final String paymentMethod;
  final String paymentTransactionId;
  final String qrCodeToken;
  final bool qrUsed;
  final DateTime? qrScannedAt;
  final double? ratingGiven;

  Booking({
    required this.id,
    required this.touristId,
    required this.guideId,
    required this.tourId,
    required this.bookingDate,
    required this.tourDate,
    this.numberOfParticipants = 1,
    this.totalAmount = 0,
    this.status = 'pending',
    this.createdAt,
    this.touristName = '',
    this.touristEmail = '',
    this.touristPhone = '',
    this.guideName = '',
    this.tourName = '',
    this.notes = '',
    this.tourDurationHours,
    this.paymentStatus = 'unpaid',
    this.paymentMethod = '',
    this.paymentTransactionId = '',
    this.qrCodeToken = '',
    this.qrUsed = false,
    this.qrScannedAt,
    this.ratingGiven,
  });

  bool get isPending => status == 'pending';
  bool get isAwaitingPayment =>
      status == 'awaiting_payment' || (status == 'confirmed' && paymentStatus == 'awaiting_payment');
  bool get isConfirmed => status == 'confirmed';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isUpcoming => status == 'upcoming';
  bool get isPaid => paymentStatus == 'paid';
  bool get hasReview => ratingGiven != null;
  bool get hasActiveQrPass => isPaid && !qrUsed && !isCompleted && !isCancelled && qrCodeToken.isNotEmpty;
  String get effectiveQrToken => qrCodeToken.isNotEmpty ? qrCodeToken : 'ETHIOAR-TOUR-$id';

  String get formattedTotal => '${totalAmount.toStringAsFixed(0)} ETB';

  String get formattedTourDate =>
      '${tourDate.day}/${tourDate.month}/${tourDate.year}';

  String get formattedTourTime {
    final hour = tourDate.hour.toString().padLeft(2, '0');
    final minute = tourDate.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  factory Booking.fromMap(String id, Map<String, dynamic> map) {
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

    return Booking(
      id: id,
      touristId: map['touristId'] as String? ?? '',
      guideId: map['guideId'] as String? ?? '',
      tourId: map['tourId'] as String? ?? '',
      bookingDate: parse(map['bookingDate']),
      tourDate: parse(map['tourDate']),
      numberOfParticipants: ((map['numberOfParticipants'] ?? 1) as num).toInt(),
      totalAmount: (map['totalAmount'] ?? 0).toDouble(),
      status: map['status'] as String? ?? 'pending',
      createdAt: parseNullable(map['createdAt']),
      touristName: map['touristName'] as String? ?? '',
      touristEmail: map['touristEmail'] as String? ?? '',
      touristPhone: map['touristPhone'] as String? ?? '',
      guideName: map['guideName'] as String? ?? '',
      tourName: map['tourName'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      tourDurationHours: (map['tourDurationHours'] as num?)?.toDouble(),
      paymentStatus: map['paymentStatus'] as String? ?? 'unpaid',
      paymentMethod: map['paymentMethod'] as String? ?? '',
      paymentTransactionId: map['paymentTransactionId'] as String? ?? '',
      qrCodeToken: map['qrCodeToken'] as String? ?? '',
      qrUsed: map['qrUsed'] == true,
      qrScannedAt: parseNullable(map['qrScannedAt']),
      ratingGiven: (map['ratingGiven'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'touristId': touristId,
      'guideId': guideId,
      'tourId': tourId,
      'bookingDate': Timestamp.fromDate(bookingDate),
      'tourDate': Timestamp.fromDate(tourDate),
      'numberOfParticipants': numberOfParticipants,
      'totalAmount': totalAmount,
      'status': status,
      'touristName': touristName,
      'touristEmail': touristEmail,
      'touristPhone': touristPhone,
      'guideName': guideName,
      'tourName': tourName,
      'notes': notes,
      'tourDurationHours': tourDurationHours,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'paymentTransactionId': paymentTransactionId,
      'qrCodeToken': qrCodeToken,
      'qrUsed': qrUsed,
      'qrScannedAt': qrScannedAt != null ? Timestamp.fromDate(qrScannedAt!) : null,
      'ratingGiven': ?ratingGiven,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Booking copyWith({
    String? id,
    String? touristId,
    String? guideId,
    String? tourId,
    DateTime? bookingDate,
    DateTime? tourDate,
    int? numberOfParticipants,
    double? totalAmount,
    String? status,
    DateTime? createdAt,
    String? touristName,
    String? touristEmail,
    String? touristPhone,
    String? guideName,
    String? tourName,
    String? notes,
    double? tourDurationHours,
    String? paymentStatus,
    String? paymentMethod,
    String? paymentTransactionId,
    String? qrCodeToken,
    bool? qrUsed,
    DateTime? qrScannedAt,
    double? ratingGiven,
  }) {
    return Booking(
      id: id ?? this.id,
      touristId: touristId ?? this.touristId,
      guideId: guideId ?? this.guideId,
      tourId: tourId ?? this.tourId,
      bookingDate: bookingDate ?? this.bookingDate,
      tourDate: tourDate ?? this.tourDate,
      numberOfParticipants: numberOfParticipants ?? this.numberOfParticipants,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      touristName: touristName ?? this.touristName,
      touristEmail: touristEmail ?? this.touristEmail,
      touristPhone: touristPhone ?? this.touristPhone,
      guideName: guideName ?? this.guideName,
      tourName: tourName ?? this.tourName,
      notes: notes ?? this.notes,
      tourDurationHours: tourDurationHours ?? this.tourDurationHours,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentTransactionId: paymentTransactionId ?? this.paymentTransactionId,
      qrCodeToken: qrCodeToken ?? this.qrCodeToken,
      qrUsed: qrUsed ?? this.qrUsed,
      qrScannedAt: qrScannedAt ?? this.qrScannedAt,
      ratingGiven: ratingGiven ?? this.ratingGiven,
    );
  }
}
