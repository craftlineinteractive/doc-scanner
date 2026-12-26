import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// One step of a [FolderPathBar]; without [onTap] it is the open folder.
class FolderPathStep {
  const FolderPathStep({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;
}

/// Row such as "Home > Work > Invoices". From five steps on, the middle ones
/// fold into a "…" menu; long names are cut, the last one least.
class FolderPathBar extends StatelessWidget {
  const FolderPathBar({super.key, required this.steps});

  static const int _maxVisible = 4;

  final List<FolderPathStep> steps;

  @override
  Widget build(BuildContext context) {
    final bool folded = steps.length > _maxVisible;
    final List<FolderPathStep> hidden = folded
        ? steps.sublist(1, steps.length - 2)
        : const <FolderPathStep>[];
    final List<FolderPathStep> tail = folded
        ? steps.sublist(steps.length - 2)
        : steps.skip(1).toList();

    return Semantics(
      container: true,
      label: 'Folder path',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: <Widget>[
            Flexible(child: _Step(step: steps.first)),
            if (folded) ...<Widget>[
              const _Chevron(),
              PopupMenuButton<FolderPathStep>(
                tooltip: 'Show hidden folders',
                onSelected: (FolderPathStep step) => step.onTap?.call(),
                itemBuilder: (_) => <PopupMenuEntry<FolderPathStep>>[
                  for (final FolderPathStep step in hidden)
                    PopupMenuItem<FolderPathStep>(
                      value: step,
                      child: Text(step.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(child: Text('…', style: _style(context, true))),
                ),
              ),
            ],
            for (final (int i, FolderPathStep step) in tail.indexed) ...<Widget>[
              const _Chevron(),
              Flexible(
                flex: i == tail.length - 1 ? 2 : 1,
                child: _Step(step: step),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

TextStyle _style(BuildContext context, bool tappable) =>
    AppTypography.bodySm.copyWith(
      color: tappable ? context.docColors.link : context.mutedText,
      fontWeight: tappable ? FontWeight.w600 : FontWeight.w500,
    );

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Icon(
      Symbols.chevron_right_rounded,
      size: 16,
      color: context.mutedText,
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.step});

  final FolderPathStep step;

  @override
  Widget build(BuildContext context) {
    final Widget text = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Text(
        step.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _style(context, step.onTap != null),
      ),
    );
    if (step.onTap == null) return text;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: step.onTap,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Align(widthFactor: 1, heightFactor: 1, child: text),
        ),
      ),
    );
  }
}
