import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ChapaInitResult {
  final bool success;
  final String? checkoutUrl;
  final String txRef;
  final String message;
  final bool isSandboxSimulation;

  ChapaInitResult({
    required this.success,
    required this.txRef,
    required this.message,
    this.checkoutUrl,
    this.isSandboxSimulation = false,
  });
}

class ChapaVerifyResult {
  final bool success;
  final String status; // 'success', 'pending', 'failed'
  final double? amount;
  final String? currency;
  final String? chapaReference;
  final String message;

  ChapaVerifyResult({
    required this.success,
    required this.status,
    required this.message,
    this.amount,
    this.currency,
    this.chapaReference,
  });
}

class ChapaRefundResult {
  final bool success;
  final String status; // e.g. 'PENDING', 'SUCCESS', 'FAILED'
  final String? refundReference;
  final String message;

  ChapaRefundResult({
    required this.success,
    required this.status,
    required this.message,
    this.refundReference,
  });
}

/// Chapa payment gateway integration — API v2 (api.chapa.global).
/// Docs: https://docs.chapa.global/docs/v2
/// Flow: POST /v2/payments/hosted -> checkout_url -> customer pays ->
/// GET /v2/payments/{merchant_reference}/verify confirms the payment.
///
/// Keys: private key (CHAPA_TEST_PRIV_... / CHAPA_LIVE_PRIV_...) goes in the
/// secret-key field; public key (CHAPA_TEST_PUB_...) is stored for reference.
/// Legacy v1 keys (CHASECK_/CHAPUB_) are NOT compatible with this service.
class ChapaService {
  String get _baseUrl => ApiConfig.chapaBaseUrl;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer ${ApiConfig.chapaSecretKey}',
        'Content-Type': 'application/json',
      };

  /// Generates a unique merchant reference (max 20 chars, Chapa v2 limit).
  /// Format: PREFIX-XXXXXX-RAND  e.g. BOOK-A1B2C3-9X4K
  static String generateTxRef([String prefix = 'ETHIOAR']) {
    final cleanPrefix =
        prefix.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final shortPrefix =
        cleanPrefix.length > 4 ? cleanPrefix.substring(0, 4) : cleanPrefix;
    final ms = DateTime.now().millisecondsSinceEpoch;
    final stamp = ms.toRadixString(36).toUpperCase();
    final shortStamp =
        stamp.length > 6 ? stamp.substring(stamp.length - 6) : stamp;
    final random = Random().nextInt(9000) + 1000;
    return '$shortPrefix-$shortStamp-$random';
  }

  /// Initializes a hosted checkout session (POST /v2/payments/hosted).
  /// [amount] is in major units (ETB); the API expects integer cents.
  Future<ChapaInitResult> initializeTransaction({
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
    if (!ApiConfig.hasChapaKeys) {
      return ChapaInitResult(
        success: false,
        txRef: txRef,
        message:
            'Chapa is not configured. Add your Chapa private key in System Configuration.',
      );
    }

    try {
      final payload = <String, dynamic>{
        'amount': (amount * 100).round(), // v2 expects integer cents
        'currency': 'ETB',
        'merchant_reference': txRef,
        'customer': {
          'first_name': firstName.trim().isNotEmpty ? firstName.trim() : 'Guest',
          'email':
              email.trim().isNotEmpty ? email.trim() : 'guest@ethioar.guide',
          if (lastName != null && lastName.trim().isNotEmpty)
            'last_name': lastName.trim(),
          if (phone != null && phone.trim().isNotEmpty)
            'phone_number': phone.trim(),
        },
        'return_url':
            (returnUrl != null && returnUrl.isNotEmpty)
                ? returnUrl
                : ApiConfig.chapaDefaultReturnUrl,
        'customization': {
          'title': title,
          'description': description ?? title,
        },
      };
      if (callbackUrl != null && callbackUrl.isNotEmpty) {
        payload['callback_url'] = callbackUrl;
      }

      final response = await http
          .post(
            Uri.parse('$_baseUrl/payments/hosted'),
            headers: {
              ..._headers,
              'Idempotency-Key': txRef,
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);
      final status = body['status']?.toString() ?? '';
      final data = body['data'] is Map ? body['data'] as Map : null;

      if (response.statusCode == 200 &&
          status == 'success' &&
          data != null &&
          data['checkout_url'] != null) {
        return ChapaInitResult(
          success: true,
          checkoutUrl: data['checkout_url'].toString(),
          txRef: (data['merchant_reference'] ?? txRef).toString(),
          message: body['message']?.toString() ?? 'Checkout initialized.',
        );
      }

      return ChapaInitResult(
        success: false,
        txRef: txRef,
        message: body['message']?.toString() ??
            'Chapa initialize failed (${response.statusCode}).',
      );
    } catch (e) {
      return ChapaInitResult(
        success: false,
        txRef: txRef,
        message: 'Could not reach Chapa: $e',
      );
    }
  }

  /// Verifies a payment by merchant_reference after checkout completes.
  /// GET /v2/payments/{reference}/verify — paid when data.status == 'SUCCESS'.
  Future<ChapaVerifyResult> verifyTransaction(String txRef) async {
    if (!ApiConfig.hasChapaKeys) {
      return ChapaVerifyResult(
        success: false,
        status: 'unknown',
        message: 'Chapa is not configured.',
      );
    }

    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/payments/$txRef/verify'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);
      final data = body['data'] is Map ? body['data'] as Map : null;
      final txStatus = (data?['status'] ?? '').toString().toLowerCase();
      final paid = txStatus == 'success';

      // v2 amounts are integer cents
      final rawAmount = data?['amount'];
      final cents = rawAmount is num
          ? rawAmount.toDouble()
          : double.tryParse(rawAmount?.toString() ?? '');

      return ChapaVerifyResult(
        success: paid,
        status: txStatus.isEmpty ? 'unknown' : txStatus,
        amount: cents != null ? cents / 100 : null,
        currency: data?['currency']?.toString(),
        chapaReference: data?['chapa_reference']?.toString(),
        message: paid
            ? 'Payment verified successfully.'
            : 'Transaction status: ${txStatus.isEmpty ? 'unknown' : txStatus}',
      );
    } catch (e) {
      return ChapaVerifyResult(
        success: false,
        status: 'unknown',
        message: 'Verification failed: $e',
      );
    }
  }

  /// Creates a refund for a successfully completed payment.
  /// POST /v2/refunds — [paymentReference] accepts the Chapa reference or the
  /// merchant reference; [amount] is in major units (ETB), omit for a full
  /// refund. Docs: https://docs.chapa.global/docs/v2/refunds/refunds
  Future<ChapaRefundResult> refundPayment({
    required String paymentReference,
    double? amount,
    String? reason,
    String? merchantReference,
  }) async {
    if (!ApiConfig.hasChapaKeys) {
      return ChapaRefundResult(
        success: false,
        status: 'unconfigured',
        message: 'Chapa is not configured.',
      );
    }
    final ref = (merchantReference != null && merchantReference.isNotEmpty)
        ? merchantReference
        : generateTxRef('RFND');
    try {
      final payload = <String, dynamic>{
        'payment_reference': paymentReference,
        'merchant_reference': ref,
        if (amount != null) 'amount': (amount * 100).round(),
        if (reason != null && reason.trim().isNotEmpty)
          'reason': reason.trim(),
      };

      final response = await http
          .post(
            Uri.parse('$_baseUrl/refunds'),
            headers: {
              ..._headers,
              'Idempotency-Key': ref,
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);
      final data = body['data'] is Map ? body['data'] as Map : null;
      final refundStatus =
          (data?['status'] ?? body['status'] ?? '').toString();

      if (response.statusCode == 200 &&
          body['status']?.toString() == 'success' &&
          data != null) {
        return ChapaRefundResult(
          success: true,
          status: refundStatus.isEmpty ? 'PENDING' : refundStatus,
          refundReference: (data['chapa_reference'] ?? data['reference'])
              ?.toString(),
          message: body['message']?.toString() ?? 'Refund submitted.',
        );
      }

      return ChapaRefundResult(
        success: false,
        status: refundStatus.isEmpty ? 'error' : refundStatus,
        message: body['message']?.toString() ??
            'Chapa refund failed (${response.statusCode}).',
      );
    } catch (e) {
      return ChapaRefundResult(
        success: false,
        status: 'error',
        message: 'Refund request failed: $e',
      );
    }
  }

  /// Tests the configured private key via GET /v2/payments/methods.
  Future<Map<String, dynamic>> testConnection() async {
    if (!ApiConfig.hasChapaKeys) {
      return {
        'success': false,
        'message':
            'Please enter your Chapa private key (CHAPA_TEST_PRIV_...) first.',
      };
    }
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/payments/methods'), headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final methods = jsonDecode(response.body)['data'];
        final count = methods is List ? methods.length : 0;
        return {
          'success': true,
          'message':
              'Chapa connected successfully — $count payment method(s) enabled (${ApiConfig.isChapaSandbox ? "Test keys" : "Live keys"}).',
        };
      }
      String detail = '';
      try {
        detail = jsonDecode(response.body)['message']?.toString() ?? '';
      } catch (_) {}
      return {
        'success': false,
        'message':
            'Chapa rejected the key (${response.statusCode})${detail.isNotEmpty ? ': $detail' : ''}',
      };
    } catch (e) {
      return {'success': false, 'message': 'Could not reach Chapa: $e'};
    }
  }
}
