import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/widgets/dialogs/confirm_dialog.dart';
import '../dev/debug_state_params.dart';
import '../features/about/presentation/screens/about_screen.dart';
import '../features/account/application/account_providers.dart';
import '../features/account/domain/account_rules.dart';
import '../features/account/presentation/screens/account_screen.dart';
import '../features/account/presentation/screens/delete_account_screen.dart';
import '../features/account/presentation/widgets/delete_progress_dialog.dart';
import '../features/drawer/application/drawer_providers.dart';
import '../features/export/application/export_options_provider.dart';
import '../features/help/presentation/screens/help_screen.dart';
import '../features/legal/presentation/screens/legal_screen.dart';
import '../features/storage/application/storage_providers.dart';
import '../features/storage/domain/storage_usage.dart';
import '../features/storage/presentation/screens/storage_screen.dart';
import '../features/support/application/support_providers.dart';
import '../features/support/domain/feedback_rules.dart';
import '../features/support/presentation/screens/feedback_screen.dart';
import '../features/support/presentation/widgets/rate_app_dialog.dart';
import '../features/system_states/application/system_state_providers.dart';
import 'routes.dart';

/// Routes added for Milestone M19 (Help, Feedback, About, Legal, Storage, Account).
List<RouteBase> buildM19Routes({bool debugStatesEnabled = true}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.help,
      builder: (BuildContext context, GoRouterState state) {
        return HelpScreen(
          initialQuery: sanitizeQueryText(state.uri.queryParameters['q']),
          initialCategory: sanitizeIdParam(state.uri.queryParameters['category']),
          initialOpenId: sanitizeIdParam(state.uri.queryParameters['open']),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.feedback,
      builder: (BuildContext context, GoRouterState state) {
        final String? typeParam = sanitizeIdParam(state.uri.queryParameters['type']);
        final String? st = readDebugStateParam(
          state.uri,
          'state',
          allowDebugStates: debugStatesEnabled,
        );
        final Widget screen = FeedbackScreen(
          initialType: typeParam,
          initialDiagnosticsExpanded: st == 'diagnostics',
        );
        if (st == 'valid') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              feedbackDraftProvider.overrideWith(
                () => _SeededFeedbackDraftNotifier(
                  const FeedbackDraftState(
                    type: FeedbackType.problem,
                    message: 'Auto crop misses dark table edges on receipts.',
                    email: 'alex@example.org',
                  ),
                ),
              ),
            ],
            child: screen,
          );
        }
        if (st == 'invalidEmail') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              feedbackDraftProvider.overrideWith(
                () => _SeededFeedbackDraftNotifier(
                  const FeedbackDraftState(
                    message: 'Testing feedback with an invalid reply email.',
                    email: 'not-an-email',
                  ),
                ),
              ),
            ],
            child: screen,
          );
        }
        if (st == 'discardDialog') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              feedbackDraftProvider.overrideWith(
                () => _SeededFeedbackDraftNotifier(
                  const FeedbackDraftState(message: 'Draft message in progress'),
                ),
              ),
            ],
            child: _PostFrameDialogHost(
              openDialog: (BuildContext ctx) => ConfirmDialog.show(
                context: ctx,
                title: 'Discard your message?',
                message: 'Your typed feedback will be lost.',
                cancelLabel: 'Keep editing',
                confirmLabel: 'Discard',
                isDestructive: true,
              ),
              child: screen,
            ),
          );
        }
        return screen;
      },
    ),
    GoRoute(
      path: '/dev/rate-preview',
      builder: (BuildContext context, GoRouterState state) {
        return const _PostFrameDialogHost(
          openDialog: showRateAppDialog,
          child: AboutScreen(),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.about,
      builder: (_, _) => const AboutScreen(),
    ),
    GoRoute(
      path: AppRoutes.privacy,
      builder: (_, _) => const LegalScreen(kind: LegalDocumentKind.privacy),
    ),
    GoRoute(
      path: AppRoutes.terms,
      builder: (_, _) => const LegalScreen(kind: LegalDocumentKind.terms),
    ),
    GoRoute(
      path: AppRoutes.storage,
      builder: (BuildContext context, GoRouterState state) {
        final String? st = readDebugStateParam(
          state.uri,
          'state',
          allowDebugStates: debugStatesEnabled,
        );
        if (st == 'lowSpace') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              storageFreeMbProvider.overrideWith(
                () => _FixedDoubleNotifier(320.0),
              ),
            ],
            child: const StorageScreen(),
          );
        }
        if (st == 'empty') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              storageUsageProvider.overrideWithValue(
                const StorageUsage(
                  documentsMb: 0,
                  ocrLanguagesMb: 0,
                  cacheMb: 0,
                  trashMb: 0,
                  localBackupsMb: 0,
                ),
              ),
            ],
            child: const StorageScreen(),
          );
        }
        if (st == 'clearDialog') {
          return _PostFrameDialogHost(
            child: const StorageScreen(),
            openDialog: (BuildContext ctx) => ConfirmDialog.show(
              context: ctx,
              title: 'Clear cache?',
              message:
                  'Temporary files will be deleted. Your documents are not affected.',
              cancelLabel: 'Cancel',
              confirmLabel: 'Clear',
              isDestructive: false,
            ),
          );
        }
        return const StorageScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.account,
      builder: (BuildContext context, GoRouterState state) {
        final String? st = readDebugStateParam(
          state.uri,
          'state',
          allowDebugStates: debugStatesEnabled,
        );
        if (st == 'pro') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
              accountUserProvider.overrideWith((Ref ref) {
                final user = ref.watch(drawerUserProvider);
                if (user == null) return null;
                return AccountUser(
                  name: user.name,
                  email: user.email,
                  plan: AccountPlan.pro,
                );
              }),
            ],
            child: const AccountScreen(),
          );
        }
        if (st == 'signedOut') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              drawerUserProvider.overrideWith(SignedOutDrawerUserNotifier.new),
              accountUserProvider.overrideWithValue(null),
            ],
            child: const AccountScreen(),
          );
        }
        if (st == 'signOutDialog') {
          return _PostFrameDialogHost(
            child: const AccountScreen(),
            openDialog: (BuildContext ctx) => ConfirmDialog.show(
              context: ctx,
              title: 'Sign out?',
              message:
                  'Your documents stay on this device. Sign in again to back up and restore.',
              cancelLabel: 'Cancel',
              confirmLabel: 'Sign out',
              isDestructive: false,
            ),
          );
        }
        return const AccountScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.deleteAccount,
      builder: (BuildContext context, GoRouterState state) {
        final String? st = readDebugStateParam(
          state.uri,
          'state',
          allowDebugStates: debugStatesEnabled,
        );
        if (st == 'ready') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
              accountUserProvider.overrideWithValue(
                const AccountUser(
                  name: 'Prince Patel',
                  email: 'patelprince2598@gmail.com',
                  plan: AccountPlan.pro,
                ),
              ),
            ],
            child: const DeleteAccountScreen(
              initialAcknowledged: true,
              initialConfirmed: true,
            ),
          );
        }
        if (st == 'confirmDialog') {
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
              accountUserProvider.overrideWithValue(
                const AccountUser(
                  name: 'Prince Patel',
                  email: 'patelprince2598@gmail.com',
                  plan: AccountPlan.pro,
                ),
              ),
            ],
            child: _PostFrameDialogHost(
              child: const DeleteAccountScreen(
                initialAcknowledged: true,
                initialConfirmed: true,
              ),
              openDialog: (BuildContext ctx) => ConfirmDialog.show(
                context: ctx,
                title: 'Delete account permanently?',
                message:
                    'Your account and subscription record will be removed.',
                cancelLabel: 'Cancel',
                confirmLabel: 'Delete account',
                isDestructive: true,
              ),
            ),
          );
        }
        if (st == 'progress' || st == 'failed') {
          final List<String> steps = buildDeletionSteps(
            const DeleteAccountOptions(alsoDeleteDriveBackups: true),
          );
          final DeleteAccountState seeded = st == 'failed'
              ? DeleteAccountState(
                  phase: DeleteAccountPhase.failed,
                  stepIndex: 1,
                  steps: steps,
                  failureReason:
                      'Could not reach account server. Please try again.',
                )
              : DeleteAccountState(
                  phase: DeleteAccountPhase.running,
                  stepIndex: 1,
                  steps: steps,
                );
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              deleteAccountControllerProvider.overrideWith(
                () => _FrozenDeleteController(seeded),
              ),
            ],
            child: _PostFrameDialogHost(
              child: const DeleteAccountScreen(
                initialAcknowledged: true,
                initialConfirmed: true,
              ),
              openDialog: (BuildContext ctx) {
                final ProviderContainer container = ProviderScope.containerOf(
                  ctx,
                );
                return showDialog<void>(
                  context: ctx,
                  barrierDismissible: false,
                  builder: (_) => UncontrolledProviderScope(
                    container: container,
                    child: DeleteProgressDialog(onCompleted: () {}),
                  ),
                );
              },
            ),
          );
        }
        return const DeleteAccountScreen();
      },
    ),
  ];
}

class _PostFrameDialogHost extends StatefulWidget {
  const _PostFrameDialogHost({
    required this.child,
    required this.openDialog,
  });

  final Widget child;
  final Future<void> Function(BuildContext context) openDialog;

  @override
  State<_PostFrameDialogHost> createState() => _PostFrameDialogHostState();
}

class _PostFrameDialogHostState extends State<_PostFrameDialogHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.openDialog(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _SeededFeedbackDraftNotifier extends FeedbackDraftNotifier {
  _SeededFeedbackDraftNotifier(this._initial);
  final FeedbackDraftState _initial;

  @override
  FeedbackDraftState build() => _initial;
}

class _FixedDoubleNotifier extends StorageFreeMbNotifier {
  _FixedDoubleNotifier(this._value);
  final double _value;

  @override
  double build() => _value;
}

class _FrozenDeleteController extends DeleteAccountController {
  _FrozenDeleteController(this._initial);
  final DeleteAccountState _initial;

  @override
  DeleteAccountState build() => _initial;
}
