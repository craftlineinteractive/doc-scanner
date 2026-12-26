import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/app_date_formatter.dart';
import '../domain/app_settings.dart';
import 'settings_provider.dart';

/// Formatter for the saved date and time choice. Watch it in every widget that
/// shows a date; it changes with the setting, and on resume after a new day or
/// time zone.
final Provider<AppDateFormatter> appDateFormatterProvider =
    Provider<AppDateFormatter>(
      (Ref ref) => AppDateFormatter(
        ref.watch(settingsProvider.select((AppSettings s) => s.dateTimeFormat)),
      ),
    );
