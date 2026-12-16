import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/config/app_version_info.dart';
import '../../../../core/constants/app_config.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/brand/app_logo.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../support/domain/rating_rules.dart';
import '../../../support/presentation/widgets/rate_app_dialog.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;
    final AppVersionInfo version = ref.watch(appVersionProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(title: 'About'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  const SizedBox(height: AppSpacing.md),
                  const Center(child: AppLogo(size: 72)),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    AppConfig.appName,
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineLg.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    version.formattedVersion,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Scan. Enhance. Organize.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: AppRadii.roundedCard,
                      border: Border.all(color: doc.hairline),
                      boxShadow: AppShadows.level1,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Your files stay yours',
                          style: AppTypography.headlineSm.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const _TrustLine(
                          icon: Symbols.smartphone_rounded,
                          text: 'Documents are stored on your device.',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const _TrustLine(
                          icon: Symbols.cloud_done_rounded,
                          text: 'Backups go to your own Google Drive.',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const _TrustLine(
                          icon: Symbols.verified_user_rounded,
                          text: 'We never see or store your files on our servers.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SettingsSection(
                    title: 'Legal & Support',
                    children: <Widget>[
                      SettingsTile(
                        title: 'Privacy Policy',
                        icon: const Icon(Symbols.policy_rounded),
                        onTap: () => context.push(AppRoutes.privacy),
                      ),
                      SettingsTile(
                        title: 'Terms of Use',
                        icon: const Icon(Symbols.description_rounded),
                        onTap: () => context.push(AppRoutes.terms),
                      ),
                      SettingsTile(
                        title: 'Open-source licences',
                        icon: const Icon(Symbols.code_rounded),
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: AppConfig.appName,
                          applicationVersion: version.versionName,
                          applicationLegalese:
                              '© ${AppConfig.copyrightYear} ${AppConfig.developerName}',
                        ),
                      ),
                      SettingsTile(
                        title: 'Rate Doc Scanner',
                        icon: const Icon(Symbols.star_rounded),
                        onTap: () => showRateAppDialog(context),
                      ),
                      SettingsTile(
                        title: 'Share Doc Scanner',
                        icon: const Icon(Symbols.share_rounded),
                        onTap: () {
                          buildShareText(AppConfig.storeUrl);
                          showStubNotice(context, StubKind.share, 'Share');
                        },
                      ),
                      SettingsTile(
                        title: 'Contact us',
                        icon: const Icon(Symbols.mail_rounded),
                        onTap: () => context.push(AppRoutes.feedback),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    '© ${AppConfig.copyrightYear} ${AppConfig.developerName}',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustLine extends StatelessWidget {
  const _TrustLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
          ),
        ),
      ],
    );
  }
}
