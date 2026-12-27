import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/ethio_theme.dart';

class PlatformMetricBar {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const PlatformMetricBar({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
}

/// Visual bar-chart card showing live counts across users, guides,
/// service providers, landmarks, and bookings without requiring extra chart packages.
class AdminPlatformOverviewChart extends StatelessWidget {
  final List<PlatformMetricBar> metrics;
  final bool isDark;

  const AdminPlatformOverviewChart({
    super.key,
    required this.metrics,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = metrics.fold<int>(
      1,
      (prev, m) => m.value > prev ? m.value : prev,
    );
    final labelColor = isDark ? EthioColors.darkMuted : EthioColors.muted;
    final valueColor = isDark ? EthioColors.darkText : EthioColors.charcoal;
    final trackColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : EthioColors.sand;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 185,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: metrics.map((item) {
              final ratio = (item.value / maxValue).clamp(0.08, 1.0);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${item.value}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: valueColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 34,
                            decoration: BoxDecoration(
                              color: trackColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            clipBehavior: Clip.antiAlias,
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: item.value == 0 ? 0.06 : ratio,
                              widthFactor: 1,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      item.color.withValues(alpha: 0.82),
                                      item.color,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: item.color.withValues(alpha: 0.3),
                                      blurRadius: 10,
                                      offset: const Offset(0, -2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Icon(item.icon, size: 15, color: item.color),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: labelColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class BookingStatusSlice {
  final String label;
  final int count;
  final Color color;

  const BookingStatusSlice({
    required this.label,
    required this.count,
    required this.color,
  });
}

/// Custom-painted donut chart + clean legend for Bookings by Status.
class AdminBookingsDonutChart extends StatelessWidget {
  final List<BookingStatusSlice> slices;
  final bool isDark;

  const AdminBookingsDonutChart({
    super.key,
    required this.slices,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (sum, s) => sum + s.count);
    final textPrimary = isDark ? EthioColors.darkText : EthioColors.charcoal;
    final textMuted = isDark ? EthioColors.darkMuted : EthioColors.muted;

    return Column(
      children: [
        SizedBox(
          height: 150,
          width: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(144, 144),
                painter: _DonutChartPainter(
                  slices: slices,
                  emptyColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : EthioColors.sand,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    total == 1 ? 'Booking' : 'Bookings',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...slices.map((s) {
          final pct = total > 0 ? ((s.count / total) * 100).round() : 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: s.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${s.count}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 36,
                  child: Text(
                    '$pct%',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textMuted,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<BookingStatusSlice> slices;
  final Color emptyColor;

  _DonutChartPainter({
    required this.slices,
    required this.emptyColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<int>(0, (sum, s) => sum + s.count);
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = 18.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = emptyColor;
    canvas.drawCircle(center, radius, bgPaint);

    if (total <= 0) return;

    double startAngle = -math.pi / 2;
    const gap = 0.045;
    final activeSlices = slices.where((s) => s.count > 0).toList();
    final effectiveGap = activeSlices.length > 1 ? gap : 0.0;

    for (final s in activeSlices) {
      final sweep = (s.count / total) * (2 * math.pi) - effectiveGap;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = s.color;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep + effectiveGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.slices != slices || oldDelegate.emptyColor != emptyColor;
  }
}
