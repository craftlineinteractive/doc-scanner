import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/cards/option_card.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../import_export/presentation/flows/import_flows.dart';
import '../../../onboarding/application/permissions_provider.dart';

/// Bottom modal sheet providing ingestion actions (Gallery, PDF as Image, Files).
class AddDocumentSheet extends ConsumerWidget {
  const AddDocumentSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => const AddDocumentSheet(),
    );
  }

  void _runAfterClosing(
    BuildContext context,
    Future<void> Function(BuildContext hostContext) action,
  ) {
    final NavigatorState navigator = Navigator.of(context);
    navigator.pop();
    action(navigator.context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;
    final bool photosDenied = ref.watch(permissionsProvider).isPhotosDenied;

    return AppBottomSheet(
      title: 'Add Document',
      subtitle: 'Choose how you\'d like to add documents to Doc Scanner',
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Option 1: Gallery
          OptionCard(
            title: 'From Gallery',
            subtitle: 'Import photos and existing images from device storage',
            tag: 'Fast',
            tagColor: docColors.success,
            icon: const Icon(Symbols.photo_library_rounded),
            iconColor: Theme.of(context).colorScheme.primary,
            iconBackgroundColor: docColors.primaryTint,
            onTap: () => _runAfterClosing(context, runImportGalleryFlow),
          ),
          if (photosDenied) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            const InfoBanner(
              icon: Icon(Symbols.photo_library_rounded),
              isWarning: true,
              title: 'Photo access is off',
              subtitle: 'Photo access is off. Allow access to import images.',
              subtitleMaxLines: 2,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),

          // Option 2: PDF as Image
          OptionCard(
            title: 'PDF as Image',
            subtitle:
                'Convert & extract pages from existing PDF files as photos',
            icon: const Icon(Symbols.filter_frames_rounded),
            iconColor: docColors.categoryOrange,
            iconBackgroundColor: docColors.categoryOrangeTint,
            onTap: () => _runAfterClosing(context, runPdfAsImageFlow),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Option 3: Import Documents
          OptionCard(
            title: 'Import Documents',
            subtitle: 'Browse files, cloud storage, Google Drive, or Word docs',
            tag: 'PDF, Word',
            tagColor: docColors.categoryOrange,
            icon: const Icon(Symbols.cloud_upload_rounded),
            iconColor: docColors.success,
            iconBackgroundColor: docColors.successTint,
            onTap: () => _runAfterClosing(context, runImportFilesFlow),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Footer note and cancel button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Icon(
                      Symbols.auto_awesome_rounded,
                      color: Theme.of(context).colorScheme.primary,
                      size: 16,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'AI auto-cropping active for all imports',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextActionButton(
                label: AppStrings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
