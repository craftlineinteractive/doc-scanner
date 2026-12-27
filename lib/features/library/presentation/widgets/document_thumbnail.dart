import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../application/thumbnail_provider.dart';

/// The document's real first page, or [placeholder] while there is none.
class DocumentThumbnail extends ConsumerWidget {
  const DocumentThumbnail({
    super.key,
    required this.documentId,
    required this.modifiedAt,
    required this.placeholder,
  });

  final String documentId;
  final DateTime modifiedAt;
  final Widget placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(thumbnailRepositoryProvider) == null) return placeholder;
    final Uint8List? jpeg = ref
        .watch(
          documentThumbnailProvider((
            documentId: documentId,
            modifiedAt: modifiedAt,
          )),
        )
        .value;
    if (jpeg == null) return placeholder;
    return AspectRatio(
      aspectRatio: 0.707,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: AppRadii.roundedSm,
          boxShadow: AppShadows.floating,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.memory(
          jpeg,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => placeholder,
        ),
      ),
    );
  }
}
