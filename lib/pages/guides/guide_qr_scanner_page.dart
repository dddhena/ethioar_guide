import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../models/booking.dart';
import '../../models/guide.dart';
import '../../services/guide_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import '../../widgets/qr_ticket_modal.dart';
import '../../widgets/snackbar_helper.dart';

/// QR Pass Scanner for Tour Guides.
///
/// Guides scan or verify the paid tourist's QR Tour Pass upon arrival to begin/deliver
/// the tour service. Once scanned, the booking transitions to `completed` and `qrUsed = true`,
/// permanently expiring the QR code so it cannot be reused.
class GuideQrScannerPage extends StatefulWidget {
  final Guide guide;
  final String? initialTicketCode;

  const GuideQrScannerPage({
    super.key,
    required this.guide,
    this.initialTicketCode,
  });

  @override
  State<GuideQrScannerPage> createState() => _GuideQrScannerPageState();
}

class _GuideQrScannerPageState extends State<GuideQrScannerPage>
    with SingleTickerProviderStateMixin {
  final GuideService _guideService = GuideService();
  late final TextEditingController _codeCtrl;

  late AnimationController _laserController;
  late Animation<double> _laserAnimation;
  final MobileScannerController _scannerController = MobileScannerController();

  bool _isProcessing = false;
  String? _selectedBookingCode;

  bool _showResult = false;
  String _resultStatus = 'success'; // 'success', 'expired', 'invalid'
  String _resultMessage = '';
  Booking? _scannedBooking;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.initialTicketCode ?? '');
    _laserController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    _laserAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _laserController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _laserController.dispose();
    _scannerController.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  /// Real camera QR detection — extracts the EthioAR ticket code and runs
  /// the same verification pipeline as manual entry.
  void _onBarcodeDetect(BarcodeCapture capture) {
    if (_isProcessing || _showResult) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      final code = EthioQr.extractTicketCode(raw);
      if (code != null) {
        _codeCtrl.text = code;
        _verifyAndRedeem(code);
        return;
      }
    }
  }

  Future<void> _verifyAndRedeem(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      SnackbarHelper.show(context, 'Please select a paid booking or enter the QR Pass code.');
      return;
    }

    setState(() {
      _isProcessing = true;
      _showResult = false;
      _scannedBooking = null;
      _resultMessage = '';
    });

    await Future.delayed(const Duration(milliseconds: 900));

    try {
      final res = await _guideService.verifyAndExpireTourQr(
        scannedCode: trimmed,
        guideId: widget.guide.id,
        guideUserId: widget.guide.userId,
      );

      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _showResult = true;
        _resultStatus = (res['status'] as String?) ?? 'invalid';
        _resultMessage = (res['message'] as String?) ?? '';
        _scannedBooking = res['booking'] as Booking?;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _showResult = true;
        _resultStatus = 'invalid';
        _resultMessage = 'Verification error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Scan Tourist QR Pass',
      body: Stack(
        children: [
          Column(
            children: [
              // Camera Viewfinder & Laser Scanner Frame
              Expanded(
                flex: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: MobileScanner(
                          controller: _scannerController,
                          onDetect: _onBarcodeDetect,
                          errorBuilder: (context, error) {
                            // Camera unavailable / permission denied — fall back
                            // to the simulated viewfinder so manual entry still works.
                            debugPrint('QR scanner camera error: $error');
                            return const ArCameraBackgroundView(
                              autoInitCamera: true,
                              showScanEffect: false,
                            );
                          },
                        ),
                      ),
                      Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                          children: [
                            _corner(top: 0, left: 0, quarterTurns: 0),
                            _corner(top: 0, right: 0, quarterTurns: 1),
                            _corner(bottom: 0, left: 0, quarterTurns: 3),
                            _corner(bottom: 0, right: 0, quarterTurns: 2),
                            AnimatedBuilder(
                              animation: _laserAnimation,
                              builder: (context, _) {
                                return Positioned(
                                  top: _laserAnimation.value * 214.0,
                                  left: 10,
                                  right: 10,
                                  child: Container(
                                    height: 3,
                                    decoration: BoxDecoration(
                                      color: Colors.greenAccent,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.greenAccent.withValues(alpha: 0.8),
                                          blurRadius: 8,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            _isProcessing
                                ? 'Validating QR Pass & expiring token...'
                                : 'Align Tourist QR Pass or verify code below',
                            style: TextStyle(
                              color: _isProcessing ? Colors.amberAccent : Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (_isProcessing)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(color: Colors.greenAccent),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Scanner Verification & Booking Selector Panel
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Verify & Deliver Tour Service',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: EthioColors.forest,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select a paid tourist booking or paste their QR Pass code. Scanning marks the tour delivered and permanently expires the QR code.',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 12),

                      StreamBuilder<List<Booking>>(
                        stream: _guideService.getGuideBookingsStream(
                          widget.guide.id,
                          guideUserId: widget.guide.userId,
                        ),
                        builder: (context, snapshot) {
                          final bookings = snapshot.data ?? [];
                          if (bookings.isEmpty) {
                            return const Text(
                              'No bookings assigned to you yet.',
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                            );
                          }

                          final validSelected = bookings.any((b) => b.effectiveQrToken == _selectedBookingCode)
                              ? _selectedBookingCode
                              : null;

                          return Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      isExpanded: true,
                                      hint: const Text('Select tourist booking'),
                                      value: validSelected,
                                      items: bookings.map((b) {
                                        final stateTag = b.qrUsed || b.isCompleted
                                            ? 'EXPIRED/USED'
                                            : b.isPaid
                                                ? 'PAID • READY'
                                                : b.status.toUpperCase();
                                        return DropdownMenuItem<String>(
                                          value: b.effectiveQrToken,
                                          child: Text(
                                            '${b.touristName} • ${b.tourName} [$stateTag]',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12.5),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedBookingCode = val;
                                          if (val != null) _codeCtrl.text = val;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: EthioColors.forest,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: _isProcessing || validSelected == null
                                    ? null
                                    : () => _verifyAndRedeem(validSelected),
                                icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                                label: const Text('Scan'),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _codeCtrl,
                              decoration: InputDecoration(
                                labelText: 'Paste / Enter QR Pass Code',
                                hintText: 'ETHIOAR-TOUR-...',
                                labelStyle: const TextStyle(fontSize: 13),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal.shade800,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: _isProcessing ? null : () => _verifyAndRedeem(_codeCtrl.text),
                            child: const Text('Verify Pass'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (_showResult) _buildResultOverlay(),
        ],
      ),
    );
  }

  Widget _corner({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required int quarterTurns,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: RotatedBox(
        quarterTurns: quarterTurns,
        child: Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Colors.greenAccent, width: 4),
              left: BorderSide(color: Colors.greenAccent, width: 4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultOverlay() {
    final isSuccess = _resultStatus == 'success';
    final isExpired = _resultStatus == 'expired';

    final headerColor = isSuccess
        ? Colors.green.shade700
        : (isExpired ? Colors.orange.shade800 : Colors.red.shade700);
    final icon = isSuccess
        ? Icons.check_circle_rounded
        : (isExpired ? Icons.block_rounded : Icons.error_outline_rounded);
    final title = isSuccess
        ? 'SERVICE VERIFIED & AUTHORIZED'
        : (isExpired ? 'QR CODE EXPIRED / ALREADY USED' : 'VERIFICATION DECLINED');

    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: Center(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.88,
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 20)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: headerColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  child: Column(
                    children: [
                      Icon(icon, color: Colors.white, size: 42),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _resultMessage,
                        style: const TextStyle(fontSize: 13.5, height: 1.4, fontWeight: FontWeight.w500),
                      ),
                      if (_scannedBooking != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: [
                              _row('Tourist', _scannedBooking!.touristName),
                              _row('Tour', _scannedBooking!.tourName),
                              _row('Date', _scannedBooking!.formattedTourDate),
                              _row('Participants', '${_scannedBooking!.numberOfParticipants}'),
                              _row('Paid Amount', _scannedBooking!.formattedTotal),
                              _row(
                                'QR Status',
                                _scannedBooking!.qrUsed ? 'EXPIRED / USED' : _scannedBooking!.paymentStatus.toUpperCase(),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: headerColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => setState(() => _showResult = false),
                          child: Text(isSuccess ? 'Done — Start Tour Service' : 'Close'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
