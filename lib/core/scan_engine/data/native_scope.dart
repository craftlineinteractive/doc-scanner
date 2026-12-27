import 'package:dartcv4/dartcv.dart' as cv;

/// Owns native images and frees them on every way out of a stage.
class NativeScope {
  final List<cv.Mat> _open = <cv.Mat>[];

  /// Images alive in all scopes of this isolate; 0 when nothing is running.
  static int live = 0;

  cv.Mat keep(cv.Mat mat) {
    _open.add(mat);
    live++;
    return mat;
  }

  /// Frees one image early, to keep the peak low.
  void free(cv.Mat mat) {
    if (_open.remove(mat)) {
      live--;
      mat.dispose();
    }
  }

  void close() {
    while (_open.isNotEmpty) {
      free(_open.last);
    }
  }
}
