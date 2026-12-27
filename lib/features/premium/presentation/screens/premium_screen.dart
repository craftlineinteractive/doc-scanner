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
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../guide/application/guide_provider.dart';

/// Premium Paywall Screen matching mockup 10_premium/01_premium_paywall.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({
    super.key,
    this.initialPlan = 'yearly',
    this.isStart = false,
  });

  /// Optional initial plan name ('yearly', 'monthly', 'weekly').
  final String? initialPlan;

  /// Shown once after the first steps, with another headline and Skip.
  final bool isStart;

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.isStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(guideProvider.notifier).markProStartShown();
      });
    }
    if (widget.initialPlan != null) {
      final PremiumPlan plan = PremiumPlan.fromString(widget.initialPlan);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(premiumPlanProvider.notifier).selectPlan(plan);
      });
    }
  }

  void _close() {
    if (!widget.isStart && context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PremiumPlan activePlan = ref.watch(premiumPlanProvider);
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    final Widget screen = Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: widget.isStart
          ? _startBar()
          : BackTitleBar(
              title: 'Premium Paywall',
              titleLeading: Icon(
                Symbols.workspace_premium_rounded,
                size: 20,
                color: context.docColors.goldText,
              ),
              leading: IconCircleButton(
                tooltip: 'Close paywall',
                icon: const Icon(Symbols.close_rounded),
                onPressed: _close,
              ),
              // Balances the close button so the title stays centred.
              actions: const <Widget>[SizedBox(width: 48)],
            ),
      // Always in view, also where the plans have to be scrolled.
      bottomNavigationBar: widget.isStart
          ? const SafeArea(top: false, child: _StartTerms())
          : null,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Hero Medallion
              PremiumHeroMedallion(
                title: widget.isStart ? 'Start like a Pro' : 'Doc Scanner Pro',
              ),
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
              if (!widget.isStart)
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
                    Text(
                      '•',
                      style: AppTypography.bodySm.copyWith(color: muted),
                    ),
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
    if (!widget.isStart) return screen;
    // Nothing lies beneath this screen; Back goes on like Skip.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) _close();
      },
      child: screen,
    );
  }

  PreferredSizeWidget _startBar() => BackTitleBar(
    title: '',
    leading: const SizedBox(width: 48),
    actions: <Widget>[TextActionButton(label: 'Skip', onPressed: _close)],
  );
}

class _StartTerms extends StatelessWidget {
  const _StartTerms();

  @override
  Widget build(BuildContext context) {
    final TextStyle small = AppTypography.bodySm.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    Widget link(String label, String route) => Semantics(
      link: true,
      child: InkWell(
        onTap: () => context.push(route),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: small.copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(height: AppSpacing.xs),
        Text(
          'This payment is managed by Google',
          style: small,
          textAlign: TextAlign.center,
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.lg,
          children: <Widget>[
            link('Terms of Use', AppRoutes.terms),
            link('Privacy Policy', AppRoutes.privacy),
          ],
        ),
      ],
    );
  }
}
