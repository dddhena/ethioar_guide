import 'package:flutter/material.dart';
import '../../l10n/l10n_context.dart';
import '../../theme/ethio_theme.dart';

class DashboardFeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;
  final bool large;

  const DashboardFeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? EthioColors.darkCard : Colors.white;
    final borderColor = isDark ? EthioColors.darkOutline : EthioColors.divider.withValues(alpha: 0.75);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
            boxShadow: isDark
                ? null
                : const [
                    BoxShadow(
                      color: EthioColors.cardShadow,
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
          ),
          child: Padding(
            padding: EdgeInsets.all(large ? 22 : 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(large ? 14 : 11),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.18 : 0.11),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: accent, size: large ? 28 : 23),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 16,
                      color: (isDark ? EthioColors.darkMuted : EthioColors.muted).withValues(alpha: 0.65),
                    ),
                  ],
                ),
                SizedBox(height: large ? 16 : 14),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15.5),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExploreMoreItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const ExploreMoreItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class ExploreMoreSection extends StatelessWidget {
  final List<ExploreMoreItem> items;

  const ExploreMoreSection({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? EthioColors.darkCard : Colors.white;
    final borderColor = isDark ? EthioColors.darkOutline : EthioColors.divider.withValues(alpha: 0.7);
    final labelColor = isDark ? EthioColors.darkText : EthioColors.charcoal;
    final iconColor = isDark ? EthioColors.goldBright : EthioColors.forest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(title: context.l10n.dashExploreMore),
        LayoutBuilder(
          builder: (context, constraints) {
            const crossCount = 4;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossCount,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.94,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: item.onTap,
                    borderRadius: BorderRadius.circular(16),
                    child: Ink(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(item.icon, color: iconColor, size: 22),
                            const SizedBox(height: 7),
                            Text(
                              item.label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: labelColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class SwitchJourneyButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const SwitchJourneyButton({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? EthioColors.goldBright : EthioColors.forest;
    final bg = isDark ? EthioColors.darkCard : Colors.white;
    final border = isDark ? EthioColors.darkOutline : EthioColors.divider;

    return Center(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(Icons.swap_horiz_rounded, size: 18, color: fg),
        label: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          side: BorderSide(color: border, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
        ),
      ),
    );
  }
}

class DashboardSectionHeader extends StatelessWidget {
  final String title;

  const DashboardSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 2.5,
            decoration: BoxDecoration(
              color: EthioColors.terracotta,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(title, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}

class PremiumSearchBar extends StatelessWidget {
  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;

  const PremiumSearchBar({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: isDark
                ? null
                : const [
                    BoxShadow(
                      color: EthioColors.cardShadow,
                      blurRadius: 16,
                      offset: Offset(0, 5),
                    ),
                  ],
          ),
          child: IgnorePointer(
            ignoring: onTap != null,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: Container(
                  margin: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: (isDark ? EthioColors.forestLight : EthioColors.forest)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: isDark ? EthioColors.goldBright : EthioColors.forest,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: isDark ? EthioColors.darkOutline : EthioColors.divider,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: isDark ? EthioColors.darkOutline : EthioColors.divider,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
