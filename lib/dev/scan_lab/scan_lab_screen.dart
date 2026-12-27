import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/scan_engine/domain/scan_failure.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/buttons/icon_circle_button.dart';
import '../../core/widgets/buttons/primary_button.dart';
import '../../core/widgets/buttons/secondary_button.dart';
import '../../core/widgets/navigation/back_title_bar.dart';
import 'generator/benchmark_list.dart';
import 'generator/scene_spec.dart';
import 'lab_image_view.dart';
import 'scan_lab_runner.dart';

enum _Source {
  tuning('Tuning'),
  heldOut('Held-out'),
  files('My files');

  const _Source(this.label);
  final String label;
}

/// Debug and profile only: runs engine stages on test pages and shows what
/// they did.
class ScanLabScreen extends StatefulWidget {
  const ScanLabScreen({super.key});

  @override
  State<ScanLabScreen> createState() => _ScanLabScreenState();
}

class _ScanLabScreenState extends State<ScanLabScreen> {
  final ScanLabRunner _runner = ScanLabRunner();
  _Source _source = _Source.tuning;
  LabStage _stage = LabStage.preview;
  int _index = 0;
  List<File> _files = <File>[];
  LabInput? _input;
  LabResult? _result;
  bool _showAfter = true;
  bool _outline = true;
  bool _busy = false;
  bool _benchmarking = false;
  String _note = '';

  List<SceneSpec> get _scenes =>
      _source == _Source.heldOut ? kHeldOutScenes : kTuningScenes;
  int get _count => _source == _Source.files ? _files.length : _scenes.length;

  @override
  void initState() {
    super.initState();
    _open(0);
  }

  @override
  void dispose() {
    _benchmarking = false;
    _runner.dispose();
    super.dispose();
  }

  Future<void> _work(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } on ScanException catch (e) {
      _note = 'Failed: ${e.failure.name}';
    } on FileSystemException {
      _note = 'The file could not be read.';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _open(int index) => _work(() async {
    _result = null;
    if (_source == _Source.files) _files = await _runner.files();
    if (_count == 0) {
      _input = null;
      _note = 'Put images in the app cache folder "scan_lab".';
      return;
    }
    _index = index % _count;
    final LabInput input = _source == _Source.files
        ? LabInput(
            name: 'File ${_index + 1}',
            bytes: await _files[_index].readAsBytes(),
          )
        : await _runner.scene(_scenes[_index]);
    _input = input;
    _note = '';
    await _runStage();
  });

  Future<void> _runStage() async {
    final LabInput? input = _input;
    if (input == null) return;
    _result = null;
    final LabResult r = await _runner.run(input, _stage);
    _result = r;
    _note =
        '${input.name}\n'
        '${r.image.sourceWidth} x ${r.image.sourceHeight} to '
        '${r.image.width} x ${r.image.height}, '
        '${r.image.jpeg.length ~/ 1024} KB, ${r.totalMs} ms\n'
        '${r.image.timings.map((t) => '${t.stage} ${(t.micros / 1000).toStringAsFixed(1)}').join(' | ')} ms\n'
        'Peak memory: +${r.peakBytes ~/ 1048576} MB\n'
        'Corners found: not built yet (W2A-2)';
  }

  Future<void> _benchmark() => _work(() async {
    _benchmarking = true;
    final BenchmarkSummary summary = await _runner.benchmark(
      _scenes,
      _stage,
      (int done, int total) {
        if (mounted) setState(() => _note = 'Benchmark: $done of $total');
        return _benchmarking;
      },
    );
    _benchmarking = false;
    _note = summary.toString();
    debugPrint('SCANLAB ${_source.name} ${summary.toString().replaceAll('\n', '; ')}');
  });

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode && !kProfileMode) {
      return const Scaffold(
        body: Center(child: Text('Not available in release builds.')),
      );
    }
    final LabInput? input = _input;
    final LabResult? result = _result;
    final bool after = _showAfter && result != null;
    return Scaffold(
      appBar: const BackTitleBar(title: 'Scan Lab'),
      body: ListView(
        padding: AppSpacing.screenListPadding,
        children: <Widget>[
          SegmentedButton<_Source>(
            showSelectedIcon: false,
            segments: <ButtonSegment<_Source>>[
              for (final _Source s in _Source.values)
                ButtonSegment<_Source>(value: s, label: Text(s.label)),
            ],
            selected: <_Source>{_source},
            onSelectionChanged: _busy
                ? null
                : (Set<_Source> s) {
                    _source = s.first;
                    _open(0);
                  },
          ),
          if (_source == _Source.heldOut)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                'For reports only. Do not choose settings by looking at these.',
                style: AppTypography.bodySm,
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: <Widget>[
              for (final LabStage s in LabStage.values)
                ChoiceChip(
                  label: Text(s.label),
                  selected: s == _stage,
                  onSelected: _busy
                      ? null
                      : (_) {
                          _stage = s;
                          _work(_runStage);
                        },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 400,
            child: input == null
                ? const SizedBox.shrink()
                : result == null
                ? Center(
                    child: _busy
                        ? const CircularProgressIndicator()
                        : const Text('No result, see below'),
                  )
                : LabImageView(
                    bytes: after ? result.image.jpeg : input.bytes,
                    aspectRatio: result.image.width / result.image.height,
                    truth: _outline ? input.corners : null,
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              IconCircleButton(
                icon: const Icon(Symbols.chevron_left_rounded),
                tooltip: 'Previous',
                onPressed: _busy ? null : () => _open(_index + _count - 1),
              ),
              Expanded(
                child: Text(
                  _count == 0 ? 'No files' : '${_index + 1} of $_count',
                  textAlign: TextAlign.center,
                  style: AppTypography.labelMd,
                ),
              ),
              IconCircleButton(
                icon: const Icon(Symbols.chevron_right_rounded),
                tooltip: 'Next',
                onPressed: _busy ? null : () => _open(_index + 1),
              ),
            ],
          ),
          SwitchListTile(
            title: Text(_showAfter ? 'Showing: after' : 'Showing: before'),
            value: _showAfter,
            onChanged: (bool v) => setState(() => _showAfter = v),
          ),
          SwitchListTile(
            title: const Text('True corners'),
            value: _outline,
            onChanged: (bool v) => setState(() => _outline = v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(_note, style: AppTypography.bodySm),
          ),
          if (_benchmarking)
            SecondaryButton(
              label: 'Stop benchmark',
              onPressed: () => _benchmarking = false,
            )
          else
            PrimaryButton(
              label: 'Run benchmark',
              onPressed: _busy || _source == _Source.files ? null : _benchmark,
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
