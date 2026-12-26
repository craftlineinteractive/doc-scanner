import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/config/app_version_info.dart';
import '../../../../core/constants/app_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/navigation/drawer_header_signed_in.dart';
import '../../../../core/widgets/navigation/drawer_header_signed_out.dart';
import '../../../../core/widgets/navigation/drawer_item.dart';
import '../../../../core/widgets/navigation/expandable_section.dart';
import '../../../../core/widgets/navigation/premium_upsell_card.dart';
import '../../../support/domain/rating_rules.dart';
import '../../../support/presentation/widgets/rate_app_dialog.dart';
import '../../application/drawer_providers.dart';
import '../../domain/drawer_user.dart';
import '../../../../core/theme/app_radii.dart';

/// Application navigation drawer containing user profile, premium upsell,
/// categorized feature destinations, and app version details.
class AppDrawer extends ConsumerStatefulWidget {
  const AppDrawer({
    super.key,
    this.initialGeneralExpanded = true,
    this.initialToolsExpanded = false,
    this.initialOtherExpanded = false,
    this.initialMoreExpanded = false,
  });

  final bool initialGeneralExpanded;
  final bool initialToolsExpanded;
  final bool initialOtherExpanded;
  final bool initialMoreExpanded;

  @override
  ConsumerState<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends ConsumerState<AppDrawer> {
  void _onAction(
    String label, {
    StubKind kind = StubKind.other,
    VoidCallback? customAction,
  }) {
    Navigator.of(context).pop();
    if (customAction != null) {
      customAction();
    } else {
      showStubNotice(context, kind, label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DrawerUser? user = ref.watch(drawerUserProvider);
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double drawerWidth = math.min(screenWidth * 0.85, 320.0);

    return SizedBox(
      width: drawerWidth,
      child: Drawer(
        backgroundColor: Theme.of(context).cardTheme.color,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.drawerRadius,
        ),
        child: Column(
          children: <Widget>[
            // Header (signed in or signed out)
            if (user != null)
              DrawerHeaderSignedIn(
                name: user.name,
                email: user.email,
                avatarUrl: user.avatarUrl,
                backupSize: '${user.backupSizeMb} MB',
                isSynced: user.isSynced,
                onTap: () => _onAction(
                  'Account',
                  customAction: () => context.push(AppRoutes.account),
                ),
              )
            else
              DrawerHeaderSignedOut(
                onHeaderTap: () => _onAction(
                  'Backup and Sync',
                  customAction: () => context.push(AppRoutes.backup),
                ),
                onSignInTap: () =>
                    ref.read(drawerUserProvider.notifier).signIn(),
              ),

            // Scrollable menu body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                children: <Widget>[
                  // Premium Upsell Banner
                  PremiumUpsellCard(
                    onTap: () => _onAction(
                      'Upgrade to Premium',
                      customAction: () => context.push(AppRoutes.premium),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),

                  // GENERAL Section
                  ExpandableSection(
                    title: 'General',
                    initiallyExpanded: widget.initialGeneralExpanded,
                    children: <Widget>[
                      DrawerItem(
                        icon: const Icon(Symbols.favorite_rounded),
                        label: 'Favourites',
                        onTap: () => _onAction(
                          'Favourites',
                          customAction: () =>
                              context.push(AppRoutes.favourites),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.label_rounded),
                        label: 'Manage Tags',
                        onTap: () => _onAction(
                          'Manage Tags',
                          customAction: () =>
                              context.push(AppRoutes.manageTags),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.delete_rounded),
                        label: AppStrings.trash,
                        onTap: () => _onAction(
                          AppStrings.trash,
                          customAction: () => context.push(AppRoutes.trash),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.settings_rounded),
                        label: AppStrings.settings,
                        onTap: () => _onAction(
                          AppStrings.settings,
                          customAction: () => context.push(AppRoutes.settings),
                        ),
                      ),
                    ],
                  ),

                  // TOOLS Section
                  ExpandableSection(
                    title: 'Tools',
                    initiallyExpanded: widget.initialToolsExpanded,
                    children: <Widget>[
                      DrawerItem(
                        icon: const Icon(Symbols.picture_as_pdf_rounded),
                        label: 'PDF Tools',
                        onTap: () => _onAction(
                          'PDF Tools',
                          customAction: () =>
                              context.push(AppRoutes.pdfToolsHub),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.edit_document_rounded),
                        label: 'Edit / Create PDF',
                        onTap: () => _onAction(
                          'Edit / Create PDF',
                          customAction: () =>
                              context.push(AppRoutes.pdfToolsHub),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.draw_rounded),
                        label: 'Signature',
                        onTap: () => _onAction(
                          'Signature',
                          customAction: () =>
                              context.push(AppRoutes.signatures),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.qr_code_scanner_rounded),
                        label: 'QR Scanner',
                        onTap: () => _onAction(
                          'QR Scanner',
                          customAction: () => context.push(
                            '${AppRoutes.camera}?mode=qrScanner',
                          ),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.qr_code_2_rounded),
                        label: 'QR Generator',
                        onTap: () => _onAction(
                          'QR Generator',
                          customAction: () =>
                              context.push(AppRoutes.qrGenerator),
                        ),
                      ),
                    ],
                  ),

                  // OTHER Section
                  ExpandableSection(
                    title: 'Other',
                    initiallyExpanded: widget.initialOtherExpanded,
                    children: <Widget>[
                      DrawerItem(
                        icon: const Icon(Symbols.help_rounded),
                        label: 'Help & FAQ',
                        onTap: () => _onAction(
                          'Help & FAQ',
                          customAction: () => context.push(AppRoutes.help),
                        ),
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.mail_rounded),
                        label: 'Contact Us',
                        onTap: () => _onAction(
                          'Contact Us',
                          customAction: () => context.push(AppRoutes.feedback),
                        ),
                      ),
                    ],
                  ),

                  // About Us Single Row
                  DrawerItem(
                    icon: const Icon(Symbols.info_rounded),
                    label: 'About Us',
                    onTap: () => _onAction(
                      'About Us',
                      customAction: () => context.push(AppRoutes.about),
                    ),
                  ),

                  // MORE Section
                  ExpandableSection(
                    title: 'More',
                    initiallyExpanded: widget.initialMoreExpanded,
                    children: <Widget>[
                      DrawerItem(
                        icon: const Icon(Symbols.star_rounded),
                        label: 'Rate Us',
                        onTap: () {
                          Navigator.of(context).pop();
                          showRateAppDialog(context);
                        },
                      ),
                      DrawerItem(
                        icon: const Icon(Symbols.share_rounded),
                        label: 'Share App',
                        onTap: () {
                          buildShareText(AppConfig.storeUrl);
                          _onAction('Share App', kind: StubKind.share);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Footer note
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Builder(
                  builder: (BuildContext context) {
                    final AppVersionInfo version = ref.watch(
                      appVersionProvider,
                    );
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${AppConfig.appName} v${version.versionName}',
                            style: AppTypography.labelSm.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          'Build ${version.buildNumber}',
                          style: AppTypography.labelSm.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
