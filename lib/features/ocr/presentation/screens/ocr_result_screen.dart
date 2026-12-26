import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../ocr_languages/application/ocr_language_providers.dart';
import '../../../ocr_languages/domain/ocr_language.dart';
import '../../../ocr_languages/presentation/sheets/language_picker_sheet.dart';
import '../../application/ocr_providers.dart';
import '../widgets/ocr_content_card.dart';
import '../widgets/ocr_summary_card.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';

/// Extracted OCR text view with editing and copy/share capabilities matching Frame 11.
class OcrResultScreen extends ConsumerStatefulWidget {
  const OcrResultScreen({super.key, this.initialState = 'default'});

  final String initialState;

  @override
  ConsumerState<OcrResultScreen> createState() => _OcrResultScreenState();
}

class _OcrResultScreenState extends ConsumerState<OcrResultScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialState == 'editing') {
        ref.read(ocrProvider.notifier).setEditing(true);
      } else if (widget.initialState == 'preview') {
        ref.read(ocrProvider.notifier).setOriginalPreviewOpen(true);
      }
    });
  }

  void _copyToClipboard() {
    showAppSnackbar(context: context, message: 'Copied to Clipboard!');
  }

  @override
  Widget build(BuildContext context) {
    final OcrState state = ref.watch(ocrProvider);
    final OcrLanguage selectedLanguage = ref.watch(selectedOcrLanguageProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: 'Extracted Text',
        onBack: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.home),
        actions: <Widget>[
          IconCircleButton(
            icon: const Icon(Symbols.content_copy_rounded),
            onPressed: _copyToClipboard,
            tooltip: 'Copy text',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Main content
            Expanded(
              child: state.result.text.isEmpty && !state.isEditing
                  ? const EmptyState(
                      primaryIcon: Symbols.document_scanner_rounded,
                      title: 'No extracted text yet',
                      description:
                          'Scan a page in OCR Text mode or run To Text on a document to edit text here.',
                      showScanHints: false,
                    )
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: <Widget>[
                          OcrSummaryCard(
                            result: state.result,
                            isExpanded: state.originalPreviewOpen,
                            languageName: selectedLanguage.englishName,
                            onLanguageTap: () =>
                                LanguagePickerSheet.show(context),
                            onToggleExpand: () {
                              ref
                                  .read(ocrProvider.notifier)
                                  .toggleOriginalPreview();
                            },
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: OcrContentCard(
                              text: state.result.text,
                              isEditing: state.isEditing,
                              onToggleEdit: () {
                                ref.read(ocrProvider.notifier).toggleEditing();
                              },
                              onSaveText: (String newText) {
                                ref
                                    .read(ocrProvider.notifier)
                                    .updateText(newText);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
            ),

            // Fixed Bottom Action Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: SecondaryButton(
                      label: 'Copy',
                      icon: const Icon(Symbols.content_copy_rounded),
                      onPressed: _copyToClipboard,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Share',
                      icon: const Icon(Symbols.share_rounded),
                      onPressed: () {
                        showStubNotice(context, StubKind.share, 'Share');
                      },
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
