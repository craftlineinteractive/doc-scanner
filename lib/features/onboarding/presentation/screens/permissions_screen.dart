import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/brand/illustration_frame.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../application/first_run_provider.dart';
import '../../application/permissions_provider.dart';
import '../widgets/illustrations/permissions_header_illustration.dart';
import '../widgets/permission_card.dart';
import '../../../../core/theme/doc_colors.dart';

/// First-run permission request screen explaining Camera and Photos/Files access.
class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key, this.initialState});

  /// Optional gallery override ('default', 'denied', 'granted').
  final String? initialState;

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> {
  Timer? _continueTimer;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    _syncInitialState();
  }

  @override
  void didUpdateWidget(covariant PermissionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialState != oldWidget.initialState) {
      _syncInitialState();
    }
  }

  void _syncInitialState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final PermissionsNotifier notifier = ref.read(
        permissionsProvider.notifier,
      );
      if (widget.initialState == 'denied') {
        notifier.denied();
      } else if (widget.initialState == 'granted') {
        notifier.requestAll();
      } else if (widget.initialState == 'default') {
        notifier.reset();
      } else {
        unawaited(notifier.refresh());
      }
    });
  }

  @override
  void dispose() {
    _continueTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleAllowAccess() async {
    final PermissionsNotifier permissions = ref.read(
      permissionsProvider.notifier,
    );
    if (permissions.isLive) {
      if (_asking) return;
      _asking = true;
      final AppFailure? failure = await permissions.requestCamera();
      _asking = false;
      if (!mounted) return;
      if (failure != null) _showFailure(userMessage(failure));
    } else {
      permissions.requestAll();
    }
    ref.read(firstRunProvider.notifier).markPermissionsHandled();
    // A refusal stays on this screen, which now explains it.
    if (!ref.read(permissionsProvider).isCameraGranted) return;
    _continueTimer?.cancel();
    _continueTimer = Timer(AppDurations.normal, () {
      if (!mounted) return;
      context.push(AppRoutes.signIn);
    });
  }

  void _showFailure(FailureMessage message) => showAppSnackbar(
    context: context,
    message: '${message.title}: ${message.body}',
  );

  Future<void> _handleOpenSettings() async {
    final PermissionsNotifier permissions = ref.read(
      permissionsProvider.notifier,
    );
    if (!permissions.isLive) {
      showStubNotice(
        context,
        StubKind.openSettings,
        'Opening Settings',
        preview: true,
      );
      return;
    }
    final bool opened = await permissions.openSettings();
    if (!opened && mounted) {
      _showFailure(FailureMessages.permissionPermanentlyDenied);
    }
  }

  void _handleNotNow() {
    _continueTimer?.cancel();
    ref.read(firstRunProvider.notifier).markPermissionsHandled();
    context.push(AppRoutes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    final PermissionsState state = ref.watch(permissionsProvider);
    final bool isDenied = state.isCameraDenied;
    // After one refusal Android can still ask, so keep offering that.
    final bool useSettings =
        isDenied &&
        (state.isCameraPermanentlyDenied ||
            !ref.read(permissionsProvider.notifier).isLive);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  AppSpacing.lg,
                  AppSpacing.screenMargin,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Center(
                      child: SizedBox(
                        height: 140,
                        child: IllustrationFrame(
                          maxSize: 140,
                          minSize: 100,
                          child: PermissionsHeaderIllustration(),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Allow Access to Get Started',
                      style: AppTypography.headlineLg.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Doc Scanner only needs the camera to scan documents.',
                      style: AppTypography.bodyMd.copyWith(
                        color: context.mutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PermissionCard(
                      icon: Symbols.photo_camera_rounded,
                      title: 'Camera',
                      reason: 'To scan documents, IDs and QR codes.',
                      defaultBadgeLabel: 'Required',
                      status: state.camera,
                    ),
                    const SizedBox(height: AppSpacing.cardGap),
                    PermissionCard(
                      icon: Symbols.photo_library_rounded,
                      title: 'Photos and Files',
                      reason: 'To import images and save your scans.',
                      defaultBadgeLabel: 'Optional',
                      status: state.photosFiles,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'You can change this anytime in Settings.',
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

            // Bottom action area
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.sm,
                AppSpacing.screenMargin,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (isDenied) ...<Widget>[
                    InfoBanner(
                      title: 'Camera permission needed',
                      subtitle: useSettings
                          ? 'Camera access is turned off. Turn it on in Settings to scan.'
                          : 'Camera access is turned off. Tap Allow Access to try again.',
                      icon: const Icon(Symbols.warning_rounded),
                      isDestructive: true,
                      subtitleMaxLines: 8,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  PrimaryButton(
                    label: useSettings ? 'Open Settings' : 'Allow Access',
                    onPressed: useSettings
                        ? _handleOpenSettings
                        : _handleAllowAccess,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: TextActionButton(
                      label: 'Not now',
                      onPressed: _handleNotNow,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
