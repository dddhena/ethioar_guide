import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class QrTicketModal {
  static void show({
    required BuildContext context,
    required String ticketId,
    required String title,
    required String providerName,
    required String touristName,
    required String dateLabel,
    required String guestsLabel,
    required bool isUsed,
    String headerLabel = 'BOOKING ENTRY PASS',
    String providerLabel = 'Provider',
    String? amountLabel,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 45,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  headerLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 1.5,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 14),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isUsed ? Colors.red.shade200 : Colors.teal.shade200,
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Opacity(
                        opacity: isUsed ? 0.35 : 1.0,
                        child: CustomPaint(
                          size: const Size(180, 180),
                          painter: QrMockPainter(seedText: ticketId),
                        ),
                      ),
                    ),
                    if (isUsed)
                      Transform.rotate(
                        angle: -0.2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            border: Border.all(color: Colors.red.shade800, width: 3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'USED / EXPIRED',
                            style: TextStyle(
                              color: Colors.red.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Pass Code: $ticketId',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          fontFamily: 'Courier',
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: ticketId));
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('QR Pass code copied to clipboard'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(Icons.copy_rounded, size: 16, color: Colors.teal.shade700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      _buildModalDetailRow('Service', title),
                      _buildModalDetailRow(providerLabel, providerName),
                      _buildModalDetailRow('Tourist', touristName),
                      _buildModalDetailRow('Participants', guestsLabel),
                      _buildModalDetailRow('Tour Date', dateLabel),
                      if (amountLabel != null && amountLabel.isNotEmpty)
                        _buildModalDetailRow('Paid Total', amountLabel),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isUsed ? Icons.block_rounded : Icons.verified_user_outlined,
                      size: 16,
                      color: isUsed ? Colors.red.shade800 : Colors.teal.shade800,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isUsed
                            ? 'This QR Pass has already been scanned and redeemed. It is permanently expired and cannot be reused.'
                            : 'Show this QR Code to your guide when starting your tour. Once scanned, service begins and the QR code expires immediately.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isUsed ? Colors.red.shade800 : Colors.grey.shade700,
                          fontWeight: isUsed ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isUsed ? Colors.grey.shade700 : Colors.teal.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Dismiss Ticket'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildModalDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class QrMockPainter extends CustomPainter {
  final String seedText;

  QrMockPainter({this.seedText = ''});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    final w = size.width;
    final h = size.height;

    void drawFinder(double x, double y) {
      final sizeFinder = w * 0.24;
      canvas.drawRect(Rect.fromLTWH(x, y, sizeFinder, sizeFinder), paint);
      canvas.drawRect(
        Rect.fromLTWH(x + sizeFinder / 7, y + sizeFinder / 7, sizeFinder * 5 / 7, sizeFinder * 5 / 7),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + sizeFinder * 2 / 7, y + sizeFinder * 2 / 7, sizeFinder * 3 / 7, sizeFinder * 3 / 7),
        paint,
      );
    }

    drawFinder(0, 0);
    drawFinder(w * 0.76, 0);
    drawFinder(0, h * 0.76);

    const grid = 21;
    final cell = w / grid;
    final rng = Random(seedText.isEmpty ? 42 : seedText.hashCode);

    for (int r = 0; r < grid; r++) {
      for (int c = 0; c < grid; c++) {
        final inTopLeft = r < 6 && c < 6;
        final inTopRight = r < 6 && c >= grid - 6;
        final inBottomLeft = r >= grid - 6 && c < 6;
        if (inTopLeft || inTopRight || inBottomLeft) continue;

        if (rng.nextBool()) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell * 0.92, cell * 0.92),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant QrMockPainter oldDelegate) => oldDelegate.seedText != seedText;
}
