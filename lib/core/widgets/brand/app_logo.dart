import 'dart:async';

import 'package:flutter/material.dart';
import '../../constants/app_assets.dart';

const ExactAssetImage _logoImage = ExactAssetImage(AppAssets.appLogo);

/// Decodes the logo into the image cache, so the splash screen shows it in its
/// first frame, right after Android's launch screen.
Future<void> warmUpAppLogo() {
  final Completer<void> done = Completer<void>();
  final ImageStream stream = _logoImage.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (ImageInfo image, _) {
      image.dispose();
      stream.removeListener(listener);
      if (!done.isCompleted) done.complete();
    },
    onError: (Object error, StackTrace? stackTrace) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.completeError(error, stackTrace);
    },
  );
  stream.addListener(listener);
  return done.future;
}

/// The app icon artwork on a rounded tile, matching the launcher icon.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96.0});

  /// Corner radius as a share of [size]; `tool/generate_app_icons.py` uses the
  /// same value for the launch screen.
  static const double _cornerShare = 0.24;

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Doc Scanner logo',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * _cornerShare),
        child: Image(
          image: _logoImage,
          width: size,
          height: size,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
