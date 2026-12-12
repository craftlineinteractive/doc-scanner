import 'dart:math' as math;

enum HomeSectionType { banner, tools, tags, favourites, folders, documents }

class HomeSectionConfig {
  const HomeSectionConfig({
    required this.toolsShortcut,
    required this.tags,
    required this.favouriteDocuments,
    required this.recentDocuments,
    required this.recentOnHomeCount,
  });

  final bool toolsShortcut;
  final bool tags;
  final bool favouriteDocuments;
  final bool recentDocuments;
  final int recentOnHomeCount;
}

class HomeDocumentsSlice {
  const HomeDocumentsSlice({
    required this.hidden,
    required this.visibleCount,
    required this.totalCount,
  });

  final bool hidden;
  final int visibleCount;
  final int totalCount;

  bool get hasMore => !hidden && totalCount > visibleCount;
}

/// Pure function returning ordered Home sections driven by Settings toggles.
List<HomeSectionType> buildHomeSections({
  required HomeSectionConfig config,
  required int favouriteCount,
}) {
  final List<HomeSectionType> sections = <HomeSectionType>[
    HomeSectionType.banner,
  ];
  if (config.toolsShortcut) {
    sections.add(HomeSectionType.tools);
  }
  if (config.tags) {
    sections.add(HomeSectionType.tags);
  }
  if (config.tags && config.favouriteDocuments && favouriteCount > 0) {
    sections.add(HomeSectionType.favourites);
  }
  sections.add(HomeSectionType.folders);
  sections.add(HomeSectionType.documents);
  return sections;
}

HomeDocumentsSlice computeHomeDocumentsSlice({
  required HomeSectionConfig config,
  required int totalCount,
}) {
  if (!config.recentDocuments) {
    return HomeDocumentsSlice(
      hidden: true,
      visibleCount: 0,
      totalCount: totalCount,
    );
  }
  final int visible = math.min(
    math.max(0, config.recentOnHomeCount),
    totalCount,
  );
  return HomeDocumentsSlice(
    hidden: false,
    visibleCount: visible,
    totalCount: totalCount,
  );
}
