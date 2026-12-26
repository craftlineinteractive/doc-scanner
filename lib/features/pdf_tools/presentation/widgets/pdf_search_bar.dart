import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';

/// Transformed in-document search top bar matching Frame 3.
class PdfSearchBar extends StatefulWidget implements PreferredSizeWidget {
  const PdfSearchBar({
    super.key,
    required this.initialQuery,
    required this.totalMatches,
    required this.currentMatchIndex,
    required this.onQueryChanged,
    required this.onPreviousMatch,
    required this.onNextMatch,
    required this.onClose,
  });

  final String initialQuery;
  final int totalMatches;
  final int currentMatchIndex;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onPreviousMatch;
  final VoidCallback onNextMatch;
  final VoidCallback onClose;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  State<PdfSearchBar> createState() => _PdfSearchBarState();
}

class _PdfSearchBarState extends State<PdfSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(covariant PdfSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery &&
        widget.initialQuery != _controller.text) {
      _controller.text = widget.initialQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String counterText = widget.totalMatches > 0
        ? '${widget.currentMatchIndex + 1} / ${widget.totalMatches}'
        : '0 / 0';

    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                children: <Widget>[
                  IconCircleButton(
                    icon: const Icon(
                      Symbols.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
                    backgroundColor: surface,
                    onPressed: widget.onClose,
                    tooltip: 'Leave search',
                  ),

                  // Search Input Well
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: AppRadii.roundedPill,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: <Widget>[
                          Icon(Symbols.search_rounded, size: 18, color: muted),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              autofocus: widget.initialQuery.isEmpty,
                              onChanged: widget.onQueryChanged,
                              decoration: InputDecoration(
                                filled: false,
                                border: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                hintText: 'Search...',
                                hintStyle: TextStyle(color: muted),
                              ),
                              style: AppTypography.bodyMd.copyWith(
                                fontWeight: FontWeight.w500,
                                color: onSurface,
                              ),
                            ),
                          ),
                          if (_controller.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Symbols.close_rounded, size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                _controller.clear();
                                widget.onQueryChanged('');
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Match Counter Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: AppRadii.roundedPill,
                    ),
                    child: Text(
                      counterText,
                      style: AppTypography.labelSm.copyWith(color: muted),
                    ),
                  ),
                  const SizedBox(width: 2),

                  // Up and Down Steppers
                  IconButton(
                    icon: const Icon(
                      Symbols.keyboard_arrow_up_rounded,
                      size: 20,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: widget.totalMatches > 0
                        ? widget.onPreviousMatch
                        : null,
                    tooltip: 'Previous match',
                  ),
                  IconButton(
                    icon: const Icon(
                      Symbols.keyboard_arrow_down_rounded,
                      size: 20,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: widget.totalMatches > 0
                        ? widget.onNextMatch
                        : null,
                    tooltip: 'Next match',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
