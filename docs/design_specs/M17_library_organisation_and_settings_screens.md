# Design Spec — M17: Library Organisation (Tags, Favourites, Details, Home Sections) & Settings Sub-Screens

## 1. Purpose & Style Anchors
M17 completes library organisation (tags, favourites, document details, Settings-driven Home sections, All Documents) and the remaining Settings sub-screens (`PDF Settings`, `Send to Email`, `To Email` sheet, `Language`) using the existing Doc Scanner design system:
- **Style Anchors**: `HomeScreen` & `FolderDetailScreen` (M2/M12), `NewFolderSheet` & `MoveToFolderSheet` (M12), `TrashScreen` & `SettingsScreen` (M7/M8), `SearchFiltersSheet` (M11), `PdfSourcePickerSheet` (M16).
- **Tokens**: `AppColors` / `DocColors`, `AppTypography` (Inter), `AppSpacing`, `AppRadii`, `AppShadows.level1` (light mode only), `FolderStyleTokens` (8 category colour keys).
- **Icons**: `Symbols` (`material_symbols_icons`) rounded outline only.
- **Constraints**: UI only, in-memory state behind `TagsRepository`, `SavedEmailsRepository`, and `SettingsRepository`; <= ~200 lines/file; >= 48dp touch targets; zero hardcoded non-painter colours/sizes.

---

## 2. Tags UI & Document Cards
- **`TagChip`** (`lib/core/widgets/chips/tag_chip.dart`): `small` and `regular` sizes, category colour dot + `name` (+ optional count), selected primary tint + border, optional trailing close `IconButton` / semantic action.
- **`DocumentListCard` & `DocumentGridCard`**: optional `List<Tag> tags = const []` parameter. Renders up to 2 `TagChip(size: small)` + `"+N"` overflow chip when `tags` setting is enabled; unchanged when `tags` setting is off.
- **`ManageTagsScreen`** (`AppRoutes.manageTags`): `BackTitleBar("Manage Tags")`, header `"N of 30 tags"`, `ListView.builder` rows (category colour dot in tinted circle, name, `"N documents"` count, 3-dot `PopupMenuButton` with `Rename`, `Change colour`, `Delete`), row tap filters Home (`homeTagFilterProvider`) when `settings.tags` is on or shows `"Turn on Tags in Settings to filter by tag"` snackbar with `"Settings"` action, sticky `"New tag"` `PrimaryButton`, `EmptyState("No tags yet")` with `"Create a tag"`.
- **`TagEditorSheet`** (`AppBottomSheet`, keyboard-safe): `"New tag"` / `"Edit tag"`, `AppTextField("Tag name")` with `0/24` counter & `validateTagName` destructive helper, 8-colour selector row, live `TagChip` preview, `"Cancel"` & `"Create"` / `"Save"` (disabled at 30 tags with `"You can create up to 30 tags"`).
- **`DeleteTagDialog`** (`ConfirmDialog` destructive): `"Delete tag '<name>'?"`, count-aware body, `"Cancel"` / `"Delete"` -> `"Tag deleted"` with Undo.
- **`TagPickerSheet`** (`AppBottomSheet`, tall, keyboard-safe): `"Tags"` (bulk subtitle `"N documents selected"`), `"Search or create tag"` field, optional `"Create '<query>'"` row when non-duplicate, `ListView.builder` with tri-state checkboxes (`none` -> `all`, `some` -> `all`, `all` -> `none`; Semantics `"checked"` / `"partially checked"` / `"unchecked"`), single-doc `"N of 10 tags on this document"` counter, `"A document can have up to 10 tags"` error + disabled `"Apply"`, `"Cancel"` / `"Apply"` -> `"Tags updated"` with Undo.

---

## 3. Home Sections Driven by Settings (`buildHomeSections`)
Section order returned by pure `buildHomeSections(settings, libraryState)`:
1. `banner` (Edge OCR Active `InfoBanner`)
2. `tools` (only when `settings.toolsShortcut == true`; horizontal scroll row of 6 72dp shortcut tiles: `Merge PDF`, `Compress`, `Signature`, `QR Scanner`, `Images to PDF`, `Text to PDF`. **Deliberate deviation**: Settings mockup defaults `toolsShortcut` to `true`, whereas the static M2 Home mockup omitted this row.)
3. `tags` (only when `settings.tags == true`; horizontal row of `TagChip`s: `"All"`, each tag with count, `"Manage"` chip)
4. `favourites` (only when `settings.tags && settings.favouriteDocuments && favourites.isNotEmpty`; `"Favourites"` + `"See all"` -> `AppRoutes.favourites`, horizontal compact cards)
5. `folders` (`FolderTile` grid)
6. `documents`: when `settings.recentDocuments == false`, shows hint card `"Recent documents are hidden"` + `"Show recent documents"` button; when `true`, shows at most `settings.recentOnHomeCount` sorted documents (filtered by `homeTagFilterProvider` when active, header `"Documents · <Tag>"` + clear button, or `EmptyState("No documents with this tag")` + `"Clear filter"`), plus `"Showing N of M documents · View all"` footer when more exist (`"View all"` -> `AppRoutes.allDocuments`).

---

## 4. Favourites, All Documents & Document Details
- **`FavouritesScreen`** (`AppRoutes.favourites`): `BackTitleBar("Favourites")`, sort chip + list/grid toggle, `DocumentListCard`/`DocumentGridCard` with star button removing from favourites (`"Removed from favourites"` + Undo), selection mode, `EmptyState("No favourites yet")` + `"Go to documents"`. Works regardless of Settings toggles.
- **`AllDocumentsScreen`** (`AppRoutes.allDocuments`): reuses `FolderDetailScreen` layout with title `"All documents"` across root + folder documents.
- **`DocumentDetailsSheet`** (`AppBottomSheet`, tall): thumbnail + name + `"PDF"` chip; grouped rows from `buildDocumentDetails` (`General`, `Dates`, `Location`, `Status`) with copy icon on `Path` (`"Path copied"`); `Tags` section with `TagChip`s + `"Edit tags"`; footer `"Rename"`, `"Move"`, `"Close"`. Replaces the simple M5 viewer details sheet.

---

## 5. Settings Sub-Screens & To Email
- **`PdfSettingsScreen`** (`AppRoutes.pdfSettings`): `SettingsSection("Page")` (`Page size`, `Orientation`, `Margin` `RadioDialog`s), `SettingsSection("Quality")` (`Quality` with hints + `"Searchable PDF by default"` `AppSwitch`), `"Restore defaults"` (`ConfirmDialog`). Drives `pdfDefaultsProvider` (also read by `ExportOptions` and `PageSizeScreen`).
- **`SavedEmailsScreen`** (`AppRoutes.savedEmails`): `InfoBanner`, `ListView.builder` of saved emails (`"Default"` chip, 3-dot `"Make default"` / `"Delete"`, swipe-to-delete with Undo), bottom `"Add email address"` field + `"Add"` button (`max 10` limit, `validateEmail`), `EmptyState("No saved addresses")`. Never logs addresses.
- **`ToEmailSheet`** (`AppBottomSheet`, opened from Page Manager `"To Email"`): saved address radios + `"Other address"` validated field, `"Subject"` (max 120), `"Attach as PDF"` switch + `"Attachment about N MB"`, warning `InfoBanner` when > 20 MB, `"Cancel"` / `"Send"` (`"Email is coming later"`).
- **`AppLanguageScreen`** (`AppRoutes.appLanguage`): warning `InfoBanner` (`"App translations are being added. Some screens may still appear in English."`), `AppSearchField`, `RadioTile`s (`"Auto select"` first + 13 languages with native + English names), `"No languages found"` empty state. Updates `settings.appLanguage` only (UI strings remain English in this phase).
