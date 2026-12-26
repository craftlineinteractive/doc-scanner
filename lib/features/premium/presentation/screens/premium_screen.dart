import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../application/premium_provider.dart';
import '../../data/mock_plans.dart';
import '../../domain/premium_plan.dart';
import '../widgets/premium_features_card.dart';
import '../widgets/premium_hero_medallion.dart';
import '../widgets/premium_plan_card.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

/// Premium Paywall Screen matching mockup 10_premium/01_premium_paywall.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key, this.initialPlan = 'yearly'});

  /// Optional initial plan name ('yearly', 'monthly', 'weekly').
  final String? initialPlan;

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialPlan != null) {
      final PremiumPlan plan = PremiumPlan.fromString(widget.initialPlan);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(premiumPlanProvider.notifier).selectPlan(plan);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final PremiumPlan activePlan = ref.watch(premiumPlanProvider);
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: 'Premium Paywall',
        titleLeading: Icon(
          Symbols.workspace_premium_rounded,
          size: 20,
          color: context.docColors.goldText,
        ),
        leading: IconCircleButton(
          tooltip: 'Close paywall',
          icon: const Icon(Symbols.close_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        // Balances the close button so the title stays centred.
        actions: const <Widget>[SizedBox(width: 48)],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Hero Medallion
              const PremiumHeroMedallion(),
              const SizedBox(height: 16),

              // Feature Checklist Card
              const PremiumFeaturesCard(),
              const SizedBox(height: 18),

              // Plan selection list
              for (int i = 0; i < mockPremiumPlans.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 10),
                PremiumPlanCard(
                  plan: mockPremiumPlans[i],
                  isSelected: activePlan == mockPremiumPlans[i],
                  onTap: () => ref
                      .read(premiumPlanProvider.notifier)
                      .selectPlan(mockPremiumPlans[i]),
                ),
              ],
              const SizedBox(height: 20),

              // CTA Button
              PrimaryButton(
                label: activePlan.ctaLabel,
                onPressed: () => showStubNotice(
                  context,
                  StubKind.billing,
                  'Purchases',
                  plural: true,
                ),
              ),
              const SizedBox(height: 10),

              // Subtext Fine Print
              Text(
                activePlan.finePrint,
                style: AppTypography.bodySm.copyWith(color: muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Restore Purchase Button
              Center(
                child: TextButton(
                  onPressed: () => showStubNotice(
                    context,
                    StubKind.billing,
                    'Purchases',
                    plural: true,
                  ),
                  child: Text(
                    'Restore Purchase',
                    style: AppTypography.bodySm.copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.docColors.link,
                    ),
                  ),
                ),
              ),

              // Terms & Privacy Links
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: <Widget>[
                  InkWell(
                    onTap: () => context.push(AppRoutes.terms),
                    child: Text(
                      'Terms of Service',
                      style: AppTypography.bodySm.copyWith(color: muted),
                    ),
                  ),
                  Text('•', style: AppTypography.bodySm.copyWith(color: muted)),
                  InkWell(
                    onTap: () => context.push(AppRoutes.privacy),
                    child: Text(
                      'Privacy Policy',
                      style: AppTypography.bodySm.copyWith(color: muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
