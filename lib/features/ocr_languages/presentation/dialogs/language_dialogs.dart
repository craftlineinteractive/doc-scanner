import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../application/ocr_language_providers.dart';
import '../../domain/ocr_language.dart';

/// User selection from [MobileDataDownloadDialog].
enum MobileDataDownloadChoice { cancel, waitForWifi, download }

/// Prompts the user before downloading an OCR pack over mobile data.
class MobileDataDownloadDialog {
  MobileDataDownloadDialog._();

  static Future<MobileDataDownloadChoice?> show(
    BuildContext context,
    OcrLanguage language,
  ) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final Color primary = Theme.of(context).colorScheme.primary;

    return AppDialog.show<MobileDataDownloadChoice>(
      context: context,
      title: 'Download over mobile data?',
      content: Text(
        '${language.englishName} is ${language.sizeMb} MB. '
        'Wi-Fi is not connected.',
        style: AppTypography.bodyMd.copyWith(color: onSurface),
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          color: muted,
          onPressed: () =>
              Navigator.of(context).pop(MobileDataDownloadChoice.cancel),
        ),
        TextActionButton(
          label: 'Wait for Wi-Fi',
          color: muted,
          onPressed: () =>
              Navigator.of(context).pop(MobileDataDownloadChoice.waitForWifi),
        ),
        TextActionButton(
          label: 'Download',
          color: primary,
          onPressed: () =>
              Navigator.of(context).pop(MobileDataDownloadChoice.download),
        ),
      ],
    );
  }
}

/// Confirmation dialog before removing a downloaded offline language model.
class DeleteLanguageDialog {
  DeleteLanguageDialog._();

  static Future<bool?> show(BuildContext context, OcrLanguage language) {
    return ConfirmDialog.show(
      context: context,
      title: 'Delete ${language.englishName}?',
      message:
          'You can download it again anytime. '
          'Scans already extracted are not affected.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
  }
}

/// Starts download/update for [language], prompting for mobile data if needed.
Future<void> triggerLanguageDownloadWithPrompt(
  BuildContext context,
  WidgetRef ref,
  OcrLanguage language, {
  bool isUpdate = false,
}) async {
  final OcrLanguagesController controller = ref.read(
    ocrLanguagesProvider.notifier,
  );
  final DownloadAttemptResult result = isUpdate
      ? controller.update(language.code)
      : controller.download(language.code);

  if (result != DownloadAttemptResult.needsMobileDataConfirm ||
      !context.mounted) {
    return;
  }

  final MobileDataDownloadChoice? choice = await MobileDataDownloadDialog.show(
    context,
    language,
  );
  if (choice == MobileDataDownloadChoice.download) {
    if (isUpdate) {
      controller.update(language.code, bypassWifiOnly: true);
    } else {
      controller.download(language.code, bypassWifiOnly: true);
    }
  }
}
