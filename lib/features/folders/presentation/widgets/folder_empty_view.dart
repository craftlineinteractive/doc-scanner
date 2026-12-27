import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/brand/illustration_frame.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../home/presentation/sheets/add_document_sheet.dart';

/// Empty-state body shown when a folder contains no documents.
class FolderEmptyView extends StatelessWidget {
  const FolderEmptyView({super.key, required this.folder});

  final ScanFolder folder;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final (Color accent, _) = FolderStyleTokens.resolveColors(
      folder.categoryColorKey,
      docColors,
    );

    return EmptyState(
      showScanHints: false,
      footerText: null,
      illustration: IllustrationFrame(
        maxSize: 120,
        minSize: 84,
        child: Icon(Symbols.folder_open_rounded, size: 56, color: accent),
      ),
      title: 'This folder is empty',
      description: 'Scan or import documents into ${folder.name}',
      action: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Row(
          children: <Widget>[
            Expanded(
              child: PrimaryButton(
                label: 'Scan',
                icon: const Icon(Symbols.photo_camera_rounded, size: 18),
                onPressed: () =>
                    context.push('${AppRoutes.camera}?folder=${folder.id}'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SecondaryButton(
                label: 'Import',
                icon: const Icon(Symbols.add_rounded, size: 18),
                onPressed: () =>
                    AddDocumentSheet.show(context, folderId: folder.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
