import 'dart:io';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/theme/app_radii.dart';
import '../../domain/viewer_page.dart';

/// A saved page in the size it needs on screen, never the full picture for a
/// small tile.
class PagePictureView extends StatelessWidget {
  const PagePictureView({
    super.key,
    required this.picture,
    required this.label,
    this.pixelWidth = 1800,
    this.fit = BoxFit.contain,
  });

  final PagePicture picture;
  final String label;
  final int pixelWidth;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final String? path = picture.path;
    return AspectRatio(
      aspectRatio: (picture.aspect ?? 0.707).clamp(0.2, 5),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: AppRadii.roundedSm,
        ),
        clipBehavior: Clip.antiAlias,
        child: path == null
            ? null
            : Image(
                image: ResizeImage(
                  FileImage(File(path)),
                  width: pixelWidth,
                  policy: ResizeImagePolicy.fit,
                ),
                fit: fit,
                gaplessPlayback: true,
                semanticLabel: label,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Symbols.broken_image_rounded,
                    color: Colors.black45,
                    size: 32,
                    semanticLabel: 'This page cannot be shown',
                  ),
                ),
              ),
      ),
    );
  }
}
