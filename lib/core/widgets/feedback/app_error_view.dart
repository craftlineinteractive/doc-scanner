import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../errors/app_failure.dart';
import '../../errors/failure_messages.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/primary_button.dart';
import '../buttons/text_action_button.dart';
import 'app_snackbar.dart';

/// Reusable unexpected error view with retry and simulated details copy.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    this.title = 'Something went wrong',
    this.message = 'An unexpected error occurred. Please try again.',
    this.errorCode,
    this.onRetry,
  });

  /// Builds an error view directly from a domain [AppFailure].
  factory AppErrorView.fromFailure(
    AppFailure failure, {
    Key? key,
    VoidCallback? onRetry,
  }) {
    final FailureMessage msg = userMessage(failure);
    return AppErrorView(
      key: key,
      title: msg.title,
      message: msg.body,
      errorCode: msg.code,
      onRetry: onRetry,
    );
  }

  final String title;
  final String message;
  final String? errorCode;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: docColors.destructiveTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Symbols.error_outline_rounded,
                size: 36,
                color: docColors.destructive,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: AppTypography.headlineMd.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: AppTypography.bodyMd.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            if (errorCode != null) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Code: $errorCode',
                style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (onRetry != null)
              SizedBox(
                width: 200,
                child: PrimaryButton(label: 'Try again', onPressed: onRetry),
              ),
            const SizedBox(height: AppSpacing.xs),
            TextActionButton(
              label: 'Copy error details',
              onPressed: () =>
                  showAppSnackbar(context: context, message: 'Details copied'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact inline fallback widget used by ErrorWidget.builder in release builds.
class ReleaseErrorFallback extends StatelessWidget {
  const ReleaseErrorFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.md),
      child: Center(
        child: Text('Unable to display this section.'),
      ),
    );
  }
}
