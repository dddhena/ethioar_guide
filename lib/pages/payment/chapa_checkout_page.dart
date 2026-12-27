import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../config/api_config.dart';
import '../../theme/ethio_theme.dart';

/// In-app WebView hosting the Chapa secure checkout page.
/// Pops with `true` when the customer is redirected back to the return URL,
/// `false` if closed early. The caller must still verify the transaction
/// via [ChapaService.verifyTransaction] before confirming payment.
class ChapaCheckoutPage extends StatefulWidget {
  final String checkoutUrl;
  final String? returnUrl;
  final String? callbackUrl;

  const ChapaCheckoutPage({
    super.key,
    required this.checkoutUrl,
    this.returnUrl,
    this.callbackUrl,
  });

  @override
  State<ChapaCheckoutPage> createState() => _ChapaCheckoutPageState();
}

class _ChapaCheckoutPageState extends State<ChapaCheckoutPage> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final returnUrl = widget.returnUrl ?? ApiConfig.chapaDefaultReturnUrl;
    final callbackUrl = widget.callbackUrl ?? ApiConfig.chapaDefaultCallbackUrl;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final url = request.url;
            // Chapa redirects the customer back here after payment.
            if (url.startsWith(returnUrl) || url.startsWith(callbackUrl)) {
              Navigator.of(context).pop(true);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() {
                _loading = false;
                _error = error.description;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EthioColors.cream,
      appBar: AppBar(
        title: const Text('Chapa Secure Checkout'),
        backgroundColor: EthioColors.forest,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Cancel payment',
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load Chapa checkout.\n$_error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => _controller.reload(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else
            WebViewWidget(controller: _controller),
          if (_loading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
