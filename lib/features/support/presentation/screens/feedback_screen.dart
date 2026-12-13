import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_config.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/support_providers.dart';
import '../../domain/feedback_rules.dart';

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({
    super.key,
    this.initialType,
    this.initialDiagnosticsExpanded = false,
  });

  final String? initialType;
  final bool initialDiagnosticsExpanded;

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  late final TextEditingController _messageController;
  late final TextEditingController _emailController;
  late bool _diagnosticsExpanded;
  bool _allowImmediatePop = false;

  @override
  void initState() {
    super.initState();
    final FeedbackDraftState draft = ref.read(feedbackDraftProvider);
    _messageController = TextEditingController(text: draft.message);
    _emailController = TextEditingController(text: draft.email);
    _diagnosticsExpanded = widget.initialDiagnosticsExpanded;
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyTypeParam());
  }

  @override
  void didUpdateWidget(covariant FeedbackScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialType != widget.initialType) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyTypeParam());
    }
    if (oldWidget.initialDiagnosticsExpanded !=
        widget.initialDiagnosticsExpanded) {
      setState(() {
        _diagnosticsExpanded = widget.initialDiagnosticsExpanded;
      });
    }
  }

  void _applyTypeParam() {
    if (!mounted) return;
    final String? raw = widget.initialType;
    if (raw == null || raw.isEmpty) return;
    for (final FeedbackType t in FeedbackType.values) {
      if (t.name == raw) {
        ref.read(feedbackDraftProvider.notifier).setType(t);
        break;
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleBackPressed() async {
    final String message = ref.read(feedbackDraftProvider).message;
    if (message.trim().isEmpty) {
      _allowImmediatePop = true;
      if (mounted) _leaveScreen();
      return;
    }
    final bool? discard = await ConfirmDialog.show(
      context: context,
      title: 'Discard your message?',
      message: 'Your typed feedback will be lost.',
      cancelLabel: 'Keep editing',
      confirmLabel: 'Discard',
      isDestructive: true,
    );
    if (discard == true && mounted) {
      ref.read(feedbackDraftProvider.notifier).reset();
      _allowImmediatePop = true;
      _leaveScreen();
    }
  }

  void _leaveScreen() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _sendFeedback(
    FeedbackDraftState draft,
    List<String> diagnosticsLines,
  ) async {
    final Uri uri = buildFeedbackMailto(
      to: AppConfig.supportEmail,
      type: draft.type,
      message: draft.message,
      contactEmail: draft.email,
      diagnosticsLines: draft.includeDiagnostics ? diagnosticsLines : null,
    );
    await ref.read(feedbackSenderProvider).send(uri);
    if (!mounted) return;
    ref.read(feedbackDraftProvider.notifier).reset();
    _allowImmediatePop = true;
    showAppSnackbar(
      context: context,
      message: 'Opening your email app is coming later',
    );
    _leaveScreen();
  }

  @override
  Widget build(BuildContext context) {
    final FeedbackDraftState draft = ref.watch(feedbackDraftProvider);
    final DiagnosticsInfo deviceInfo = ref.watch(deviceInfoProvider);
    final List<String> diagnosticsLines = buildDiagnosticsLines(deviceInfo);

    final msgValidation = validateFeedbackMessage(draft.message);
    final emailValidation = validateOptionalEmail(draft.email);
    final bool hasTypedMsg = draft.message.isNotEmpty;
    final bool canSend = msgValidation.isValid && emailValidation.isValid;
    final String? disabledReason = !msgValidation.isValid
        ? msgValidation.errorMessage
        : (!emailValidation.isValid ? emailValidation.error : null);

    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return PopScope(
      canPop: _allowImmediatePop || draft.message.trim().isEmpty,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) _handleBackPressed();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              BackTitleBar(
                title: 'Contact us',
                onBack: _handleBackPressed,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: FeedbackType.values.map((FeedbackType t) {
                          return ChoiceChip(
                            label: Text(t.label),
                            selected: draft.type == t,
                            onSelected: (_) => ref
                                .read(feedbackDraftProvider.notifier)
                                .setType(t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextField(
                        controller: _messageController,
                        maxLines: 5,
                        maxLength: 1500,
                        onChanged: ref
                            .read(feedbackDraftProvider.notifier)
                            .setMessage,
                        decoration: InputDecoration(
                          labelText: 'Message',
                          hintText: 'Describe your question or issue...',
                          alignLabelWithHint: true,
                          errorText: hasTypedMsg && !msgValidation.isValid
                              ? msgValidation.errorMessage
                              : null,
                          border: const OutlineInputBorder(
                            borderRadius: AppRadii.roundedInput,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        onChanged:
                            ref.read(feedbackDraftProvider.notifier).setEmail,
                        decoration: InputDecoration(
                          labelText: 'Your email (optional)',
                          helperText: "Only needed if you'd like a reply",
                          errorText: emailValidation.isValid
                              ? null
                              : emailValidation.error,
                          border: const OutlineInputBorder(
                            borderRadius: AppRadii.roundedInput,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: AppRadii.roundedCard,
                          border: Border.all(color: doc.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            AppSwitch(
                              title: 'Include app and device info',
                              value: draft.includeDiagnostics,
                              onChanged: ref
                                  .read(feedbackDraftProvider.notifier)
                                  .setIncludeDiagnostics,
                            ),
                            InkWell(
                              onTap: () => setState(
                                () => _diagnosticsExpanded =
                                    !_diagnosticsExpanded,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xs,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Text(
                                      "What's included",
                                      style: AppTypography.labelMd.copyWith(
                                        color: colors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Icon(
                                      _diagnosticsExpanded
                                          ? Symbols.expand_less_rounded
                                          : Symbols.expand_more_rounded,
                                      size: 18,
                                      color: colors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_diagnosticsExpanded) ...<Widget>[
                              const SizedBox(height: AppSpacing.xs),
                              for (final String line in diagnosticsLines)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.xs,
                                  ),
                                  child: Text(
                                    line,
                                    style: AppTypography.bodySm.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const InfoBanner(
                        icon: Icon(Symbols.mail_rounded),
                        title: 'Opens in your email app',
                        subtitle:
                            'Doc Scanner has no server that receives feedback. Sending opens your email app with your message ready to send.',
                        subtitleMaxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: doc.hairline)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (!canSend && disabledReason != null) ...<Widget>[
                      Text(
                        disabledReason,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySm.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    PrimaryButton(
                      label: 'Send feedback',
                      onPressed: canSend
                          ? () => _sendFeedback(draft, diagnosticsLines)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
