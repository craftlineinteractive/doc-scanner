import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../theme/app_spacing.dart';
import '../buttons/text_action_button.dart';

/// Dialog buttons at equal width side by side, or stacked with the main action
/// on top when there are more than two or a label would not fit.
class DialogActionRow extends StatelessWidget {
  const DialogActionRow({super.key, required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: _EqualOrStacked(
        spacing: AppSpacing.sm,
        children: <Widget>[
          for (int i = 0; i < actions.length; i++)
            DialogActionScope(
              isPrimary: i == actions.length - 1 && !_isCancel(actions[i]),
              child: actions[i],
            ),
        ],
      ),
    );
  }

  static bool _isCancel(Widget action) =>
      action is TextActionButton &&
      (action.label == 'Cancel' || action.label == 'Close');
}

class _EqualOrStacked extends MultiChildRenderObjectWidget {
  const _EqualOrStacked({required this.spacing, required super.children});

  final double spacing;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualOrStacked(spacing);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderEqualOrStacked renderObject,
  ) => renderObject.spacing = spacing;
}

class _ActionParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualOrStacked extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ActionParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ActionParentData> {
  _RenderEqualOrStacked(this._spacing);

  double _spacing;
  set spacing(double value) {
    if (value == _spacing) return;
    _spacing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ActionParentData) {
      child.parentData = _ActionParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) {
    double widest = 0;
    for (final RenderBox child in getChildrenAsList()) {
      widest = math.max(widest, child.getMaxIntrinsicWidth(double.infinity));
    }
    return widest * childCount + _spacing * math.max(0, childCount - 1);
  }

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(width);

  double _heightFor(double width) =>
      _layout(BoxConstraints(maxWidth: width), dry: true).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  void performLayout() => size = _layout(constraints, dry: false);

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final List<RenderBox> all = getChildrenAsList();
    if (all.isEmpty) return constraints.smallest;
    final double width = constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : computeMaxIntrinsicWidth(double.infinity);
    final double cell = (width - _spacing * (all.length - 1)) / all.length;
    final bool sideBySide =
        all.length <= 2 &&
        all.every(
          (RenderBox b) => b.getMaxIntrinsicWidth(double.infinity) <= cell,
        );
    final BoxConstraints tight = BoxConstraints.tightFor(
      width: sideBySide ? cell : width,
    );
    double extent = 0;
    double cursor = 0;
    for (final RenderBox child in sideBySide ? all : all.reversed) {
      final Size childSize;
      if (dry) {
        childSize = child.getDryLayout(tight);
      } else {
        child.layout(tight, parentUsesSize: true);
        childSize = child.size;
        (child.parentData! as _ActionParentData).offset = sideBySide
            ? Offset(cursor, 0)
            : Offset(0, cursor);
      }
      cursor += (sideBySide ? cell : childSize.height) + _spacing;
      extent = sideBySide ? math.max(extent, childSize.height) : cursor;
    }
    return constraints.constrain(
      Size(width, sideBySide ? extent : extent - _spacing),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
