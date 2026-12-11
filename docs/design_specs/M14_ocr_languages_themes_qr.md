# Design Specification — Milestone M14: OCR Languages, Themes & Accent Colours, Dark-Mode Audit, and QR

> Replaces stitch mockups for M14 (`lib/features/ocr_languages/`, `lib/features/themes/`, `lib/features/qr/`).
> Grounded in `00_design_system/DESIGN.md` tokens (`AppColors`, `DocColors`, `AppTypography`, `AppSpacing`, `AppRadii`, `AppShadows`) and style anchors: Settings, M13 Backup & Sync, Premium Paywall, and Camera QR mode.

---

## 1. OCR Languages (`lib/features/ocr_languages/`)

### State & Domain Rules
- `OcrLanguage { code, englishName, nativeName, sizeMb, status, isBundled }`: 16 mock languages (`en` English bundled 0 MB, `hi` हिन्दी 17 MB downloaded by default, `es` Español 11 MB `updateAvailable` by default, plus 13 available languages including Devanagari, Gujarati, Bengali, Tamil, Telugu, Urdu, Arabic, French, German, Portuguese, Russian, Japanese, Simplified Chinese).
- `ocrDefaultLanguageProvider` defaults to `'en'` and serves as the single source of truth for Camera `OcrModeDialog`, `SettingsScreen` (`OCR Settings` value), and `OcrResultScreen` language label.
- Multi-download simulation (`ocrDownloadDurationProvider`, cancelled on dispose) allows concurrent downloads. If `wifiOnly` is enabled and `isMobileDataProvider` is true, `download()` returns a mobile-data prompt request (`needsMobileDataWarning`).
- Bundled English cannot be deleted (delete control hidden). Current default language cannot be deleted (`canDelete == false`; delete icon disabled with tooltip `"Choose another default language first"`).

### Screens, Sheets & Dialogs
1. **`LanguagePickerSheet`** (`AppBottomSheet`, keyboard-safe `viewInsets`, scrollable):
   - Header: `"OCR Language"`, close button.
   - `AppSearchField`: placeholder `"Search languages"`, filters live on `nativeName` and `englishName`.
   - Section `"Downloaded"`: rows with large `nativeName`, muted `englishName`, check icon on active default; tap selects and pops.
   - Section `"Available"`: rows with `nativeName`, `englishName`, and `"Download · <N> MB"` button (or circular progress indicator with percentage & cancel button while downloading). Downloading rows cannot be selected.
   - Empty search result: centered `"No languages found"`.
   - Footer link: `TextActionButton("Manage languages")` pushes `AppRoutes.ocrLanguages`.
2. **`OcrLanguageManagerScreen`** (`AppRoutes.ocrLanguages`):
   - `BackTitleBar("OCR Languages")` with search toggle icon revealing an `AppSearchField`.
   - Summary banner card: `"<N> languages downloaded • <M> MB"`.
   - Two-segment `SegmentedPill`: `"Downloaded (<N>)"` and `"Available (<N>)"`.
   - Lazy `ListView.builder` rows covering all 5 `LanguageStatus` states:
     - `downloaded`: green check icon, `"Default"` `StatusChip` if default, delete `IconCircleButton` (hidden for bundled English, disabled + tooltip if default); tapping row switches default and shows `"<English> is now the default OCR language"` snackbar.
     - `notDownloaded`: `"Download · <N> MB"` outlined pill button.
     - `downloading`: `LinearProgressIndicator`, `"<N>%"`, cancel `IconCircleButton` (Semantic label includes language & percent).
     - `updateAvailable`: amber `"Update"` `StatusChip` + `"Update · <N> MB"` action button.
     - `failed`: destructive `"Download failed"` status text + `"Retry"` action button.
   - Bottom sticky card: `"Download over Wi-Fi only"` switch + caption `"Storage used by languages: <M> MB"`.
3. **Dialogs**:
   - `MobileDataDownloadDialog`: `"Download over mobile data?"`, body `"<Language> is <N> MB. Wi-Fi is not connected."`, actions `"Cancel"`, `"Wait for Wi-Fi"`, `"Download"`.
   - `DeleteLanguageDialog`: destructive `ConfirmDialog` `"Delete <Language>?"`, `"You can download it again anytime. Scans already extracted are not affected."`, `"Cancel"` / `"Delete"`.

---

## 2. Themes, Accent Colours & Dark-Mode Audit (`lib/features/themes/` & `lib/core/theme/`)

### Accent Preset Token Table
Every `primary` satisfies **>= 4.5:1** contrast with `Colors.white` (`onPrimary` for filled buttons/switches) and **>= 3.0:1** on light surfaces (`#FFFFFF`, `#F4F6FA`). Every `primaryDark` satisfies **>= 4.5:1** on `darkCanvas` (`#0F1220`), `darkSurface` (`#1A1D2E`), `amoledCanvas` (`#000000`), `amoledSurface` (`#0B0B0F`), and its paired `tintDark`. Category and semantic tokens remain fixed.

| Preset | Tier | Light `primary` | `primaryPressed` | `primaryTint` | `primaryDark` (Dark/AMOLED ink) | `tintDark` |
|---|---|---|---|---|---|---|
| Indigo (Default) | Free | `#4F46E5` | `#4338CA` | `#EEF0FF` | `#818CF8` | `#232645` |
| Ocean | Free | `#0369A1` | `#075985` | `#E0F2FE` | `#38BDF8` | `#0F2A3F` |
| Emerald | Pro | `#047857` | `#065F46` | `#D1FAE5` | `#34D399` | `#0E2F24` |
| Sunset | Pro | `#C2410C` | `#9A3412` | `#FFEDD5` | `#FB923C` | `#382012` |
| Violet | Pro | `#7C3AED` | `#6D28D9` | `#EDE9FE` | `#A78BFA` | `#271E45` |
| Rose | Pro | `#BE123C` | `#9F1239` | `#FFE4E6` | `#FB7185` | `#381822` |
| Graphite | Pro | `#374151` | `#1F2937` | `#E5E7EB` | `#CBD5E1` | `#222733` |

### AMOLED Dark Tokens
- When dark mode is active and `amoledProvider == true`: `scaffoldBackgroundColor = #000000`, `surface = #0B0B0F`, `hairline = #1F2230`, `surfaceSubdued = #14161D`. Text tokens stay `#E6E8F2` / `#9AA0B8`.
- `AppTheme.camera` keeps fixed camera dark colors independent of accent/AMOLED.

### `ThemesScreen` (`AppRoutes.themes`)
- `BackTitleBar("Themes")`.
- Segmented control (`Light`, `Dark`, `System`) synced with `themeModeProvider` (previews draft mode live inside miniature previews until `Apply`).
- 2-column preset grid (`GridView.builder`): each card renders a lightweight miniature Home preview (top bar, search pill, 2 document cards, dual pill) painted strictly with that preset's tokens, preset label, check badge if active/selected, and gold crown badge (`ProPill` style) if `isPremium`.
- `"AMOLED pure black"` card row with `AppSwitch`: enabled when effective mode is dark (`subtitle: "Saves battery on OLED screens"`), disabled otherwise (`subtitle: "Available in dark mode"`).
- Bottom `PrimaryButton("Apply")`: if selected draft is premium and `!isPremiumProvider`, navigates to `AppRoutes.premium?plan=yearly`; otherwise commits accent + AMOLED + mode and shows `"Theme applied"` snackbar.
- **Entry Point:** Added `"Accent Theme"` (`Symbols.palette_rounded`, subtitle `"Choose colours and AMOLED"`, value showing active preset name) directly below `"Theme"` in Settings `APPEARANCE & HOME`.

---

## 3. QR Results, History & Generator (`lib/features/qr/`)

### Domain Rules
- `QrPayload`: `UrlPayload(url, isSecure)`, `WifiPayload(ssid, password, security, hidden)`, `ContactPayload(name, phones, emails, organisation)`, `TextPayload(text)`. Pure `parseQrPayload` caps raw length at `4000` chars (`isTruncated`), normalises `www.` to `https://`, unescapes Wi-Fi `WIFI:T:...;S:...;P:...;H:...;;`, parses `BEGIN:VCARD` fields, never throws.
- `qr_generator.dart`: pure validators & payload builders for `Text` (1–1000 chars), `URL` (normalised `http`/`https`, dot in host, no spaces), `Wi-Fi` (SSID 1–32 chars; WPA 8–63; WEP 5/13; Open no password), `Contact` (non-empty name + at least phone 6–15 digits or valid email).
- `QrHistoryNotifier`: newest-first list capped at 100 entries, ignores consecutive identical scans, `delete(id)` and `clearAll()` support single-step Undo. Seeded with 6 realistic entries across all 4 types.

### Screens & Sheets
1. **Camera QR Mode Extension**: tapping `"Auto Detect"` cycles 4 mock payloads (URL, Wi-Fi, vCard, Text), logs a history entry, and opens `QrResultSheet`. Plus icon opens `AppRoutes.qrHistory`.
2. **`QrResultSheet`** (`AppBottomSheet`, scrollable, scale-1.3 safe): header icon + title + type subtitle (`Website`, `Wi-Fi network`, `Contact`, `Text`) + close button; type-specific body (URL security chip + Open Link / Copy / Share; Wi-Fi security chip + masked password toggle or `"Open network"` + Connect / Copy password; Contact initials avatar + details + Add Contact / conditional Call; Text scrollable card + Copy / Share).
3. **`QrHistoryScreen`** (`AppRoutes.qrHistory`): `BackTitleBar("Scan History")` + `"Clear all"` button (opens destructive `ConfirmDialog` with Undo snackbar). Lazy list of history cards; tap opens `QrResultSheet`; `Dismissible` swipe end-to-start shows red trash background and `"Deleted"` snackbar with Undo; row overflow/long-press offers accessible `"Delete"` alternative; `EmptyState` (`"No scans yet"`, `"Scan a QR code"` button) when empty.
4. **`QrGeneratorScreen`** (`AppRoutes.qrGenerator`): `BackTitleBar("QR Generator")`, 4 type chips (`Text`, `URL`, `Wi-Fi`, `Contact`), validated form fields with character counters/helper errors, deterministic placeholder `CustomPainter` QR preview matrix card (`"Preview"` — commented clearly that real QR encoding arrives in logic phase), and `"Save image"` (outlined) + `"Share"` (primary) disabled while invalid/empty.
