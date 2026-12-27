import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/payment.dart';
import '../theme/ethio_theme.dart';
import 'qr_ticket_modal.dart';
import 'snackbar_helper.dart';

/// Structured official Heritage Site Entry Verification Letter data, derived only
/// from an admin-verified entrance fee payment (`verified`, `verified_scanned`,
/// or `completed_scanned`).
class EntryPermitLetterData {
  final String permitNumber;
  final String issuingAuthority;
  final String subAuthority;
  final DateTime issueDate;
  final DateTime validFrom;
  final DateTime validUntil;
  final String bearerName;
  final String bearerPhone;
  final String bearerUserId;
  final String authorizedScope;
  final List<String> authorizedPlaces;
  final String amountPaidLabel;
  final String paymentMethodLabel;
  final String transactionId;
  final String verifiedByLabel;
  final String? adminNotes;
  final String gateQrPayload;
  final bool isScannedAtGate;
  final bool isExpiredByDate;

  const EntryPermitLetterData({
    required this.permitNumber,
    required this.issuingAuthority,
    required this.subAuthority,
    required this.issueDate,
    required this.validFrom,
    required this.validUntil,
    required this.bearerName,
    required this.bearerPhone,
    required this.bearerUserId,
    required this.authorizedScope,
    required this.authorizedPlaces,
    required this.amountPaidLabel,
    required this.paymentMethodLabel,
    required this.transactionId,
    required this.verifiedByLabel,
    required this.adminNotes,
    required this.gateQrPayload,
    required this.isScannedAtGate,
    required this.isExpiredByDate,
  });

  bool get isCurrentlyValid => !isScannedAtGate && !isExpiredByDate;

  String get clearanceStatusLabel {
    if (isScannedAtGate) return 'USED AT ENTRY GATE';
    if (isExpiredByDate) return 'EXPIRED PERMIT';
    return 'CLEARED FOR ENTRY';
  }

  static String buildPermitNumber({
    required String paymentId,
    DateTime? issuedAt,
  }) =>
      Payment.buildPermitNumber(paymentId: paymentId, issuedAt: issuedAt);

  /// Validates real-world business rules before issuing an entry permit letter:
  /// - Only admin-verified payments (`verified`, `verified_scanned`, `completed_scanned`)
  ///   qualify; pending, rejected, failed, or unverified payments return null.
  static EntryPermitLetterData? tryFromPayment(
    Payment payment, {
    String? touristName,
    String? tripTitle,
    List<String>? authorizedPlaces,
    DateTime? tripStartDate,
    DateTime? tripEndDate,
    DateTime? now,
  }) {
    if (!payment.isAdminCleared) return null;

    final checkNow = now ?? DateTime.now();
    final issuedAt = payment.verifiedAt ?? payment.createdAt ?? checkNow;

    final startDay = tripStartDate != null
        ? DateTime(tripStartDate.year, tripStartDate.month, tripStartDate.day)
        : DateTime(issuedAt.year, issuedAt.month, issuedAt.day);

    final rawEnd = tripEndDate ?? tripStartDate;
    final validUntil = rawEnd != null
        ? DateTime(rawEnd.year, rawEnd.month, rawEnd.day, 23, 59, 59)
        : startDay.add(const Duration(days: 7, hours: 23, minutes: 59, seconds: 59));

    final permitNo = (payment.permitNumber != null && payment.permitNumber!.trim().isNotEmpty)
        ? payment.permitNumber!.trim()
        : buildPermitNumber(paymentId: payment.id, issuedAt: issuedAt);

    final cleanBearer = payment.payerName.trim().isNotEmpty
        ? payment.payerName.trim()
        : ((touristName != null && touristName.trim().isNotEmpty)
            ? touristName.trim()
            : 'Authorized Visitor');

    final scope = (tripTitle != null && tripTitle.trim().isNotEmpty)
        ? tripTitle.trim()
        : (payment.title.trim().isNotEmpty ? payment.title.trim() : 'Ethiopian Heritage Site Entry');

    final places = (authorizedPlaces ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (places.isEmpty) {
      places.add(scope);
    }

    final verifier = (payment.verifiedByName != null && payment.verifiedByName!.trim().isNotEmpty)
        ? payment.verifiedByName!.trim()
        : ((payment.verifiedBy != null && payment.verifiedBy!.trim().isNotEmpty)
            ? 'Admin ID: ${payment.verifiedBy!.trim()}'
            : 'EthioAR Finance Administration');

    return EntryPermitLetterData(
      permitNumber: permitNo,
      issuingAuthority: 'ETHIOAR GUIDE HERITAGE & TOURISM CLEARANCE OFFICE',
      subAuthority: 'Official Site Entry Authorization & Revenue Verification Unit',
      issueDate: issuedAt,
      validFrom: startDay,
      validUntil: validUntil,
      bearerName: cleanBearer,
      bearerPhone: payment.payerPhone.trim(),
      bearerUserId: payment.userId,
      authorizedScope: scope,
      authorizedPlaces: places,
      amountPaidLabel: payment.formattedAmount,
      paymentMethodLabel: payment.formattedMethod,
      transactionId: payment.transactionId.isNotEmpty ? payment.transactionId : payment.id,
      verifiedByLabel: verifier,
      adminNotes: payment.adminNotes,
      gateQrPayload: payment.id,
      isScannedAtGate: payment.isScannedGate,
      isExpiredByDate: checkNow.isAfter(validUntil),
    );
  }

  static String formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final m = months[dt.month - 1];
    final d = dt.day.toString().padLeft(2, '0');
    return '$d $m ${dt.year}';
  }

  static String formatDateTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${formatDate(dt)} at $hh:$mm';
  }

  String toPlainTextLetter() {
    final buffer = StringBuffer()
      ..writeln('============================================================')
      ..writeln(issuingAuthority)
      ..writeln(subAuthority)
      ..writeln('============================================================')
      ..writeln('OFFICIAL ENTRY VERIFICATION LETTER')
      ..writeln('Permit Ref No : $permitNumber')
      ..writeln('Issue Date    : ${formatDateTime(issueDate)}')
      ..writeln('Clearance     : $clearanceStatusLabel')
      ..writeln('Validity      : ${formatDate(validFrom)} to ${formatDate(validUntil)}')
      ..writeln('')
      ..writeln('TO: HERITAGE SITE ENTRY GATE OFFICER / TICKETING AUTHORITY')
      ..writeln('')
      ..writeln('This is to officially certify that the visitor named below has')
      ..writeln('completed full site entrance payment verification through the')
      ..writeln('EthioAR Guide Revenue Administration and is authorized to')
      ..writeln('enter the listed cultural heritage site(s):')
      ..writeln('')
      ..writeln('  Visitor Name      : $bearerName')
      ..writeln(bearerPhone.isNotEmpty ? '  Contact Phone     : $bearerPhone' : '  Account Reference : $bearerUserId')
      ..writeln('  Itinerary / Scope : $authorizedScope')
      ..writeln('  Authorized Sites  : ${authorizedPlaces.join(', ')}')
      ..writeln('  Amount Paid       : $amountPaidLabel ($paymentMethodLabel)')
      ..writeln('  Transaction Ref   : $transactionId')
      ..writeln('  Verified By       : $verifiedByLabel')
      ..writeln('  Gate QR Code ID   : $gateQrPayload');

    if (adminNotes != null && adminNotes!.trim().isNotEmpty) {
      buffer.writeln('  Admin Remark      : ${adminNotes!.trim()}');
    }

    buffer
      ..writeln('')
      ..writeln('GATE ENTRY TERMS & CONDITIONS:')
      ..writeln('1. Valid solely for the named bearer and authorized sites above.')
      ..writeln('2. Present valid photo ID (Passport or National ID) upon request.')
      ..writeln('3. Single-use gate QR scan expires upon admission check-in.')
      ..writeln('4. Subject to heritage site preservation rules and opening hours.')
      ..writeln('============================================================');

    return buffer.toString();
  }
}

class EntryVerificationLetterDialog extends StatelessWidget {
  final EntryPermitLetterData data;

  const EntryVerificationLetterDialog({
    super.key,
    required this.data,
  });

  static Future<void> show(
    BuildContext context, {
    required Payment payment,
    String? touristName,
    String? tripTitle,
    List<String>? authorizedPlaces,
    DateTime? tripStartDate,
    DateTime? tripEndDate,
  }) async {
    final letter = EntryPermitLetterData.tryFromPayment(
      payment,
      touristName: touristName,
      tripTitle: tripTitle,
      authorizedPlaces: authorizedPlaces,
      tripStartDate: tripStartDate,
      tripEndDate: tripEndDate,
    );

    if (letter == null) {
      SnackbarHelper.show(
        context,
        payment.isPending
            ? 'Payment verification is still pending admin review. The official entry letter will be issued once verified.'
            : 'Official entry verification letters can only be generated for admin-verified entrance payments.',
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => EntryVerificationLetterDialog(data: letter),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = data.isCurrentlyValid
        ? EthioColors.forest
        : (data.isScannedAtGate ? Colors.orange.shade800 : Colors.red.shade700);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      backgroundColor: const Color(0xFFFDFBF7),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Official Header Masthead
              Container(
                decoration: const BoxDecoration(
                  color: EthioColors.forest,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                ),
                padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade400.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.amber.shade300, width: 1.5),
                          ),
                          child: const Icon(Icons.verified_user_rounded, color: Colors.amber, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data.issuingAuthority,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                data.subAuthority,
                                style: const TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: 'Close letter',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Ethiopian tri-color accent rule
                    Row(
                      children: [
                        Expanded(child: Container(height: 3, color: const Color(0xFF078930))),
                        Expanded(child: Container(height: 3, color: const Color(0xFFFCDD09))),
                        Expanded(child: Container(height: 3, color: const Color(0xFFDA121A))),
                      ],
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title & Status Seal
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'OFFICIAL ENTRY VERIFICATION LETTER',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                  color: EthioColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                'Ref: ${data.permitNumber}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.teal.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            data.clearanceStatusLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 22),

                    const Text(
                      'TO: HERITAGE SITE ENTRY GATE OFFICER / TICKETING AUTHORITY',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: EthioColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'This official letter certifies that ${data.bearerName} has completed full entrance fee payment verification through the EthioAR Guide Administration and is granted entry clearance for the attraction(s) specified below.',
                      style: const TextStyle(
                        fontSize: 12.8,
                        height: 1.45,
                        color: EthioColors.charcoal,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Verification Ledger Table
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        children: [
                          _infoRow('Authorized Visitor', data.bearerName),
                          if (data.bearerPhone.isNotEmpty)
                            _infoRow('Contact Phone', data.bearerPhone),
                          _infoRow('Authorized Scope', data.authorizedScope),
                          _infoRow('Authorized Sites', data.authorizedPlaces.join(', ')),
                          _infoRow(
                            'Validity Period',
                            '${EntryPermitLetterData.formatDate(data.validFrom)} – ${EntryPermitLetterData.formatDate(data.validUntil)}',
                          ),
                          _infoRow('Entrance Fee Paid', '${data.amountPaidLabel} (${data.paymentMethodLabel})'),
                          _infoRow('Transaction ID', data.transactionId),
                          _infoRow('Verified By', data.verifiedByLabel),
                          _infoRow(
                            'Verified On',
                            EntryPermitLetterData.formatDateTime(data.issueDate),
                            isLast: data.adminNotes == null || data.adminNotes!.trim().isEmpty,
                          ),
                          if (data.adminNotes != null && data.adminNotes!.trim().isNotEmpty)
                            _infoRow('Admin Remark', data.adminNotes!.trim(), isLast: true),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Gate QR Verification Block + Digital Seal
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.teal.shade200),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.teal.shade200),
                                ),
                                child: Opacity(
                                  opacity: data.isCurrentlyValid ? 1.0 : 0.35,
                                  child: QrImageView(
                                    data: EthioQr.ticketPayload(
                                      data.gateQrPayload,
                                      kind: 'PAY',
                                    ),
                                    version: QrVersions.auto,
                                    size: 74,
                                    backgroundColor: Colors.white,
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: Colors.black,
                                    ),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape: QrDataModuleShape.square,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                              if (!data.isCurrentlyValid)
                                Transform.rotate(
                                  angle: -0.25,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade700.withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      data.isScannedAtGate ? 'USED' : 'EXPIRED',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.shield_rounded, size: 16, color: statusColor),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        'DIGITAL GATE CLEARANCE SEAL',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                          color: statusColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  data.isCurrentlyValid
                                      ? 'Present this letter & QR code to the heritage site gate officer for fast digital verification.'
                                      : data.isScannedAtGate
                                          ? 'This entry clearance has already been scanned at the gate and cannot be reused.'
                                          : 'The authorized travel window for this entry letter has expired.',
                                  style: const TextStyle(fontSize: 11.5, height: 1.35, color: EthioColors.charcoal),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Gate ID: ${data.gateQrPayload}',
                                  style: const TextStyle(fontSize: 10.5, color: EthioColors.muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Business Rule Terms
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ENTRY RULES & COMPLIANCE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: EthioColors.charcoal,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '1. Non-transferable; valid only for the named bearer & listed sites.\n'
                            '2. Valid photo ID (Passport / National ID) may be inspected at the gate.\n'
                            '3. Single gate scan invalidates reuse once admission is checked in.',
                            style: TextStyle(fontSize: 11, height: 1.4, color: EthioColors.charcoal),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Bottom Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: data.toPlainTextLetter()));
                              if (!context.mounted) return;
                              SnackbarHelper.show(
                                context,
                                'Official verification letter copied to clipboard',
                              );
                            },
                            icon: const Icon(Icons.copy_all_rounded, size: 18),
                            label: const Text('Copy Letter'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: EthioColors.forest,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('Done'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: EthioColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: EthioColors.charcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
