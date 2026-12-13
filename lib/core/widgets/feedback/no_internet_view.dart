import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/primary_button.dart';

/// Full-page offline error view with cloud-off icon and retry spinner action.
class NoInternetView extends StatefulWidget {
  const NoInternetView({super.key, this.onRetry});

  final Future<void> Function()? onRetry;

  @override
  State<NoInternetView> createState() => _NoInternetViewState();
}

class _NoInternetViewState extends State<NoInternetView> {
  bool _retrying = false;

  Future<void> _handleRetry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      if (widget.onRetry != null) {
        await widget.onRetry!();
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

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
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: docColors.goldTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Symbols.cloud_off_rounded,
                size: 40,
                color: docColors.goldText,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'No internet connection',
              style: AppTypography.headlineMd.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Check your connection and try again.',
              style: AppTypography.bodyMd.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: 200,
              child: PrimaryButton(
                label: 'Try again',
                isLoading: _retrying,
                onPressed: _handleRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
