# Milestone M13 Design Specification: Export and Backup & Sync

**Status:** Approved baseline for M13 implementation  
**Scope:** UI-only over simulated `ExportService` and `BackupRepository` interfaces (`Notifier`/`NotifierProvider`). No real PDF/image encoding, file I/O, share, cloud/Google Drive HTTP, or authentication calls; no new packages.  
**Style Anchors:** Premium paywall (selectable cards, gold crown accents, CTA), Settings (cards, switches, RadioDialog), Trash (bottom sheets, confirmation dialogs), M12 sheets (keyboard-safe scrollable `AppBottomSheet`), M11 Sign-In (centered hero illustration, Google button, trust note).

---

## 1. Core Tokens, Reuse & Quality Constraints
- **Palette & Surfaces:** `AppColors.canvas` (`#F4F6FA`) / dark `#0F1220`, `AppColors.surface` (`#FFFFFF`) / dark `#1A1D2E`, `AppColors.primary` (`#4F46E5`), `DocColors.primaryTint`, `DocColors.gold` / `DocColors.goldTint` (crown badges), `DocColors.success` / `DocColors.successTint`, `DocColors.destructive` / `DocColors.destructiveTint`.
- **Reused Core Widgets:** `AppBottomSheet`, `AppDialog`, `ConfirmDialog`, `BackTitleBar`, `InfoBanner`, `PrimaryButton`, `SecondaryButton`, `TextActionButton`, `AppSwitch`, `RadioTile`, `StatusChip`, `showAppSnackbar`, `SettingsSection`, `SettingsTile`, `GoogleGMark` (from `auth`).
- **Accessibility & Responsiveness:** All icon buttons >= 48x48 dp with `tooltip` or `Semantics`; progress indicators expose `Semantics(liveRegion: true)` label `"Exporting, 58 percent"` / `"Restoring..."`; selected chips/radios expose `Semantics(selected: true)`; error `InfoBanner` uses `Semantics(liveRegion: true)`; all sheets scroll cleanly with `viewInsetsOf(context).bottom` at 360x640, 360x800, 430x932, `textScale 1.3`, and Dark mode; timers cancel on dispose and decorative animations respect `MediaQuery.disableAnimations`.

---

## 2. Export Flow (`lib/features/export/`)

### 2.1 `ExportSheet` (`AppBottomSheet`, scrollable, keyboard-safe)
- **Header:** Title `"Export"`, subtitle `"Rent Agreement 2026 · 12 pages"` (dynamic from document context).
- **Body (`SingleChildScrollView` + `viewInsets`):**
  - **Format Chips (`Wrap`):** `PDF` (default), `JPG`, `PNG`, `Word` (with small gold crown badge `Symbols.workspace_premium_rounded`), `TXT`.
  - **Format-Specific Section:**
    - `PDF`: `"Page size"` (`A4`, `Letter`, `Legal`, `Original`), `"Quality"` (`Low · 1.1 MB`, `Medium · 2.4 MB`, `High · 3.4 MB` live from `estimateSizeMb`), `"Orientation"` (`Auto`, `Portrait`, `Landscape`), `"Margin"` (`None`, `Small`, `Large`). Two `AppSwitch` rows: `"Password protect"` (gold crown badge; tapping when free routes to `/premium`, when premium opens `SetPasswordDialog`) and `"Searchable PDF (OCR)"` (subtitle `"Adds a text layer so the PDF can be searched"`).
    - `JPG` / `PNG`: `"Resolution"` (`Original`, `High`, `Medium`), `Slider` (10..100, step 5) for `JPG` OR `"Lossless"` `StatusChip` for `PNG`, `AppSwitch` `"Merge all pages into one long image"`, live count caption `"12 images will be created"` / `"1 image will be created"`.
    - `TXT`: `InfoBanner("Text is extracted from the scanned pages using OCR.")` + `AppSwitch("Include page separators")`.
    - `Word`: `InfoBanner("Pages are converted to an editable document using OCR. Layout may differ.")` + subtle premium note row (when free).
  - **File Name & Summary:** `TextField` with label `"File name"`, read-only `suffixText: '.pdf'` (follows active format extension), live `FileNameValidator` error in `docColors.destructive`, and `"Estimated size: 3.4 MB"` caption.
- **Sticky Action Footer:**
  - Two-row or responsive action layout: top row `Expanded(SecondaryButton("Save to device"))` + `Expanded(SecondaryButton("Share"))`, bottom full-width `PrimaryButton("Upload to Drive")` (never squeezes at 360px / `textScale 1.3`). Disabled while filename invalid or `passwordEnabled && password == null`.

### 2.2 `SetPasswordDialog` (`AppDialog`)
- Title `"Protect PDF"`, `"Password"` and `"Confirm password"` obscured fields with 48x48 show/hide `IconButton`s, horizontal strength progress bar + label (`Weak` warning, `Good` primary, `Strong` success), helper `"You'll need this password to open the file. We can't recover it."`, mismatch error `"Passwords don't match"` below confirm field, `"Cancel"` (resets `passwordEnabled` false) and `"Set password"` (enabled when length >= 6 and fields match).

### 2.3 `ExportProgressDialog`, Failure Dialog & `ExportSuccessScreen`
- **`ExportProgressDialog`:** Non-dismissable `AppDialog` with title `"Creating PDF..."` / `"Creating JPG images..."` / `"Extracting text..."`, `LinearProgressIndicator(value: progress)`, `"Page X of Y"`, `"58%"`, `TextActionButton("Cancel")` -> calls `cancel()` and shows `"Export cancelled"`.
- **Failure Dialog:** `AppDialog` showing failure reason (`"Not enough storage space"`), `"Close"` and `"Try again"`.
- **`ExportSuccessScreen` (`/export/success`):** Centered green animated check circle (`Icons.check`), `"Exported successfully"`, file name `"Rent_Agreement_2026.pdf"`, `"3.4 MB • 12 pages"`, location chip/card `"Downloads / Doc Scanner"` with 48x48 copy `IconButton` (snackbar `"Path copied"`), `PrimaryButton("Open")` (`"Opening files is coming later"`) + `SecondaryButton("Share")` (`"Share is coming later"`), `TextActionButton("Back to home")` -> `context.go(AppRoutes.home)`, and Drive card `"Back up this file to Google Drive"` with `"Upload"` button (or green `StatusChip("Added to your Drive backup queue")` when launched via `"Upload to Drive"`).

---

## 3. Backup & Sync Flow (`lib/features/backup/`)

### 3.1 `BackupSyncScreen` (`/backup`, `BackTitleBar("Backup and Sync")`)
- **`signedOut` (Gate):** Centered illustration (`Symbols.cloud_rounded` + padlock badge in tinted frame), headline `"Back up to your Google Drive"`, body `"Sign in to back up and restore your scans. Your files stay in your own Drive."`, white Google `G` button `"Continue with Google"` (triggers mock sign-in), small privacy line with lock icon.
- **Error Banner Slot (above status card when error active):** `InfoBanner` (destructive or warning) with kind-specific message (`"Google Drive storage is full"`, `"Waiting for Wi-Fi"`, `"Sign-in expired"`, `"Backup failed"`) and action button (`"Manage storage"`, `"Use mobile data"`, `"Sign in again"`, `"Try again"`).
- **Status Card (white surface card, `AppRadii.roundedCard`, `AppShadows.level1`):**
  - `neverBackedUp`: Cloud icon + `"Not backed up yet"` + `"42 documents • 420 MB"`.
  - `running`: Progress ring (`CircularProgressIndicator(value: progress)`) with centered `"78%"`, `"Backing up 23 of 30 files"`, `"Keep the app open until the backup finishes"`, `"Uploading over Wi-Fi"` / `"Uploading over mobile data"`, `"Pause"` & `"Cancel"` (`ConfirmDialog("Cancel backup?")`).
  - `paused`: Pause badge + `"Paused"` + `"Resume"` & `"Cancel"`.
  - `complete`: Green check circle + `"Backup complete"` + `"Today, 10:42 AM"` + `"42 documents • 420 MB"`.
- **Account, Primary CTA, Info & Settings Sections (when signed in):**
  - Google account card (avatar, name, email, `"Change account"` -> snackbar).
  - Primary CTA area (`"Back up now"` when neverBackedUp/idle; `"Back up again"` + `"Restore from Drive"` when complete).
  - Info card (`"Last backup: Never"` / date, `"Location: Your Google Drive (app data)"`) + `SettingsSection` (`AppSwitch("Back up over Wi-Fi only")`, `SettingsTile("Auto backup", valueText: frequency.label)` -> opens `AutoBackupFrequencySheet`).

### 3.2 `RestoreSheet`, `RestoreProgressDialog` & `AutoBackupFrequencySheet`
- **`RestoreSheet` (`AppBottomSheet`):** Title `"Restore from Drive"`, radio rows (`"Pixel 8"`, date, size, doc count; newest preselected), `"Restoring adds missing documents and won't delete your current ones."`, `"Cancel"` & `"Restore"` (hidden with `"No backups found"` when snapshots empty).
- **`RestoreProgressDialog`:** Non-dismissable `AppDialog`, `LinearProgressIndicator`, `"Restoring 12 of 42 documents..."`, `"Cancel"`, completes with snackbar `"Restore complete"`.
- **`AutoBackupFrequencySheet`:** Title `"Auto backup frequency"`, `RadioTile`s (`Daily`, `Weekly`, `Monthly`, `Manual only`), `"OK"`.
