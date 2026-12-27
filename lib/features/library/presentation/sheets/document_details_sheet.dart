import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/chips/tag_chip.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../home/application/home_providers.dart';
import '../../../home/application/library_store.dart';
import '../../../home/presentation/sheets/document_options_sheet.dart';
import '../../../home/presentation/sheets/move_to_folder_sheet.dart';
import '../../../tags/application/tags_store.dart';
import '../../../tags/domain/tag.dart';
import '../../../tags/presentation/sheets/tag_picker_sheet.dart';
import '../../domain/document_details.dart';
import '../../../../core/storage/page_file_probe.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../settings/application/settings_provider.dart';
import '../../../settings/domain/app_settings.dart';
import '../../application/document_files_provider.dart';
import '../widgets/document_thumbnail.dart';

/// Tall bottom sheet showing full metadata, tags, and quick actions for a [ScanDocument].
class LibraryDocumentDetailsSheet extends ConsumerStatefulWidget {
  const LibraryDocumentDetailsSheet({super.key, required this.document});

  final ScanDocument document;

  static Future<void> show(
    BuildContext context, {
    required ScanDocument document,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      isScrollControlled: true,
      child: LibraryDocumentDetailsSheet(document: document),
    );
  }

  @override
  ConsumerState<LibraryDocumentDetailsSheet> createState() =>
      _LibraryDocumentDetailsSheetState();
}

class _LibraryDocumentDetailsSheetState
    extends ConsumerState<LibraryDocumentDetailsSheet> {
  late final Future<PageFilesReport?> _filesRead = ref.read(
    documentFilesReaderProvider,
  )(widget.document.id);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PageFilesReport?>(future: _filesRead, builder: _build);
  }

  Widget _build(
    BuildContext context,
    AsyncSnapshot<PageFilesReport?> filesRead,
  ) {
    final DocColors docColors = context.docColors;
    final LibraryState library = ref.watch(libraryStoreProvider);
    final ScanDocument current = library.documents.firstWhere(
      (ScanDocument d) => d.id == widget.document.id,
      orElse: () => widget.document,
    );
    final String? folderName = current.folderId == null
        ? null
        : library.folders
              .where((ScanFolder f) => f.id == current.folderId)
              .map((ScanFolder f) => f.name)
              .firstOrNull;

    final List<Tag> allTags = ref.watch(tagsStoreProvider).tags;
    final List<Tag> docTags = <Tag>[
      for (final Tag t in allTags)
        if (current.tagIds.contains(t.id)) t,
    ];

    final PageFilesReport? files = filesRead.data;
    final int unreadable = files == null
        ? 0
        : files.unreadablePages +
              (current.pageCount - files.pageCount).clamp(0, current.pageCount);

    final List<DocumentDetailsGroup> groups = buildDocumentDetails(
      document: current,
      folderName: folderName,
      tags: docTags,
      dates: ref.watch(appDateFormatterProvider),
      now: ref.watch(libraryClockProvider)(),
      files: files,
      showPath: ref.watch(
        settingsProvider.select((AppSettings s) => s.folderNavigationPath),
      ),
    );

    final double maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              0,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 48,
                  height: 62,
                  child: DocumentThumbnail(
                    documentId: current.id,
                    modifiedAt: current.modifiedAt,
                    placeholder: MockDocumentPage(
                      variant: current.thumbnailVariant,
                      showPdfBadge: false,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        current.title,
                        style: AppTypography.headlineSm.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      const StatusChip(label: 'PDF'),
                    ],
                  ),
                ),
                // Leaves room for the sheet's close button.
                const SizedBox(width: 48),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (filesRead.hasError || unreadable > 0) ...<Widget>[
                    InfoBanner(
                      isWarning: true,
                      icon: const Icon(Symbols.warning_amber_rounded),
                      title: 'Some page files cannot be read',
                      subtitle: filesRead.hasError
                          ? 'The files of this document could not be checked.'
                          : '$unreadable of ${current.pageCount} '
                                '${current.pageCount == 1 ? 'page is' : 'pages are'} '
                                'missing or damaged.',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  for (final DocumentDetailsGroup group in groups.where(
                    (DocumentDetailsGroup g) => g.title != 'Tags',
                  )) ...<Widget>[
                    Text(
                      group.title,
                      style: AppTypography.labelSm.copyWith(
                        color: context.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      decoration: BoxDecoration(
                        color: docColors.surfaceSubdued,
                        borderRadius: AppRadii.roundedCard,
                      ),
                      child: Column(
                        children: <Widget>[
                          for (
                            int i = 0;
                            i < group.rows.length;
                            i++
                          ) ...<Widget>[
                            if (i > 0) const SizedBox(height: AppSpacing.xs),
                            _DetailRowTile(row: group.rows[i]),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Tags',
                        style: AppTypography.labelSm.copyWith(
                          color: context.mutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: () => TagPickerSheet.show(
                          context,
                          docIds: <String>{current.id},
                        ),
                        child: const Text('Edit tags'),
                      ),
                    ],
                  ),
                  if (docTags.isEmpty)
                    Text(
                      'No tags assigned',
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                      ),
                    )
                  else
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        for (final Tag t in docTags)
                          TagChip(name: t.name, colorKey: t.colorKey),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: SecondaryButton(
                      label: 'Rename',
                      onPressed: () {
                        final NavigatorState nav = Navigator.of(context);
                        nav.pop();
                        DocumentOptionsSheet.showRenameDialog(
                          nav.context,
                          document: current,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: SecondaryButton(
                      label: 'Move',
                      onPressed: () {
                        final NavigatorState nav = Navigator.of(context);
                        nav.pop();
                        MoveToFolderSheet.show(
                          nav.context,
                          documentIds: <String>{current.id},
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRowTile extends StatelessWidget {
  const _DetailRowTile({required this.row});

  final DocumentDetailRow row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              row.label,
              style: AppTypography.bodySm.copyWith(color: context.mutedText),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: Text(
              row.value,
              textAlign: TextAlign.end,
              style: AppTypography.bodySm.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (row.copyable) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            IconCircleButton(
              icon: const Icon(Symbols.content_copy_rounded, size: 18),
              tooltip: 'Copy path',
              size: 36,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: row.value));
                if (context.mounted) {
                  showAppSnackbar(context: context, message: 'Path copied');
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}
