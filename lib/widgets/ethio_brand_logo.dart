import 'package:flutter/material.dart';
import '../theme/ethio_theme.dart';

/// Displays the official EthioAR Guide app mark (`assets/images/ethioar_logo.png`).
class EthioBrandLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;
  final bool showBorder;

  const EthioBrandLogo({
    super.key,
    this.size = 44,
    this.borderRadius,
    this.showShadow = false,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.22);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: showBorder
            ? Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.16)
                    : EthioColors.brandDeep.withValues(alpha: 0.12),
                width: 1,
              )
            : null,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: EthioColors.brandDeep.withValues(alpha: isDark ? 0.55 : 0.26),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.08),
                ),
              ]
            : null,
      ),
      child: Image.asset(
        'assets/images/ethioar_logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => Container(
          decoration: BoxDecoration(
            color: EthioColors.brandDeep,
            borderRadius: BorderRadius.circular(radius),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.view_in_ar_rounded,
            color: Colors.white,
            size: size * 0.56,
          ),
        ),
      ),
    );
  }
}

/// Responsive horizontal lockup pairing [EthioBrandLogo] with EthioAR typography.
/// Automatically adapts on tight AppBars so it never causes a RenderFlex overflow.
class EthioBrandLockup extends StatelessWidget {
  final double logoSize;
  final bool inverted;
  final String? subtitle;
  final bool compact;

  const EthioBrandLockup({
    super.key,
    this.logoSize = 36,
    this.inverted = false,
    this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = inverted
        ? Colors.white
        : (isDark ? EthioColors.darkText : EthioColors.charcoal);
    final accentColor = inverted
        ? EthioColors.goldBright
        : (isDark ? EthioColors.skyAccent : EthioColors.forest);
    final subColor = inverted
        ? Colors.white.withValues(alpha: 0.78)
        : (isDark ? EthioColors.darkMuted : EthioColors.muted);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : double.infinity;
        final iconOnly = maxW < (logoSize + 44);
        final hideSubtitle = maxW < (logoSize + 92);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EthioBrandLogo(
              size: logoSize,
              showShadow: !compact,
              showBorder: false,
            ),
            if (!iconOnly) ...[
              SizedBox(width: compact ? 8 : 11),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        maxLines: 1,
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: compact ? 15.5 : 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.05,
                            color: titleColor,
                          ),
                          children: [
                            const TextSpan(text: 'Ethio'),
                            TextSpan(
                              text: 'AR',
                              style: TextStyle(color: accentColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (subtitle != null && !hideSubtitle) ...[
                      const SizedBox(height: 1.5),
                      Text(
                        subtitle!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 8.5 : 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: subColor,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
