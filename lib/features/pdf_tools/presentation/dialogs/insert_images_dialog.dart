import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/inputs/radio_tile.dart';
import '../../domain/images_to_pdf_spec.dart';
import '../../domain/pdf_source.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../sheets/image_picker_sheet.dart';
import '../sheets/pdf_source_picker_sheet.dart';

/// Dialog choosing where selected gallery images are inserted in a PDF.
class InsertImagesDialog extends StatefulWidget {
  const InsertImagesDialog({
    super.key,
    required this.pageCount,
    this.initialAfterPageError = false,
  });

  final int pageCount;
  final bool initialAfterPageError;

  static Future<int?> show(
    BuildContext context, {
    required int pageCount,
    bool initialAfterPageError = false,
  }) {
    return showDialog<int>(
      context: context,
      barrierDismissible: true,
      builder: (_) => InsertImagesDialog(
        pageCount: pageCount,
        initialAfterPageError: initialAfterPageError,
      ),
    );
  }

  @override
  State<InsertImagesDialog> createState() => _InsertImagesDialogState();
}

class _InsertImagesDialogState extends State<InsertImagesDialog> {
  bool _atEnd = true;
  late final TextEditingController _pageController;

  @override
  void initState() {
    super.initState();
    _atEnd = !widget.initialAfterPageError;
    _pageController = TextEditingController(
      text: widget.initialAfterPageError ? '99' : '1',
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String? _pageError() {
    if (_atEnd) return null;
    final int? val = int.tryParse(_pageController.text.trim());
    if (val == null || val < 1 || val > widget.pageCount) {
      return 'Enter a page from 1 to ${widget.pageCount}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final String? err = _pageError();
    return AppDialog(
      title: 'Insert images',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          RadioTile<bool>(
            title: 'At the end',
            value: true,
            groupValue: _atEnd,
            onChanged: (bool? v) {
              if (v != null) setState(() => _atEnd = v);
            },
          ),
          RadioTile<bool>(
            title: 'After page',
            value: false,
            groupValue: _atEnd,
            onChanged: (bool? v) {
              if (v != null) setState(() => _atEnd = v);
            },
          ),
          if (!_atEnd) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            AppTextField(
              controller: _pageController,
              label: 'Page number',
              keyboardType: TextInputType.number,
              errorText: err,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          color: AppColors.textMuted,
          onPressed: () => Navigator.of(context).pop(),
        ),
        SizedBox(
          width: 110,
          child: PrimaryButton(
            label: 'Insert',
            onPressed: err == null
                ? () {
                    final int pos = _atEnd
                        ? widget.pageCount
                        : int.parse(_pageController.text.trim());
                    Navigator.of(context).pop(pos);
                  }
                : null,
          ),
        ),
      ],
    );
  }
}

/// Runs the Add Gallery Images to PDF flow.
Future<void> runAddImagesToPdfFlow(
  BuildContext context,
  WidgetRef ref, {
  PdfSource? source,
}) async {
  final PdfSource? target =
      source ?? await PdfSourcePickerSheet.pickSingle(context);
  if (target == null || !context.mounted) return;

  final List<ImageItem>? images = await ImagePickerSheet.pick(context);
  if (images == null || images.isEmpty || !context.mounted) return;

  final int? afterPage = await InsertImagesDialog.show(
    context,
    pageCount: target.pageCount,
  );
  if (afterPage == null || !context.mounted) return;

  final int count = images.length;
  final String where = afterPage == target.pageCount
      ? 'at the end'
      : 'after page $afterPage';
  await SimulatedJobDialog.run(
    context,
    ref,
    label: 'Adding pages...',
    pageCount: target.pageCount + count,
    result: ToolResult(
      title: 'Pages added',
      fileNames: <String>[target.name],
      sizeLabel: target.sizeLabel,
      pageCount: target.pageCount + count,
      extraLine: '$count ${count == 1 ? 'image' : 'images'} added $where',
    ),
  );
}
