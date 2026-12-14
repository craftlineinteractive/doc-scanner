import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/images_to_pdf_spec.dart';
import '../../domain/tool_limits.dart';

/// Tall bottom sheet with 3-column mock image grid and numbered selection order.
class ImagePickerSheet extends ConsumerStatefulWidget {
  const ImagePickerSheet({
    super.key,
    this.initialSelectedIds = const <String>[],
    this.existingCount = 0,
  });

  final List<String> initialSelectedIds;
  final int existingCount;

  static Future<List<ImageItem>?> pick(
    BuildContext context, {
    List<String> initialSelectedIds = const <String>[],
    int existingCount = 0,
  }) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<List<ImageItem>>(
      context: context,
      title: 'Choose images',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: ImagePickerSheet(
          initialSelectedIds: initialSelectedIds,
          existingCount: existingCount,
        ),
      ),
    );
  }

  @override
  ConsumerState<ImagePickerSheet> createState() => _ImagePickerSheetState();
}

class _ImagePickerSheetState extends ConsumerState<ImagePickerSheet> {
  late final List<String> _orderedIds = List<String>.from(
    widget.initialSelectedIds,
  );

  void _toggle(String id) {
    setState(() {
      if (_orderedIds.contains(id)) {
        _orderedIds.remove(id);
      } else if (widget.existingCount + _orderedIds.length <
          PdfToolLimits.maxImagesToPdf) {
        _orderedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<ImageItem> images = ref
        .read(pdfToolsRepositoryProvider)
        .getMockImages();
    final int totalSelected = widget.existingCount + _orderedIds.length;
    final bool atLimit = totalSelected >= PdfToolLimits.maxImagesToPdf;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.68,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (atLimit) ...<Widget>[
            const InfoBanner(
              title: 'Image limit reached',
              subtitle: 'You can add up to 100 images',
              icon: Icon(Symbols.info_rounded),
              isWarning: true,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text(
            '${_orderedIds.length} selected',
            style: AppTypography.labelMd.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: images.isEmpty
                ? Center(
                    child: Text(
                      'No images found',
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: AppSpacing.sm,
                          mainAxisSpacing: AppSpacing.sm,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: images.length,
                    itemBuilder: (BuildContext context, int index) {
                      final ImageItem img = images[index];
                      final int order = _orderedIds.indexOf(img.id);
                      final bool selected = order != -1;
                      final MockDocumentVariant variant =
                          MockDocumentVariant.values[index %
                              MockDocumentVariant.values.length];
                      return _ImageGridTile(
                        image: img,
                        orderNumber: selected ? order + 1 : null,
                        variant: variant,
                        onTap: () => _toggle(img.id),
                      );
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              TextActionButton(
                label: 'Take photo',
                onPressed: () {
                  Navigator.of(context).pop();
                  GoRouter.maybeOf(context)?.push(AppRoutes.camera);
                },
              ),
              SizedBox(
                width: 150,
                child: PrimaryButton(
                  label: 'Add (${_orderedIds.length})',
                  onPressed: _orderedIds.isEmpty
                      ? null
                      : () {
                          final Map<String, ImageItem> byId =
                              <String, ImageItem>{
                                for (final ImageItem i in images) i.id: i,
                              };
                          final List<ImageItem> picked = _orderedIds
                              .map((String id) => byId[id])
                              .whereType<ImageItem>()
                              .toList();
                          Navigator.of(context).pop(picked);
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ImageGridTile extends StatelessWidget {
  const _ImageGridTile({
    required this.image,
    required this.orderNumber,
    required this.variant,
    required this.onTap,
  });

  final ImageItem image;
  final int? orderNumber;
  final MockDocumentVariant variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final bool selected = orderNumber != null;

    return Semantics(
      button: true,
      selected: selected,
      label: selected
          ? '${image.name}, selected $orderNumber'
          : image.name,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedCard,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadii.roundedCard,
            border: Border.all(
              color: selected ? primary : docColors.hairline,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              MockDocumentPage(variant: variant),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? primary : Colors.black45,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: selected
                      ? Text(
                          '$orderNumber',
                          style: AppTypography.labelSm.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  color: Colors.black54,
                  child: Text(
                    image.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSm.copyWith(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
