import 'package:flutter/widgets.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_opener.dart';

/// Runs [body] on the app's own database handle once the first frame created
/// it. A second handle opened meanwhile could race the schema creation of a
/// fresh install. Opens a short-lived handle only when the app has none.
Future<T> withSelfTestDatabase<T>(
  Future<T> Function(AppDatabase db) body,
) async {
  await WidgetsBinding.instance.endOfFrame;
  final AppDatabase? shared = DatabaseOpener.activeProduction;
  if (shared != null) return body(shared);
  final AppDatabase own = DatabaseOpener.openProduction(track: false);
  try {
    return await body(own);
  } finally {
    await own.close();
  }
}
