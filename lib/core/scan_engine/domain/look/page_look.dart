/// How a flat page should look.
enum PageFilter { original, enhance, vivid, grey, blackWhite }

/// A filter with its strength. Always applied to the original pixels again,
/// never on top of an earlier result.
class PageLook {
  const PageLook(this.filter, {this.strength = 1})
    : assert(strength >= 0 && strength <= 1);

  static const PageLook original = PageLook(PageFilter.original);

  final PageFilter filter;

  /// 0 leaves the page as it is, 1 is the full effect.
  final double strength;

  @override
  bool operator ==(Object other) =>
      other is PageLook && other.filter == filter && other.strength == strength;

  @override
  int get hashCode => Object.hash(filter, strength);

  bool get changesNothing => filter == PageFilter.original || strength == 0;
}
