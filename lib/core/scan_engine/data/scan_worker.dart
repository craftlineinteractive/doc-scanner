import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import '../domain/crop/flatten_request.dart';
import '../domain/edges/page_edge_finder.dart';
import '../domain/image_header.dart';
import '../domain/look/page_look.dart';
import '../domain/scan_failure.dart';
import '../domain/scan_request.dart';
import 'image_loader.dart';
import 'native_scope.dart';

/// Work sent to the worker isolate.
sealed class WorkerJob {
  const WorkerJob();
}

final class LoadJob extends WorkerJob {
  const LoadJob(this.source, this.target, [this.look = PageLook.original]);
  final ImageSource source;
  final ScanTarget target;
  final PageLook look;
}

final class FindEdgesJob extends WorkerJob {
  const FindEdgesJob(
    this.source,
    this.effort, {
    required this.refine,
    required this.withDetail,
  });
  final ImageSource source;
  final EdgeEffort effort;
  final bool refine;
  final bool withDetail;
}

final class FlattenJob extends WorkerJob {
  const FlattenJob(this.request);
  final FlattenRequest request;
}

final class InspectJob extends WorkerJob {
  const InspectJob(this.source);
  final ImageSource source;
}

/// Three bytes a pixel (red, green, blue) to JPEG.
final class PixelsToJpegJob extends WorkerJob {
  const PixelsToJpegJob(this.rgb, this.width, this.height, this.quality);
  final Uint8List rgb;
  final int width;
  final int height;
  final int quality;
}

/// Test-only jobs that prove time limits and recovery.
final class StallJob extends WorkerJob {
  const StallJob(this.millis);
  final int millis;
}

final class CrashJob extends WorkerJob {
  const CrashJob();
}

/// Number of native images still held by the worker.
final class LiveImagesJob extends WorkerJob {
  const LiveImagesJob();
}

typedef JobMessage = ({int id, WorkerJob job});
typedef CancelMessage = ({int cancelId});
typedef JobReply = ({int id, Object? value, ScanFailure? failure});

/// Entry point of the worker. Runs one job at a time and listens for cancel
/// messages between the stages of a job.
Future<void> scanWorkerMain(SendPort toMain) async {
  final ReceivePort inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  final Set<int> cancelled = <int>{};
  Future<void> last = Future<void>.value();

  inbox.listen((Object? message) {
    if (message case (cancelId: final int id)) {
      cancelled.add(id);
      return;
    }
    if (message case (id: final int id, job: final WorkerJob job)) {
      last = last.then((_) async {
        Future<void> checkpoint() async {
          // Lets a waiting cancel message arrive.
          await Future<void>.delayed(Duration.zero);
          if (cancelled.contains(id)) {
            throw const ScanException(ScanFailure.cancelled);
          }
        }

        JobReply reply;
        try {
          final Object? value = await _run(job, checkpoint);
          reply = (id: id, value: value, failure: null);
        } on ScanException catch (e) {
          reply = (id: id, value: null, failure: e.failure);
        } on _Crash {
          Isolate.exit();
        } catch (_) {
          // The message could contain a path, so only the kind is passed on.
          reply = (id: id, value: null, failure: ScanFailure.internal);
        }
        cancelled.remove(id);
        toMain.send(reply);
      });
    }
  });
}

class _Crash implements Exception {
  const _Crash();
}

Future<Object?> _run(WorkerJob job, Future<void> Function() checkpoint) async {
  switch (job) {
    case LoadJob(
      :final ImageSource source,
      :final ScanTarget target,
      :final PageLook look,
    ):
      final EngineImage image = await loadImage(
        source,
        target,
        checkpoint,
        look: look,
      );
      return (
        bytes: TransferableTypedData.fromList(<Uint8List>[image.jpeg]),
        image: EngineImage(
          jpeg: Uint8List(0),
          width: image.width,
          height: image.height,
          sourceFormat: image.sourceFormat,
          sourceWidth: image.sourceWidth,
          sourceHeight: image.sourceHeight,
          timings: image.timings,
        ),
      );
    case FindEdgesJob():
      return findEdges(
        job.source,
        job.effort,
        checkpoint,
        refine: job.refine,
        withDetail: job.withDetail,
      );
    case FlattenJob(:final FlattenRequest request):
      final FlatPage page = await flattenPage(request, checkpoint);
      return (
        bytes: TransferableTypedData.fromList(<Uint8List>[page.jpeg]),
        page: page.withJpeg(Uint8List(0)),
      );
    case PixelsToJpegJob():
      requireNativeLibrary();
      return TransferableTypedData.fromList(<Uint8List>[
        pixelsToJpeg(job.rgb, job.width, job.height, job.quality),
      ]);
    case InspectJob(:final ImageSource source):
      final ImageHeader h = requireHeader(readSource(source));
      // The profile can be large and nobody outside needs it.
      return ImageHeader(
        format: h.format,
        width: h.width,
        height: h.height,
        byteLength: h.byteLength,
        orientation: h.orientation,
        channels: h.channels,
        bitDepth: h.bitDepth,
        isProgressive: h.isProgressive,
        isComplete: h.isComplete,
      );
    case StallJob(:final int millis):
      final Stopwatch watch = Stopwatch()..start();
      while (watch.elapsedMilliseconds < millis) {
        await checkpoint();
      }
      return null;
    case CrashJob():
      throw const _Crash();
    case LiveImagesJob():
      return NativeScope.live;
  }
}
