# M11 Design Spec: First-Run Flow & Global Search

This specification defines the widget structure, reused core components, design tokens, illustration compositions, and interactive states for Milestone M11 (Splash, Onboarding, Permissions, Sign-In, and Global Search). No visual mockups exist for these screens; every screen adheres to the established **Doc Scanner** visual system (`00_design_system/DESIGN.md`) and matches the style anchors in `10_premium`, `01_home`, `05_document_viewer` (search), and `09_settings`.

---

## 1. Shared Brand Primitives

### `AppLogo` (`lib/core/widgets/brand/app_logo.dart`)
- **Size**: Parameterized `size` (96 px on Splash, 72 px on Sign-In, 48 px in `/dev/components`).
- **Composition (`CustomPainter`)**:
  - Outer rounded square (`radius = size * 0.24`) with vertical linear gradient from `AppColors.primary` (`#4F46E5`) to `AppColors.primaryPressed` (`#4338CA`).
  - Centered white document sheet with top-right folded dog-ear corner (soft translucent indigo crease).
  - Four bold white rounded corner brackets framing the sheet (`strokeWidth = size * 0.055`).
  - Glowing cyan-white horizontal scan line (`#67E8F9` glow + `#FFFFFF` core) extending ~8% past left/right sheet edges.
- **Motion**: Supports optional single-pass vertical scan line sweep on Splash (`animateScanLine: true`), strictly disabled when `MediaQuery.disableAnimationsOf(context)` is true or `auto == false`.

### `IllustrationFrame` (`lib/core/widgets/brand/illustration_frame.dart`)
- Centers any custom illustration painter inside a soft tinted radial/blob container (`DocColors.primaryTint`), automatically scaling via `FittedBox` / `ConstrainedBox` so illustrations shrink gracefully on 360x640 viewports and at 1.3x text scale.

---

## 2. First-Run Screens

### 2.1 Splash (`lib/features/onboarding/presentation/screens/splash_screen.dart`)
- **Style Anchor**: `10_premium/01_premium_paywall` centered hero proportion, clean vertical hierarchy.
- **Widget Tree Outline**:
  - `Scaffold` -> `Container` (vertical gradient: `surface` to `docColors.primaryTint`) -> `SafeArea`
    - `Column`:
      - `Spacer(flex: 2)`
      - `AppLogo(size: 96, animateScanLine: widget.auto)`
      - `SizedBox(height: AppSpacing.lg)` (16 px)
      - `Text('Doc Scanner')` (`AppTypography.headlineXl`, bold, `onSurface`)
      - `SizedBox(height: AppSpacing.xs)` (4 px)
      - `Text('Scan. Enhance. Organize.')` (`AppTypography.bodyLg`, `textMuted`)
      - `Spacer(flex: 3)`
      - Thin animated progress bar (width 140 px, height 3 px, `AppRadii.roundedPill`, `AppColors.primary` fill over `docColors.primaryTint`; static when reduced motion or `auto == false`)
      - `SizedBox(height: AppSpacing.md)` (12 px)
      - `Text('Version 1.0.0')` (`AppTypography.bodySm`, `textMuted`)
      - `SizedBox(height: AppSpacing.xl)` (24 px)
- **Behavior**: When `auto == true`, starts a cancellable 1800 ms timer and routes to `AppRoutes.home` if `onboardingDone`, else `AppRoutes.onboarding`.

### 2.2 Onboarding (`lib/features/onboarding/presentation/screens/onboarding_screen.dart`)
- **Style Anchor**: Centered editorial flow with generous whitespace and bottom full-width CTA (`10_premium`).
- **Widget Tree Outline**:
  - `PopScope` (on pages 2–3 intercepts system back to step to previous page) -> `Scaffold` (`scaffoldBackgroundColor` = `AppColors.canvas` / `darkCanvas`) -> `SafeArea`
    - `Column`:
      - Top row (height 52 px, `padding: horizontal AppSpacing.md`): `Spacer()` + `TextActionButton('Skip')` (visible on pages 1 & 2, hidden on page 3 while keeping layout height steady).
      - `Expanded`: `PageView.builder` (3 pages), each page uses `LayoutBuilder` + `SingleChildScrollView` fallback for small screens / 1.3x scale:
        - Illustration area (`Flexible` / scaled height ~55% on 393x852, shrinking down to min 140 px on 360x640) inside `IllustrationFrame`:
          - *Page 1 Painter*: Tilted smartphone outline framing a document with emerald detection border, 4 corner dots, floating green check badge, and subtle indigo background accents.
          - *Page 2 Painter*: Split document (left half shaded/skewed gray, right half crisp white with text lines), two floating filter chips (`Auto Enhance`, `Vivid Light`), and a fanned stack of 3 pastel folders (indigo, orange, emerald).
          - *Page 3 Painter*: Cloud silhouette with indigo padlock, Drive-style folder card below, smartphone outline linked by a dotted path, and emerald security shield with check.
        - `SizedBox(height: AppSpacing.lg)`
        - Headline (`AppTypography.headlineLg`, bold 700, centered, max 2 lines)
        - `SizedBox(height: AppSpacing.sm)`
        - Subtitle (`AppTypography.bodyMd`, `textMuted`, height 1.45, centered)
      - Bottom pinned footer (`padding: AppSpacing.screenMargin`, `bottom: AppSpacing.lg`):
        - Non-interactive 3-dot indicator row (`Semantics` labelled `"Page X of 3"`; active dot `24x8` `AppColors.primary`, inactive `8x8` `docColors.hairline`, `AnimatedContainer` respecting `disableAnimations`).
        - `SizedBox(height: AppSpacing.lg)`
        - Full-width `PrimaryButton` (`"Continue"` on pages 1–2, `"Get Started"` on page 3).

### 2.3 Permissions (`lib/features/onboarding/presentation/screens/permissions_screen.dart`)
- **Style Anchor**: `09_settings` clean card rows + `10_premium` header and bottom CTA stack.
- **Widget Tree Outline**:
  - `Scaffold` (`canvas` / `darkCanvas`) -> `SafeArea`
    - `Column`:
      - `Expanded`: `SingleChildScrollView` (`padding: AppSpacing.screenMargin`):
        - Header illustration (`IllustrationFrame` height 140 px, composed camera-over-document vector scene)
        - `SizedBox(height: AppSpacing.lg)`
        - Headline `"Allow Access to Get Started"` (`AppTypography.headlineLg`, bold, centered)
        - `SizedBox(height: AppSpacing.xs)`
        - Subtitle `"Doc Scanner needs a few permissions to work properly."` (`AppTypography.bodyMd`, `textMuted`, centered)
        - `SizedBox(height: AppSpacing.xl)`
        - Permission Card 1 ("Camera"): `Container` (`surface`, `AppRadii.roundedCard`, `AppShadows.level1`) -> `Row`: rounded `primaryTint` icon badge (`Symbols.photo_camera_rounded`), title/reason column, `StatusChip` (`Required` neutral -> `Allowed` success / `Denied` destructive).
        - `SizedBox(height: AppSpacing.cardGap)` (12 px)
        - Permission Card 2 ("Photos and Files"): `Container` (`surface`, `AppRadii.roundedCard`, `AppShadows.level1`) -> `Row`: rounded `primaryTint` icon badge (`Symbols.photo_library_rounded`), title/reason column, `StatusChip` (`Optional` neutral -> `Allowed` success).
        - `SizedBox(height: AppSpacing.md)`
        - Caption `"You can change this anytime in Settings."` (`AppTypography.bodySm`, `textMuted`, centered)
      - Bottom action area (`padding: AppSpacing.screenMargin`):
        - When `camera == denied`: destructive-tinted `InfoBanner` (`"Camera access is turned off. Turn it on in Settings to scan."`) + `SizedBox(height: AppSpacing.md)`
        - Full-width `PrimaryButton` (`"Allow Access"` or `"Open Settings"` when denied)
        - `SizedBox(height: AppSpacing.xs)`
        - `TextActionButton("Not now")` (visible when not denied)

### 2.4 Sign-In (`lib/features/auth/presentation/screens/sign_in_screen.dart`)
- **Style Anchor**: `10_premium` top gradient + centered trust structure + bottom primary action stack.
- **Widget Tree Outline**:
  - `Scaffold` -> `Container` (top gradient `docColors.primaryTint` fading to `scaffoldBackgroundColor`) -> `SafeArea`
    - `Column`:
      - `Expanded`: `SingleChildScrollView` (`padding: horizontal AppSpacing.xl, vertical AppSpacing.xl`):
        - Centered `AppLogo(size: 72)`
        - `SizedBox(height: AppSpacing.xl)`
        - Headline `"Back Up Your Scans to Your Google Drive"` (`AppTypography.headlineLg`, bold, centered)
        - `SizedBox(height: AppSpacing.sm)`
        - Subtitle `"Sign in to sync across devices and restore anytime. Your files are saved only in your own Google Drive."` (`AppTypography.bodyMd`, `textMuted`, centered)
        - `SizedBox(height: AppSpacing.xl)`
        - Trust Row (`Row` with 3 `Expanded` items):
          1. `Symbols.lock_rounded` + `"Private"`
          2. `Symbols.cloud_done_rounded` + `"Your Drive"`
          3. `Symbols.verified_user_rounded` + `"No ad tracking"`
      - Bottom CTA container (`padding: AppSpacing.screenMargin`):
        - When `status == error`: destructive-tinted banner `"Sign-in failed. Check your connection and try again."`
        - Google Button (`Material` white / `surface`, `AppRadii.roundedInput`, border `docColors.hairline`, `AppShadows.level1`, min height 52): painted 4-color Google `'G'` mark (`CustomPainter`) + `"Continue with Google"` (or 18 px `CircularProgressIndicator` + `"Signing in..."` when loading; `"Try again"` when error).
        - `SizedBox(height: AppSpacing.xs)`
        - `TextActionButton("Skip for now")` (`onPressed: isLoading ? null : skip`)
        - `SizedBox(height: AppSpacing.sm)`
        - Legal footer (`Wrap` / `Text.rich`): `"By continuing you agree to our "` + tappable `"Terms of Service"` + `" and "` + tappable `"Privacy Policy"` in `AppColors.primary`.

---

## 3. Global Search (`lib/features/search/`)

### 3.1 `SearchScreen` (`lib/features/search/presentation/screens/search_screen.dart`)
- **Style Anchor**: `05_document_viewer` (`PageManagerSearchView`) + `01_home` cards & search pill.
- **Widget Tree Outline**:
  - `Scaffold` (`AppColors.canvas` / `darkCanvas`) -> `SafeArea`
    - `Column`:
      - **Top Search Header** (`surface`, bottom hairline divider, `padding: horizontal AppSpacing.md, vertical AppSpacing.sm`):
        - `Row`:
          - `IconCircleButton(Symbols.arrow_back_rounded, tooltip: 'Back')`
          - `Expanded`: `AppSearchField` (or integrated search input container with `Symbols.search_rounded`, `TextField` autofocused in empty state, trailing clear `IconCircleButton(Symbols.close_rounded, tooltip: 'Clear search')` when non-empty, or trailing mic `IconCircleButton(Symbols.mic_rounded, tooltip: 'Voice search')` when empty)
      - **Body** (`Expanded`, handles keyboard resize cleanly without overflow):
        - **State 1 (Focused & Empty)**: `ListView` (`padding: AppSpacing.screenMargin`):
          - `"Recent searches"` header with `"Clear"` `TextActionButton` -> `Wrap` of tappable `ChoiceChip` / `ActionChip` items (max 8, no delete button)
          - `"Quick filters"` header -> `Wrap` of filter chips (`Documents`, `Folders`, `ID Cards`, `Text (OCR)`, `Favourites`)
          - OCR Toggle row: `Container` (`surface`, `AppRadii.roundedCard`) -> `SettingsTile` / `AppSwitch` (`"Search inside scanned text (OCR)"`)
          - `"Recently opened"` header -> 3 compact `DocumentListCard` / row items (`ListView` or column since fixed 3)
        - **State 2 (Results)**:
          - Sub-header row (`surface`, `padding: horizontal AppSpacing.lg, vertical AppSpacing.xs`): `"X results"` (`AppTypography.labelMd`, `textMuted`) + `Spacer()` + `"Filters"` sort/filter `TextActionButton` / pill (`Symbols.tune_rounded`)
          - Horizontal filter chip bar (`SingleChildScrollView`): `All (N)` always visible + non-zero type chips (`Documents (N)`, `Text matches (N)`, `Folders (N)`, `ID Cards (N)`, `Favourites (N)`) with `Semantics(selected: ...)`
          - `Expanded`: `ListView.builder` (`padding: AppSpacing.screenMargin`, keyboard dismissible):
            - Result Card (`surface`, `AppRadii.roundedCard`, `AppShadows.level1`): `MockDocumentPage` thumbnail (or tinted folder icon badge for folder hits), title with matched term highlighted via `core/utils/text_highlight.dart` (`AppColors.primary`), metadata line (`folderName • date • pageCount`), and for OCR text matches an indented snippet box (`primaryTint` background) with highlighted keyword + `"Page N"` `StatusChip`.
        - **State 3 (No Results)**:
          - `EmptyState` inside `Center` -> `SingleChildScrollView` with custom magnifying-glass-over-page illustration, `"No results found"`, `"Try a different keyword or turn on OCR text search"`, and `PrimaryButton("Clear search")`.

### 3.2 `SearchFiltersSheet` (`lib/features/search/presentation/sheets/search_filters_sheet.dart`)
- **Style Anchor**: `AppBottomSheet` (`title: 'Filters'`, scrollable content, bottom action row).
- **Sections**:
  - **Type**: `Wrap` of `FilterChip` / selectable pills (`All`, `Documents`, `Folders`, `ID Cards`, `Text matches`, `Favourites`).
  - **Folder**: Tappable `SettingsTile` (`"Folder"`, trailing value `"All folders"` or selected folder name) opening a `RadioDialog` (`All folders`, `Client Files`, `Property Docs`, `Personal IDs`).
  - **Date**: `Wrap` of selectable chips (`Any time`, `Today`, `Last 7 days`, `Last 30 days`).
  - **Sort by**: List of `RadioTile<SearchSort>` (`Relevance`, `Newest`, `Oldest`, `Name A-Z`).
  - **Footer**: `Row` with `TextActionButton("Reset")` and `Expanded(child: PrimaryButton("Apply"))`.
