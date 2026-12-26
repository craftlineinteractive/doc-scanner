import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_spacing.dart';
import '../buttons/icon_circle_button.dart';
import '../inputs/app_search_field.dart';
import 'back_title_bar.dart';

/// Shared [BackTitleBar] with a top-right search toggle button that expands a
/// collapsible [AppSearchField] row beneath the bar while keeping the title visible.
///
/// Pressing the close button or system Back while expanded clears the search
/// query, closes the search bar, and restores the unfiltered list before
/// allowing route navigation to pop.
class ExpandableSearchTitleBar extends StatefulWidget {
  const ExpandableSearchTitleBar({
    super.key,
    required this.title,
    required this.hintText,
    required this.onQueryChanged,
    this.initialQuery = '',
    this.forceOpen = false,
    this.autofocusOnOpen = true,
    this.searchTooltip = 'Search',
    this.closeTooltip = 'Close search',
    this.onBack,
    this.extraActions = const <Widget>[],
    this.betweenBarAndSearch,
    this.searchFieldPadding = const EdgeInsets.fromLTRB(
      AppSpacing.screenMargin,
      0,
      AppSpacing.screenMargin,
      AppSpacing.sm,
    ),
  });

  final String title;
  final String hintText;
  final ValueChanged<String> onQueryChanged;
  final String initialQuery;
  final bool forceOpen;
  final bool autofocusOnOpen;
  final String searchTooltip;
  final String closeTooltip;
  final VoidCallback? onBack;
  final List<Widget> extraActions;
  final Widget? betweenBarAndSearch;
  final EdgeInsetsGeometry searchFieldPadding;

  @override
  State<ExpandableSearchTitleBar> createState() =>
      _ExpandableSearchTitleBarState();
}

class _ExpandableSearchTitleBarState extends State<ExpandableSearchTitleBar> {
  late final TextEditingController _controller;
  late bool _searchOpen;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _searchOpen = widget.forceOpen || widget.initialQuery.isNotEmpty;
  }

  @override
  void didUpdateWidget(covariant ExpandableSearchTitleBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery ||
        oldWidget.forceOpen != widget.forceOpen) {
      _controller.text = widget.initialQuery;
      _searchOpen = widget.forceOpen || widget.initialQuery.isNotEmpty;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    if (_searchOpen) {
      _closeAndClear();
    } else {
      setState(() => _searchOpen = true);
    }
  }

  void _closeAndClear() {
    if (!_searchOpen && _controller.text.isEmpty) return;
    _controller.clear();
    setState(() => _searchOpen = false);
    widget.onQueryChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_searchOpen,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && _searchOpen) {
          _closeAndClear();
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BackTitleBar(
            large: !_searchOpen,
            title: widget.title,
            onBack: widget.onBack,
            actions: <Widget>[
              ...widget.extraActions,
              IconCircleButton(
                icon: Icon(
                  _searchOpen ? Symbols.close_rounded : Symbols.search_rounded,
                ),
                tooltip: _searchOpen
                    ? widget.closeTooltip
                    : widget.searchTooltip,
                onPressed: _toggleSearch,
              ),
            ],
          ),
          if (widget.betweenBarAndSearch != null) widget.betweenBarAndSearch!,
          if (_searchOpen)
            Padding(
              padding: widget.searchFieldPadding,
              child: AppSearchField(
                controller: _controller,
                autofocus: widget.autofocusOnOpen,
                hintText: widget.hintText,
                onChanged: widget.onQueryChanged,
              ),
            ),
        ],
      ),
    );
  }
}
