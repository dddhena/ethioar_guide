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
  final String message;

  ChapaVerifyResult({
    required this.success,
    required this.status,
    required this.message,
    this.amount,
    this.currency,
  });
}

/// Chapa (chapa.co) payment gateway integration.
/// Docs: https://developer.chapa.co — initialize a transaction to get a
/// hosted checkout URL, then verify the tx_ref after the customer pays.
class ChapaService {
  String get _baseUrl => ApiConfig.chapaBaseUrl;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer ${ApiConfig.chapaSecretKey}',
        'Content-Type': 'application/json',
      };

  /// Generates a unique Chapa transaction reference.
  static String generateTxRef([String prefix = 'ETHIOAR']) {
    final random = Random().nextInt(900000) + 100000;
    return '$prefix-${DateTime.now().millisecondsSinceEpoch}-$random';
  }

  /// Initializes a hosted checkout transaction.
  /// Returns a [ChapaInitResult] containing the checkout URL to open.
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
            'Chapa is not configured. Add your Chapa secret key in System Configuration.',
      );
    }

    try {
      final payload = <String, dynamic>{
        'amount': amount.toStringAsFixed(2),
        'currency': 'ETB',
        'email': email.trim().isNotEmpty ? email.trim() : 'guest@ethioar.guide',
        'first_name': firstName.trim().isNotEmpty ? firstName.trim() : 'Guest',
        'tx_ref': txRef,
        'callback_url':
            (callbackUrl != null && callbackUrl.isNotEmpty)
                ? callbackUrl
                : ApiConfig.chapaDefaultCallbackUrl,
        'return_url':
            (returnUrl != null && returnUrl.isNotEmpty)
                ? returnUrl
                : ApiConfig.chapaDefaultReturnUrl,
        'customization': {
          'title': title,
          'description': description ?? title,
        },
      };
      if (lastName != null && lastName.trim().isNotEmpty) {
        payload['last_name'] = lastName.trim();
      }
      if (phone != null && phone.trim().isNotEmpty) {
        payload['phone_number'] = phone.trim();
      }

      final response = await http
          .post(
            Uri.parse('$_baseUrl/transaction/initialize'),
            headers: _headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);
      final status = body['status']?.toString() ?? '';
      final data = body['data'] is Map ? body['data'] as Map : null;

      if (response.statusCode == 200 &&
          (status == 'success' || status == 'pending') &&
          data != null &&
          data['checkout_url'] != null) {
        return ChapaInitResult(
          success: true,
          checkoutUrl: data['checkout_url'].toString(),
          txRef: (data['tx_ref'] ?? txRef).toString(),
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

  /// Verifies a transaction by its tx_ref after checkout completes.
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
            Uri.parse('$_baseUrl/transaction/verify/$txRef'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);
      final data = body['data'] is Map ? body['data'] as Map : null;
      final charge =
          data != null && data['charge'] is Map ? data['charge'] as Map : null;
      final txStatus =
          (charge?['status'] ?? data?['status'] ?? '').toString().toLowerCase();

      final paid = txStatus == 'success';
      return ChapaVerifyResult(
        success: paid,
        status: txStatus.isEmpty ? 'unknown' : txStatus,
        amount: double.tryParse((charge?['amount'] ?? data?['amount'])?.toString() ?? ''),
        currency: (charge?['currency'] ?? data?['currency'])?.toString(),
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

  /// Tests the configured secret key against Chapa's banks endpoint.
  Future<Map<String, dynamic>> testConnection() async {
    if (!ApiConfig.hasChapaKeys) {
      return {
        'success': false,
        'message': 'Please enter your Chapa secret key (CHASECK_...) first.',
      };
    }
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/banks'), headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message':
              'Chapa connected successfully (${ApiConfig.isChapaSandbox ? "Test keys" : "Live keys"}).',
        };
      }
      String detail = '';
      try {
        detail = jsonDecode(response.body)['message']?.toString() ?? '';
      } catch (_) {}
      return {
        'success': false,
        'message': 'Chapa rejected the key (${response.statusCode})${detail.isNotEmpty ? ': $detail' : ''}',
      };
    } catch (e) {
      return {'success': false, 'message': 'Could not reach Chapa: $e'};
    }
  }
}
