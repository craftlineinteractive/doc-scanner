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
