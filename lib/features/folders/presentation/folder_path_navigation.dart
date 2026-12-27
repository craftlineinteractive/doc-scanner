import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/models/scan_folder.dart';
import '../../home/application/library_store.dart';

/// Opens Home with the folders down to [folderId] on it and [location] on top,
/// so that Back walks up the way it would by hand.
void openOnFolderPath(
  GoRouter router,
  LibraryState library, {
  String? folderId,
  String? location,
}) {
  router.go(AppRoutes.home);
  for (final ScanFolder f
      in folderId == null ? <ScanFolder>[] : library.folderPath(folderId)) {
    router.push(AppRoutes.folderDetailPath(f.id));
  }
  if (location != null) router.push(location);
}
