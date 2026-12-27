import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../core/scan_engine/domain/edges/page_edges.dart';
import '../../core/scan_engine/domain/image_header.dart';
import '../../core/scan_engine/domain/scan_failure.dart';
import '../../core/scan_engine/domain/scan_request.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/buttons/icon_circle_button.dart';
import '../../core/widgets/buttons/primary_button.dart';
import '../../core/widgets/buttons/secondary_button.dart';
import '../../core/widgets/navigation/back_title_bar.dart';
import '../../features/scan_review/application/scan_session_provider.dart';
import '../../features/scan_review/presentation/screens/adjust_screen.dart';
import 'edge_report.dart';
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
  LabStage _stage = LabStage.edges;

  /// `null` means all groups.
  SceneGroup? _group;
  int _index = 0;
  List<File> _files = <File>[];
  LabInput? _input;
  LabResult? _result;
  EdgeFinding? _finding;
  Uint8List? _cues;
  List<EdgeOutcome> _worst = <EdgeOutcome>[];
  bool _showCues = false;
  bool _showOthers = false;
  bool _showAfter = true;
  bool _outline = true;
  bool _busy = false;
  bool _benchmarking = false;
  String _note = '';

  List<SceneSpec> get _scenes {
    final List<SceneSpec> all = _source == _Source.heldOut
        ? kHeldOutScenes
        : kTuningScenes;
    return _group == null
        ? all
        : all.where((SceneSpec s) => s.group == _group).toList();
  }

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
    _finding = null;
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
    _finding = null;
    _cues = null;
    final LabResult r = await _runner.run(input, _stage);
    if (_stage == LabStage.edges) {
      final EdgeFinding f = await _runner.findEdges(input);
      _cues = await _runner.cueImage(f.detail!);
      _finding = f;
      _result = r;
      _note = _describe(input, f);
      return;
    }
    _result = r;
    _note =
        '${input.name}\n'
        '${r.image.sourceWidth} x ${r.image.sourceHeight} to '
        '${r.image.width} x ${r.image.height}, '
        '${r.image.jpeg.length ~/ 1024} KB, ${r.totalMs} ms\n'
        '${r.image.timings.map((t) => '${t.stage} ${(t.micros / 1000).toStringAsFixed(1)}').join(' | ')} ms\n'
        'Peak memory: +${r.peakBytes ~/ 1048576} MB';
  }

  String _describe(LabInput input, EdgeFinding f) {
    String percent(double v) => '${(v * 100).toStringAsFixed(1)}%';
    final PageEdges e = f.edges;
    final EdgeOutcome? o = ScanLabRunner.judge('', input, f);
    return <String>[
      input.name,
      if (input.group != null) 'Group: ${input.group!.label}',
      '${e.isSure ? 'Sure' : 'Not sure (${e.doubt!.name})'}, '
          'confidence ${percent(e.confidence)}',
      if (o != null)
        !o.hasPage
            ? (o.isSure ? 'WRONG: there is no page' : 'Right: there is no page')
            : '${o.isCorrect
                  ? 'Right'
                  : o.isSure
                  ? 'WRONG BUT SURE'
                  : 'Wrong, and it says so'}, overlap ${percent(o.overlap)}, '
                  'corners off by ${o.meanError.toStringAsFixed(2)}% '
                  '(worst ${o.worstError.toStringAsFixed(2)}%)',
      'Outlines compared: ${f.detail!.candidates.take(6).map((PageOutline c) => percent(c.confidence)).join(', ')}',
      'Search ${(f.searchMicros / 1000).toStringAsFixed(1)} ms; '
          '${f.timings.map((StageTiming t) => '${t.stage} ${(t.micros / 1000).toStringAsFixed(1)}').join(' | ')} ms',
    ].join('\n');
  }

  /// Shows the photo on the real Adjust screen, then the flat page here.
  Future<void> _openInAdjust() => _work(() async {
    const String id = 'scan_lab';
    final File file = await _runner.fileFor(_input!);
    if (!mounted) return;
    final ScanSessionNotifier session = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(scanSessionProvider.notifier);
    session.addPhoto(id: id, path: file.path);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            AdjustScreen(onFinished: () => Navigator.of(context).pop()),
      ),
    );
    final FlatPage? flat = session.takePhoto(id)?.flat;
    if (flat == null) {
      _note = 'Adjust was left without a result.';
      return;
    }
    _finding = null;
    _showAfter = true;
    _result = LabResult(
      image: EngineImage(
        jpeg: flat.jpeg,
        width: flat.width,
        height: flat.height,
        sourceFormat: ScanImageFormat.jpeg,
        sourceWidth: flat.width,
        sourceHeight: flat.height,
        timings: flat.timings,
      ),
      totalMs: 0,
      peakBytes: 0,
    );
    _note =
        'Flat page ${flat.width} x ${flat.height}, '
        '${flat.proportions.standard?.name ?? 'free shape'} '
        '(measured ${flat.proportions.measured.toStringAsFixed(3)}), '
        'turned ${flat.degrees.toStringAsFixed(2)} degrees\n'
        '${flat.timings.map((StageTiming t) => '${t.stage} ${(t.micros / 1000).toStringAsFixed(1)}').join(' | ')} ms';
  });

  Future<void> _benchmark() => _work(() async {
    _benchmarking = true;
    if (_stage == LabStage.edges) {
      final String list = <String>[
        _source.name, ?_group?.name, //
      ].join('_');
      final EdgeBenchmark b = await _runner.edgeBenchmark(_scenes, list, (
        int done,
        int total,
      ) {
        if (mounted) setState(() => _note = 'Page edges: $done of $total');
        return _benchmarking;
      });
      _benchmarking = false;
      _worst = b.report.worst();
      _note = b.toString();
      for (final String line in _note.split('\n')) {
        debugPrint('SCANLAB $line');
      }
      return;
    }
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
    final EdgeFinding? finding = _finding;
    final Uint8List? cues = _showCues ? _cues : null;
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
          if (_source != _Source.files)
            DropdownButton<SceneGroup?>(
              isExpanded: true,
              value: _group,
              items: <DropdownMenuItem<SceneGroup?>>[
                const DropdownMenuItem<SceneGroup?>(child: Text('All groups')),
                for (final SceneGroup g in SceneGroup.values)
                  DropdownMenuItem<SceneGroup?>(value: g, child: Text(g.label)),
              ],
              onChanged: _busy
                  ? null
                  : (SceneGroup? g) {
                      _group = g;
                      _open(0);
                    },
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
                    bytes: cues ?? (after ? result.image.jpeg : input.bytes),
                    aspectRatio: result.image.width / result.image.height,
                    truths: _outline ? input.truths ?? const <List<Corner>>[] : const <List<Corner>>[],
                    found: finding?.edges.corners,
                    others: <List<Corner>>[
                      if (_showOthers && finding != null)
                        for (final PageOutline c in finding.detail!.candidates.skip(1))
                          c.corners,
                    ],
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
            title: const Text('True corners (wide green)'),
            value: _outline,
            onChanged: (bool v) => setState(() => _outline = v),
          ),
          if (finding != null) ...<Widget>[
            SwitchListTile(
              title: const Text('All outlines compared (thin)'),
              value: _showOthers,
              onChanged: (bool v) => setState(() => _showOthers = v),
            ),
            SwitchListTile(
              title: const Text('Edge strength'),
              value: _showCues,
              onChanged: (bool v) => setState(() => _showCues = v),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(_note, style: AppTypography.bodySm),
          ),
          if (kDebugMode || kProfileMode)
            SecondaryButton(
              label: 'Open in Adjust',
              onPressed: _busy || input == null ? null : _openInAdjust,
            ),
          const SizedBox(height: AppSpacing.sm),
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
          for (final EdgeOutcome o in _worst)
            ListTile(
              title: Text(o.id),
              subtitle: Text(
                '${o.isWrongButSure ? 'WRONG BUT SURE, ' : ''}'
                'overlap ${(o.overlap * 100).toStringAsFixed(1)}%, '
                'confidence ${(o.confidence * 100).toStringAsFixed(0)}%',
              ),
              onTap: _busy
                  ? null
                  : () {
                      final int at = _scenes.indexWhere(
                        (SceneSpec s) => s.id == o.id,
                      );
                      if (at >= 0) _open(at);
                    },
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
