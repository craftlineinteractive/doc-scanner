import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/settings_sub_providers.dart';
import '../../domain/email_rules.dart';

/// Settings sub-screen managing saved "Send to Email" recipient addresses.
class SavedEmailsScreen extends ConsumerStatefulWidget {
  const SavedEmailsScreen({super.key, this.initialState});

  final String? initialState;

  @override
  ConsumerState<SavedEmailsScreen> createState() => _SavedEmailsScreenState();
}

class _SavedEmailsScreenState extends ConsumerState<SavedEmailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialState == 'add') {
        _showAddDialog();
      }
    });
  }

  Future<void> _showAddDialog() async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _AddEmailDialog(),
    );
  }

  void _deleteEmail(SavedEmail email, List<SavedEmail> snapshot) {
    final SavedEmailsNotifier notifier = ref.read(savedEmailsProvider.notifier);
    notifier.delete(email.id);
    showAppSnackbar(
      context: context,
      message: 'Removed ${email.address}',
      onUndo: () => notifier.restore(snapshot),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final List<SavedEmail> rawEmails = ref.watch(savedEmailsProvider);
    final List<SavedEmail> emails = widget.initialState == 'empty'
        ? const <SavedEmail>[]
        : rawEmails;
    final bool atLimit = emails.length >= SavedEmailLimits.maxSavedEmails;

    return Scaffold(
      appBar: BackTitleBar(
        title: 'Send to Email',
        subtitle: '${emails.length} of ${SavedEmailLimits.maxSavedEmails} saved',
        actions: <Widget>[
          IconCircleButton(
            icon: const Icon(Symbols.add_rounded),
            tooltip: atLimit ? 'Maximum 10 addresses reached' : 'Add email',
            onPressed: atLimit ? null : _showAddDialog,
          ),
        ],
      ),
      body: emails.isEmpty
          ? Center(
              child: EmptyState(
                showScanHints: false,
                illustration: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: docColors.primaryTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.mail_rounded,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: 'No saved email addresses',
                description:
                    'Save frequent recipients to send documents in one tap.',
                action: PrimaryButton(
                  label: 'Add email',
                  onPressed: _showAddDialog,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              itemCount: emails.length + (atLimit ? 2 : 1),
              itemBuilder: (BuildContext context, int index) {
                if (atLimit && index == 0) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: InfoBanner(
                      icon: Icon(Symbols.info_rounded),
                      title: 'Address limit reached',
                      subtitle:
                          'You can save up to ${SavedEmailLimits.maxSavedEmails} addresses.',
                    ),
                  );
                }
                final int emailIdx = atLimit ? index - 1 : index;
                if (emailIdx >= emails.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'Tap an address to set it as default. Swipe or tap delete to remove.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  );
                }
                final SavedEmail email = emails[emailIdx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Dismissible(
                    key: ValueKey<String>(email.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: docColors.destructiveTint,
                        borderRadius: AppRadii.roundedCard,
                      ),
                      child: Icon(
                        Symbols.delete_rounded,
                        color: docColors.destructive,
                      ),
                    ),
                    onDismissed: (_) => _deleteEmail(email, emails),
                    child: Material(
                      color: Theme.of(context).cardTheme.color,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadii.roundedCard,
                        side: BorderSide(color: docColors.hairline),
                      ),
                      child: InkWell(
                        borderRadius: AppRadii.roundedCard,
                        onTap: email.isDefault
                            ? null
                            : () {
                                ref
                                    .read(savedEmailsProvider.notifier)
                                    .makeDefault(email.id);
                                showAppSnackbar(
                                  context: context,
                                  message:
                                      '${email.address} set as default',
                                );
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Symbols.mail_rounded,
                                size: 22,
                                color: email.isDefault
                                    ? Theme.of(context).colorScheme.primary
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  email.address,
                                  style: AppTypography.bodyLg.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    fontWeight: email.isDefault
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (email.isDefault) ...<Widget>[
                                const StatusChip(
                                  label: 'Default',
                                  variant: StatusChipVariant.primary,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                              ],
                              IconCircleButton(
                                icon: Icon(
                                  Symbols.delete_outline_rounded,
                                  color: docColors.destructive,
                                ),
                                tooltip: 'Delete ${email.address}',
                                onPressed: () => _deleteEmail(email, emails),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _AddEmailDialog extends ConsumerStatefulWidget {
  const _AddEmailDialog();

  @override
  ConsumerState<_AddEmailDialog> createState() => _AddEmailDialogState();
}

class _AddEmailDialogState extends ConsumerState<_AddEmailDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _submitError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String? err = ref
        .read(savedEmailsProvider.notifier)
        .add(_controller.text);
    if (err != null) {
      setState(() => _submitError = err);
      return;
    }
    Navigator.of(context).pop();
    showAppSnackbar(context: context, message: 'Email address saved');
  }

  @override
  Widget build(BuildContext context) {
    final String raw = _controller.text;
    final EmailValidationResult validation = validateEmail(raw);
    final String? helperError =
        _submitError ?? (raw.isEmpty ? null : validation.error);

    return AppDialog(
      title: 'Add email address',
      content: AppTextField(
        controller: _controller,
        hintText: 'name@example.com',
        autofocus: true,
        keyboardType: TextInputType.emailAddress,
        errorText: helperError,
        onChanged: (_) => setState(() => _submitError = null),
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: 'Add',
          onPressed: validation.isValid ? _submit : null,
        ),
      ],
    );
  }
}
