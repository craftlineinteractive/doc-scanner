# Logic Wave 1, Prompt 9: Home and settings effects

Features: `F-009`, `F-015`, `F-059`, `F-060`, `F-061`, `F-074`, and a check of `F-057`.

## 1. Audit: does each saved setting change the app?

State before this prompt. "Read only by its own settings screen" means it is saved and restored but has no effect.

| Setting | Changes the app? | Applied in / step that will apply it |
|---|---|---|
| `app.theme_choice`, `app.accent_preset`, `app.amoled` | Yes. The default look is now the phone's (section 7) | `lib/app/app.dart` |
| `app.folder_navigation_path` | No -> fixed here | `FolderDetailScreen`, `LibraryDocumentDetailsSheet` |
| `app.language` | No | `F-071`, Wave 6 |
| `app.analytics_opt_in` | No | `F-072`, Wave 6 |
| `home.tools_shortcut`, `home.show_tags`, `home.show_favourites`, `home.show_recent` | Yes | `home_sections.dart`, `home_screen.dart` |
| `home.recent_count` | Partly: everything was loaded and sorted, then cut -> fixed here | `HomeScreen`, `homeDocumentsProvider` |
| `home.date_time_format` | No -> fixed here | `appDateFormatterProvider` |
| `home.view_mode` | Yes | Home, folder, favourites, all documents |
| `home.sort_option` | Yes, but not with a tag filter, "10" sorted before "2", and equal values had no fixed order -> fixed here | `homeDocumentsProvider`, All documents |
| `folder.sort_option` | Yes, same two order faults -> fixed here | Folder, favourites |
| `document.name_format` | No | `F-063`, Wave 2 |
| `document.scan_quality`, `document.default_color_filter` | Quality is shown in the camera panel; neither changes an image | `F-064`, Wave 2 |
| `document.auto_save_gallery` | No | `F-065`, Wave 2 |
| `pdf.*` (5 settings) | Pre-fill the export and page size choices; no real file yet | `F-062`, Wave 4 |
| `ocr.default_language` | Pre-selects the language; no real recognition yet | `F-066`, Wave 3 |
| `ocr.wifi_only_downloads` | Rule is applied to simulated downloads | `F-027`, Wave 3 |
| `camera.system_camera` | No | `F-067`, Wave 2 |
| `camera.camera_as_home` | No | `F-068`, Wave 2 |
| `camera.capture_sound`, `camera.focus_sound` | No sound yet | `F-069`, Wave 2 |
| `camera.volume_buttons_capture` | No | `F-070`, Wave 2 |
| `camera.enable_system_gallery` | No | `F-073`, Wave 2 |
| `camera.auto_crop`, `camera.image_rotation`, `camera.spirit_level`, `camera.auto_capture_seconds`, `camera.grid_enabled`, `camera.flash_mode` | Camera screen controls only; no real camera yet | `F-022` and following, Wave 2 |
| `backup.wifi_only` | Rule is applied to the simulated backup | `F-050`, Wave 5 |
| `backup.frequency`, `backup.cloud_sync_on` | No | `F-050`, Wave 5 |
| `local_backup.frequency` | No | `F-051`, Wave 5 |
| `local_backup.keep_count` | Applied to the simulated list | `F-051`, Wave 5 |

## 2. Dates and times

One pure class, `AppDateFormatter` (`lib/features/settings/domain/app_date_formatter.dart`), read through `appDateFormatterProvider`. A changed setting rebuilds every open screen. On resume the provider is refreshed when the day or the time zone changed.

| Choice | Date | Time |
|---|---|---|
| Format 1 | 10 Oct 2026 | 2:05 PM |
| Format 2 | 10/10/2026 (day first) | 14:05 |
| Format 3 | 2026-10-10 | 14:05 |
| Format 4 | Oct 10, 2026 | 2:05 PM |

- Days are compared by calendar date, not by 24-hour blocks, so midnight and daylight saving changes cannot shift "Yesterday".
- Up to 24 hours in the future reads "Just now" (a clock correction). Further ahead shows the real date.
- **Stays relative by design:** document cards and search results up to 29 days ("Today", "Yesterday", "3 days ago", "2 weeks ago"), then the date. Trash always ("Deleted 3 days ago"); nothing stays there longer than 30 days.
- Folder tiles keep the short form without a year ("4 items · 12 Oct") and add the year when it is not this year.
- Document details and lists of dated events (QR history, signatures, backups) show date and time.
- The local backup file name keeps its fixed `yyyy-MM-dd_HH-mm` form so files sort correctly.
- `test/settings/date_format_guard_test.dart` fails when any other file formats a date by hand.

## 3. Home list

- `LibraryRepository.watchHomeDocuments(HomeDocumentsQuery)` returns the limited rows and the full count. The order, tag filter and limit run in SQLite. With recent documents off, no document query runs.
- Names use natural order (2 before 10) through one comparison, `compareNatural`, also registered as the SQLite collation `NATURAL_ORDER`. The collation is used only in `ORDER BY`, never in the schema, so the file stays readable without it. Equal values are ordered by id everywhere.
- The badge shows the full count. The footer appears whenever something is left out; with a tag filter it has no "View all", because that screen has no tag filter.
- The library store still holds all document rows for search, folder counts and name checks. Only the Home list is limited.

## 4. Folder path

Folders cannot contain folders, so the path is `Home > Folder`. It shows under the folder title and as the Path row in the details, and only while the setting is on. `FolderPathBar` handles longer paths by keeping the first part and the last two.

A folder that does not exist now shows "Folder not found". It used to open the first folder instead.

## 5. Document details

Real data mode shows only what is known: name, pages, size, image size, created, modified and last opened with time, folder, path, backup, protection, favourite and tags. Size and image size are read from the page files in a background isolate; until then, and if files are missing, the saved size is used. Missing or unreadable page files show a warning.

Left out until their step: text recognition (`F-026`, Wave 3), colour mode and DPI (`F-020`, Wave 2). Thumbnails are still drawings (`F-021`, Wave 2).

## 6. Storage

- Documents: saved sizes of active documents plus the measured preview files. Trash: saved sizes of trashed documents. Cache, free space and local backups: measured.
- OCR languages reads 0 until packs are real (`F-027`); the simulated downloads take no space.
- Clearing the cache measures again afterwards instead of assuming zero.

## 7. Look: follow the phone

- Owner decision (2026-12-26): new installs follow the phone's light or dark setting. The default is `ThemeChoice.system` in `AppSettings`, the only place; the decoders and Reset Settings read it from there. Settings shows "System default".
- A saved Light or Dark choice stays. Someone who never chose has nothing stored, so they follow the phone too.
- Every screen changes while open. `test/theme_live_switch_test.dart` opens every gallery entry in light, switches to dark and compares all colours with a dark start. Read theme colours in `build`, not in a list's `itemBuilder` or before showing a dialog: those kept the old colours.
