import 'package:cloud_firestore/cloud_firestore.dart';

class Payment {
  final String id;
  final String userId;
  final String bookingId;
  final String providerId;
  final double amount;
  final String paymentMethod; // 'chapa', 'cbe_birr', 'card'
  final String transactionId;
  final String status; // 'completed', 'pending', 'verified', 'rejected', 'failed'
  final String receiptUrl;
  final String paymentType; // 'entrance_fee', 'provider_service', 'tour_guide'
  final String tripId;
  final String landmarkId;
  final String title;
  final String payerName;
  final String payerPhone;
  final String? verifiedBy;
  final String? verifiedByName;
  final DateTime? verifiedAt;
  final String? adminNotes;
  final String? permitNumber;
  final DateTime? createdAt;

  Payment({
    required this.id,
    this.userId = '',
    this.bookingId = '',
    this.providerId = '',
    this.amount = 0.0,
    this.paymentMethod = 'chapa',
    this.transactionId = '',
    this.status = 'completed',
    this.receiptUrl = '',
    this.paymentType = 'provider_service',
    this.tripId = '',
    this.landmarkId = '',
    this.title = '',
    this.payerName = '',
    this.payerPhone = '',
    this.verifiedBy,
    this.verifiedByName,
    this.verifiedAt,
    this.adminNotes,
    this.permitNumber,
    this.createdAt,
  });

  // Backward compatibility getter
  String get reservationId => bookingId;

  bool get isPending => status == 'pending';
  bool get isVerified => status == 'verified' || status == 'completed';
  bool get isScannedGate =>
      status == 'verified_scanned' || status == 'completed_scanned';
  bool get isAdminCleared => status == 'verified' || isScannedGate;
  bool get isRejected => status == 'rejected';
  bool get isEntranceFee => paymentType == 'entrance_fee';

  /// Generates a deterministic official heritage entry permit number such as
  /// `ETHIO-ENTRY-2026-AB12CD34`.
  static String buildPermitNumber({
    required String paymentId,
    DateTime? issuedAt,
  }) {
    final year = (issuedAt ?? DateTime.now()).year;
    final cleaned = paymentId
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    final suffix = cleaned.isEmpty
        ? '00000000'
        : cleaned.substring(0, cleaned.length > 8 ? 8 : cleaned.length).padRight(8, '0');
    return 'ETHIO-ENTRY-$year-$suffix';
  }

  factory Payment.fromMap(String id, Map<String, dynamic> map) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    return Payment(
      id: id,
      userId: map['userId'] as String? ?? '',
      bookingId: (map['bookingId'] ?? map['reservationId']) as String? ?? '',
      providerId: map['providerId'] as String? ?? '',
      amount: ((map['amount'] ?? 0) as num).toDouble(),
      paymentMethod: map['paymentMethod'] as String? ?? 'chapa',
      transactionId: map['transactionId'] as String? ?? '',
      status: map['status'] as String? ?? 'completed',
      receiptUrl: map['receiptUrl'] as String? ?? '',
      paymentType: map['paymentType'] as String? ?? (map['tripId'] != null && (map['tripId'] as String).isNotEmpty ? 'entrance_fee' : 'provider_service'),
      tripId: map['tripId'] as String? ?? '',
      landmarkId: map['landmarkId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      payerName: map['payerName'] as String? ?? '',
      payerPhone: map['payerPhone'] as String? ?? '',
      verifiedBy: map['verifiedBy'] as String?,
      verifiedByName: map['verifiedByName'] as String?,
      verifiedAt: parseDate(map['verifiedAt']),
      adminNotes: map['adminNotes'] as String?,
      permitNumber: map['permitNumber'] as String?,
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'bookingId': bookingId,
      'reservationId': bookingId,
      'providerId': providerId,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
      'status': status,
      'receiptUrl': receiptUrl,
      'paymentType': paymentType,
      'tripId': tripId,
      'landmarkId': landmarkId,
      'title': title,
      'payerName': payerName,
      'payerPhone': payerPhone,
      'verifiedBy': verifiedBy,
      if (verifiedByName != null) 'verifiedByName': verifiedByName,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'adminNotes': adminNotes,
      if (permitNumber != null) 'permitNumber': permitNumber,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Payment copyWith({
    String? status,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? adminNotes,
    String? receiptUrl,
  }) {
    return Payment(
      id: id,
      userId: userId,
      bookingId: bookingId,
      providerId: providerId,
      amount: amount,
      paymentMethod: paymentMethod,
      transactionId: transactionId,
      status: status ?? this.status,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      paymentType: paymentType,
      tripId: tripId,
      landmarkId: landmarkId,
      title: title,
      payerName: payerName,
      payerPhone: payerPhone,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      adminNotes: adminNotes ?? this.adminNotes,
      createdAt: createdAt,
    );
  }

  String get formattedMethod {
    switch (paymentMethod.toLowerCase()) {
      case 'chapa':
        return 'Chapa';
      case 'daraja_mpesa':
      case 'mpesa':
      case 'daraja':
        return 'Safaricom M-Pesa';
      case 'telebirr':
        return 'Telebirr';
      case 'cbe_birr':
      case 'cbebirr':
        return 'CBE Birr';
      case 'card':
        return 'Card Payment';
      case 'bank':
        return 'Bank Transfer';
      default:
        return paymentMethod.toUpperCase();
    }
  }

  String get formattedAmount => '${amount.toStringAsFixed(2)} ETB';
}

