import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../models/reservation.dart';
import '../../services/auth_service.dart';
import '../../services/service_provider_service.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/navigation/ar_camera_background_view.dart';
import '../../widgets/qr_ticket_modal.dart';
import '../../widgets/snackbar_helper.dart';

class ProviderQRScannerPage extends StatefulWidget {
  final String providerId;
  final String? initialTicketCode;

  const ProviderQRScannerPage({
    super.key,
    required this.providerId,
    this.initialTicketCode,
  });

  @override
  State<ProviderQRScannerPage> createState() => _ProviderQRScannerPageState();
}

class _ProviderQRScannerPageState extends State<ProviderQRScannerPage> with SingleTickerProviderStateMixin {
  final ServiceProviderService _service = ServiceProviderService();
  final AuthService _auth = AuthService();
  late final TextEditingController _manualCodeCtrl;

  late AnimationController _laserController;
  late Animation<double> _laserAnimation;
  final MobileScannerController _scannerController = MobileScannerController();

  bool _isProcessing = false;
  String? _selectedSimId;

  // Scan result state
  bool _showResult = false;
  String _resultStatus = 'success'; // 'success', 'expired', 'invalid'
  Reservation? _scannedReservation;
  String? _resultErrorMsg;

  @override
  void initState() {
    super.initState();
    _manualCodeCtrl = TextEditingController(text: widget.initialTicketCode ?? '');
    if (widget.initialTicketCode != null && widget.initialTicketCode!.isNotEmpty) {
      _selectedSimId = widget.initialTicketCode;
    }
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
    _manualCodeCtrl.dispose();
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
        _manualCodeCtrl.text = code;
        _processScan(code);
        return;
      }
    }
  }

  Future<void> _processScan(String reservationId) async {
    final trimmed = reservationId.trim();
    if (trimmed.isEmpty) {
      SnackbarHelper.show(context, 'Please select a booking or enter a QR ticket code.');
      return;
    }

    setState(() {
      _isProcessing = true;
      _showResult = false;
      _scannedReservation = null;
      _resultErrorMsg = null;
    });

    await Future.delayed(const Duration(milliseconds: 900));

    try {
      final result = await _service.verifyAndExpireReservationQr(
        scannedCode: trimmed,
        providerId: widget.providerId,
        providerUserId: _auth.currentUser?.uid ?? '',
      );

      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _showResult = true;
        _resultStatus = (result['status'] as String?) ?? 'invalid';
        _scannedReservation = result['reservation'] as Reservation?;
        _resultErrorMsg = result['message'] as String?;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _showResult = true;
        _resultStatus = 'invalid';
        _resultErrorMsg = 'Verification Gateway Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Scan Booking QR Code',
      body: Stack(
        children: [
          // Viewfinder Camera Simulation
          Column(
            children: [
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
                      // Viewfinder Frame
                      Container(
                        width: 230,
                        height: 230,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                          children: [
                            // 4 Corners
                            _buildViewfinderCorner(top: 0, left: 0, rotateQuarter: 0),
                            _buildViewfinderCorner(top: 0, right: 0, rotateQuarter: 1),
                            _buildViewfinderCorner(bottom: 0, left: 0, rotateQuarter: 3),
                            _buildViewfinderCorner(bottom: 0, right: 0, rotateQuarter: 2),

                            // Laser Scanner line animation
                            AnimatedBuilder(
                              animation: _laserAnimation,
                              builder: (context, child) {
                                final topOffset = _laserAnimation.value * 224.0;
                                return Positioned(
                                  top: topOffset,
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
                      // Helper text above box
                      Positioned(
                        top: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Live Check-In Scanner',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                          ),
                        ),
                      ),
                      // Helper text below box
                      Positioned(
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _isProcessing ? 'Verifying & expiring ticket...' : 'Align tourist QR ticket or select below',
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
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: Colors.greenAccent),
                                SizedBox(height: 14),
                                Text(
                                  'Validating single-use ticket...',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Ticket Selection & Verification Panel
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Verify & Check-In Tourist Ticket',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.teal),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Select a paid booking or paste the tourist QR ticket code. Scanning marks the booking completed and permanently expires the QR code:',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 14),
                      StreamBuilder<List<Reservation>>(
                        stream: _service.getProviderReservationsStream(widget.providerId),
                        builder: (context, snapshot) {
                          final list = snapshot.data ?? [];

                          if (list.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0),
                              child: Text(
                                'No reservations registered for your business yet.',
                                style: TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                            );
                          }

                          final validSelected = list.any((r) => r.effectiveQrToken == _selectedSimId)
                              ? _selectedSimId
                              : null;

                          return Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      hint: const Text('Select a tourist reservation'),
                                      value: validSelected,
                                      isExpanded: true,
                                      items: list.map((r) {
                                        final tag = (r.qrUsed || r.isCompleted)
                                            ? 'USED / EXPIRED'
                                            : (r.isConfirmed && r.isPaid)
                                                ? 'PAID • QR READY'
                                                : r.isAwaitingPayment
                                                    ? 'AWAITING PAY'
                                                    : r.status.toUpperCase();
                                        return DropdownMenuItem<String>(
                                          value: r.effectiveQrToken,
                                          child: Text(
                                            '${r.touristName} (${r.serviceName}) [$tag]',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 13),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedSimId = val;
                                          if (val != null) {
                                            _manualCodeCtrl.text = val;
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                ),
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
                              controller: _manualCodeCtrl,
                              decoration: InputDecoration(
                                labelText: 'QR Pass Code / Booking ID',
                                labelStyle: const TextStyle(fontSize: 13),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                            onPressed: _isProcessing ? null : () => _processScan(_manualCodeCtrl.text),
                            child: const Text('Verify Scan'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Scan Result Overlay Modal/Sheet
          if (_showResult) _buildResultView(),
        ],
      ),
    );
  }

  Widget _buildViewfinderCorner({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required int rotateQuarter,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: RotatedBox(
        quarterTurns: rotateQuarter,
        child: Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Colors.teal, width: 4.5),
              left: BorderSide(color: Colors.teal, width: 4.5),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultView() {
    Color headerBg;
    Color iconColor;
    IconData icon;
    String statusTitle;
    String statusSubtitle;

    if (_resultStatus == 'success') {
      headerBg = Colors.green.shade600;
      iconColor = Colors.green.shade700;
      icon = Icons.check_circle;
      statusTitle = 'VERIFICATION SUCCESS';
      statusSubtitle = 'Booking ticket marked successfully as COMPLETED / USED.';
    } else if (_resultStatus == 'expired') {
      headerBg = Colors.orange.shade800;
      iconColor = Colors.orange.shade900;
      icon = Icons.warning_amber_rounded;
      statusTitle = 'TICKET EXPIRED / USED';
      statusSubtitle = 'This QR Ticket has already been scanned and verified. Expired!';
    } else {
      headerBg = Colors.red.shade700;
      iconColor = Colors.red.shade800;
      icon = Icons.error_outline_rounded;
      statusTitle = 'VERIFICATION DECLINED';
      statusSubtitle = 'This ticket does not meet activation criteria.';
    }

    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.88,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.72,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 20,
                offset: Offset(0, 10),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Modal Banner
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  color: headerBg,
                  child: Column(
                    children: [
                      Text(
                        statusTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11),
                      ),
                    ],
                  ),
                ),

                // Modal Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Giant Icon
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: iconColor.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 72, color: iconColor),
                        ),
                        const SizedBox(height: 20),

                        if (_resultStatus == 'success' && _scannedReservation != null) ...[
                          const Text(
                            'TICKET VERIFIED',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.green),
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow('Tourist Name', _scannedReservation!.touristName),
                          _buildDetailRow('Service Options', _scannedReservation!.serviceName),
                          _buildDetailRow('Guests Count', '${_scannedReservation!.numberOfGuests} People'),
                          _buildDetailRow('Amount Paid', '${_scannedReservation!.totalAmount} ETB'),
                          _buildDetailRow('Check-in Date', _scannedReservation!.formattedDates),
                          _buildDetailRow('Booking Code', _scannedReservation!.id),
                        ] else if (_resultStatus == 'expired' && _scannedReservation != null) ...[
                          const Text(
                            'TICKET ALREADY SCANNED',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'This pass was expired upon check-in. It was previously used and cannot be reuse-scanned.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow('Booking Owner', _scannedReservation!.touristName),
                          _buildDetailRow('Service Options', _scannedReservation!.serviceName),
                          _buildDetailRow('Original Booking ID', _scannedReservation!.id),
                          _buildDetailRow('Current Status', 'COMPLETED / USED', isAlert: true),
                        ] else ...[
                          const Text(
                            'INVALID QR CODE TICKET',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              _resultErrorMsg ?? 'No active registration parameters found.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Modal Footer
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade900,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      setState(() {
                        _showResult = false;
                      });
                    },
                    child: const Text('Back to Scanner'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isAlert = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13, 
                fontWeight: FontWeight.bold,
                color: isAlert ? Colors.red.shade800 : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
