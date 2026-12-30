import 'package:flutter/material.dart';
import '../../l10n/l10n_context.dart';
import '../../services/journey_preference_service.dart';
import '../../theme/ethio_theme.dart';
import '../../widgets/ethio_brand_logo.dart';
import '../../widgets/journey/journey_experience_card.dart';
import '../../widgets/root_back_guard.dart';
import 'guided_journey_dashboard_page.dart';
import 'ar_discovery_dashboard_page.dart';

class ChooseJourneyPage extends StatelessWidget {
  const ChooseJourneyPage({super.key});

  static const _guideImage =
      'https://images.unsplash.com/photo-1526772662000-3f88f10405ff?auto=format&fit=crop&w=800&q=80';
  static const _arImage =
      'https://images.unsplash.com/photo-1587974925564-afea072b4b87?auto=format&fit=crop&w=800&q=80';

  void _selectGuided(BuildContext context) {
    JourneyPreferenceService.instance.setMode(JourneyMode.guided);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const GuidedJourneyDashboardPage()),
      (route) => false,
    );
  }

  void _selectAr(BuildContext context) {
    JourneyPreferenceService.instance.setMode(JourneyMode.ar);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ArDiscoveryDashboardPage()),
      (route) => false,
    );
  }

  void _skipForNow(BuildContext context) {
    JourneyPreferenceService.instance.setMode(JourneyMode.guided);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const GuidedJourneyDashboardPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inactiveDot = isDark ? EthioColors.darkOutline : EthioColors.divider;

    return RootBackGuard(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const EthioBrandLockup(logoSize: 32, compact: true),
                              const Spacer(),
                              Container(
                                width: 22,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: isDark ? EthioColors.goldBright : EthioColors.forest,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: inactiveDot,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: inactiveDot,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                context.l10n.journeyStep,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Text(
                            context.l10n.journeyPersonalize,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: EthioColors.terracotta,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n.journeyHowExplore,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n.journeyPickMode,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.crossAxisExtent >= 640;
                      final guidedCard = JourneyExperienceCard(
                        title: context.l10n.journeyGuidedTitle,
                        subtitle: context.l10n.journeyGuidedSubtitle,
                        description: context.l10n.journeyGuidedDesc,
                        buttonLabel: context.l10n.journeyGuidedBtn,
                        icon: Icons.person_outline_rounded,
                        imageUrl: _guideImage,
                        accentColor: isDark ? EthioColors.forestLight : EthioColors.forest,
                        onTap: () => _selectGuided(context),
                      );
                      final arCard = JourneyExperienceCard(
                        title: context.l10n.journeyArTitle,
                        subtitle: context.l10n.journeyArSubtitle,
                        description: context.l10n.journeyArDesc,
                        buttonLabel: context.l10n.journeyArBtn,
                        icon: Icons.view_in_ar_rounded,
                        imageUrl: _arImage,
                        accentColor: isDark ? const Color(0xFF4A8FB8) : EthioColors.slate,
                        onTap: () => _selectAr(context),
                      );

                      if (wide) {
                        return SliverPadding(
                          padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                          sliver: SliverToBoxAdapter(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: guidedCard),
                                const SizedBox(width: 16),
                                Expanded(child: arCard),
                              ],
                            ),
                          ),
                        );
                      }

                      return SliverPadding(
                        padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            guidedCard,
                            const SizedBox(height: 18),
                            arCard,
                          ]),
                        ),
                      );
                    },
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 28),
                      child: Center(
                        child: TextButton(
                          onPressed: () => _skipForNow(context),
                          child: Text(context.l10n.journeyExploreLater),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
