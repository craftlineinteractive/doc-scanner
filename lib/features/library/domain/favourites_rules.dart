/// Returns favourite documents sorted by modified date newest first.
List<T> favouriteDocuments<T>(
  List<T> allDocuments, {
  required bool Function(T doc) isFavorite,
  required DateTime Function(T doc) modifiedAt,
}) {
  final List<T> favs = allDocuments.where(isFavorite).toList();
  favs.sort((T a, T b) => modifiedAt(b).compareTo(modifiedAt(a)));
  return favs;
}
