import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/scan_engine/domain/scan_failure.dart';
import '../../../../core/scan_engine/domain/scan_failure_message.dart';
import '../../../../core/widgets/feedback/app_error_view.dart';
import '../../application/page_look_provider.dart';

/// A real page with its filter. The last picture stays until the next one is
/// ready.
class LookedPageView extends ConsumerStatefulWidget {
  const LookedPageView({
    super.key,
    required this.picture,
    this.fit = BoxFit.contain,
  });

  final LookedPage picture;
  final BoxFit fit;

  @override
  ConsumerState<LookedPageView> createState() => _LookedPageViewState();
}

class _LookedPageViewState extends ConsumerState<LookedPageView> {
  Uint8List? _last;

  @override
  Widget build(BuildContext context) {
    final bool isSmall = widget.picture.isSmall;
    final AsyncValue<Uint8List> state = ref.watch(
      lookedPageProvider(widget.picture),
    );
    final Object? error = state.error;
    if (error != null) {
      if (isSmall) {
        return const Center(child: Icon(Symbols.broken_image_rounded));
      }
      return SingleChildScrollView(
        child: AppErrorView.fromFailure(
          error is ScanException
              ? appFailureFor(error.failure)
              : const AppFailure.unknown(),
          onRetry: () {
            ref.invalidate(flatPreviewProvider(widget.picture.cut));
            ref.invalidate(lookedPageProvider(widget.picture));
          },
        ),
      );
    }
    final Uint8List? jpeg = _last = state.value ?? _last;
    if (jpeg == null) {
      return Center(
        child: isSmall
            ? const SizedBox.shrink()
            : const CircularProgressIndicator(),
      );
    }
    return Image.memory(
      jpeg,
      gaplessPlayback: true,
      fit: widget.fit,
      semanticLabel: isSmall ? null : 'Scanned page',
      excludeFromSemantics: isSmall,
    );
  }
}
