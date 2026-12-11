# M15 Design Spec: Signature, Annotation Editor & Watermark / Page Numbers

This specification records the widget hierarchies, shared design tokens, reused core components, coordinate rules, and interaction semantics for Milestone **M15** (`lib/features/signature/`, `lib/features/annotation/`, `lib/features/watermark/`). No Figma/Stitch mockups exist for these screens; visual styling follows the established Doc Scanner design system (`AppColors`, `DocColors`, `AppTypography`, `AppSpacing`, `AppRadii`, `AppShadows`) and style anchors (`05_document_viewer` edit tiers/crop, `04_scan_review` bottom toolbars, `09_settings` & `15_export` controls/sliders, `SetPasswordDialog` validation).

---

## 1. Coordinate System, Palette & Rendering Rules

### 1.1 Normalized Geometry (`0.0 .. 1.0`)
- All page geometry uses `NormalizedPoint(x, y)` where `x in [0, 1]` is horizontal fraction of **page width** and `y in [0, 1]` is vertical fraction of **page height**.
- All scalar stroke thicknesses, font heights, signature widths, and eraser radii (`widthNorm`, `sizeNorm`, `maxWidthNorm`, `radiusNorm`) are stored as fractions of **page width** (`w`), so rendered weights scale identically across viewer sizes, thumbnails, and gallery viewports.
- Saved signature strokes are normalized via `normalizeToBounds(strokes)` to `[0, 1]` inside their own tight bounding box while preserving original aspect ratio (`ratio = h / w`). Placement clamps width to `[0.10, 0.60]` of page width and keeps bounds inside `[0, 1] x [0, 1]` via `clampRectToPage`.
- Annotation text is drawn via `TextPainter` with `Inter` at fixed logical size `sizeNorm * pageWidth` and `textScaler: TextScaler.noScaling` so paper typography does not deform with OS accessibility font scaling.
- Annotation paper colours (`Ink #1E2340`, `Blue #2563EB`, `Red #DC2626`, `Green #059669`, `Orange #EA580C`, `Yellow #FACC15`, plus `Grey #64748B` for watermark) stay constant across light and dark app themes (documented painter exception; document ink prints on paper).

### 1.2 Performance & Gesture Boundaries
- **Two-Layer Repaint Architecture**: Inside `RepaintBoundary`, a static committed painter renders committed `Annotation` items (only repaints when the committed list changes) above the `MockDocumentPage`, while a separate live painter listens to a `ValueNotifier` updated per pointer move (no full-screen Riverpod/widget rebuilds during strokes).
- **Path Simplification**: Active strokes run Ramer-Douglas-Peucker (`simplifyPoints`, `epsilon = 0.002`, endpoints kept) on pointer up before committing a single `AnnotationHistory` step (capped at 50 undo steps; new edits clear redo).
- **Zoom vs. Draw**: Pinch zoom (`InteractiveViewer`) stays enabled on read-only viewers and disabled on `AnnotationEditorScreen` while any drawing/eraser/shape/text tool is active so single-finger drags never conflict with pan/zoom gestures.
- **Erase Mapping Assumption**: Existing `"Erase"` buttons in Post-Scan and Saved Viewers open `AnnotationEditorScreen(tool: whiteout)` to perform scan clean-up whiteout.

---

## 2. Signatures (`lib/features/signature/`)

### 2.1 `SignaturePadSheet` (`AppBottomSheet`, tall, keyboard-safe)
- **Header**: `"Create signature"` (`AppTypography.headlineMd`) + 48dp close `IconButton`.
- **Pad Area (`AspectRatio(1.9)`)**: White `Container` (`AppRadii.roundedCard`, `docColors.hairline` border, `RepaintBoundary`) with dashed/light baseline (`y = 0.72`), fading `"Sign here"` prompt until first stroke, live pointer drawing canvas, `Semantics` description, and caption `"Drawing needs touch input; you can scan a signature instead"`.
- **Validation Hint**: Helper text `"Draw your signature to continue"` (or limit banner `InfoBanner` `"You can save up to 5 signatures. Delete one to add another."` when 5 saved and `Save for later` is on).
- **Controls Row**: Ink chips (`Ink`, `Blue`, `Red` with `Semantics(selected)`), Thickness pills (`Thin`, `Medium`, `Bold`), `TextActionButton("Undo")`, `TextActionButton("Clear")`.
- **Metadata & Persistence Toggle**: `AppTextField` (`"Signature name"`, prefilled `"Signature N"` free slot, max 24 chars, unique case-insensitive) + `AppSwitch("Save for later")` (default `true`).
- **Footer**: `SecondaryButton("Cancel")` + `PrimaryButton("Save signature"` or `"Use once"` when switch off; disabled if `!isSignatureDrawable` or invalid name or 5-limit hit).

### 2.2 `SignatureManagerScreen` (`AppRoutes.signatures`)
- **Top Bar**: `BackTitleBar(title: 'Signatures')`.
- **Populated State**: `ListView.builder` of saved signature cards (`surface`, `AppRadii.roundedCard`, `AppShadows.level1`): painted vector preview on white box (`AspectRatio(2.0)`), `name`, `createdLabel`, and 48dp trailing delete `IconCircleButton` (`tooltip: 'Delete signature'`) triggering delete with floating `"Signature deleted"` + `"Undo"` snackbar.
- **Empty State**: `EmptyState(showScanHints: false)` (`Symbols.draw_rounded`, `"No signatures yet"`, `"Create one to sign documents in seconds."`, `PrimaryButton("Create signature")`).
- **Bottom Footer**: Sticky bar with `PrimaryButton("Create signature")` and `SecondaryButton("Scan a signature")` (`AppRoutes.camera?mode=signature`).

### 2.3 `SignPlacementScreen` (`AppRoutes.signPlacement`)
- **Top Bar**: `BackTitleBar(title: 'Place Signature')`.
- **Page Stage**: `Center` + `MockDocumentPage` fitted cleanly; interactive signature box (`Dashed` primary border + bottom-right 48dp circular resize handle; supports single-finger drag, corner drag resize, and two-finger scale resize clamped to `10%..60%` page width inside `[0, 1]`).
- **Controls Strip & Footer**:
  - Horizontal saved signature selector chips (`ListView.separated`) + `"+ New"` action chip (opens `SignaturePadSheet` and selects result).
  - `SegmentedPill` (`"This page"`, `"All pages"`, `"Last page"`).
  - Bottom action bar: `SecondaryButton("Cancel")` + `PrimaryButton("Place signature")` (writes `SignatureAnnotation` via `resolveTargetPages`, pops with `"Signature added to <N> page(s)"` + Undo).

---

## 3. Annotation Editor & Shared Overlay (`lib/features/annotation/`)

### 3.1 `AnnotationEditorScreen` (`AppRoutes.annotate`)
- **Top Bar**: `AppColors.surface` / dark card bar with 48dp close (`Symbols.close_rounded`, confirms `"Discard changes?"` via `ConfirmDialog` if dirty), `"Annotate"`, Undo `IconCircleButton` (`tooltip: 'Undo'`), Redo `IconCircleButton` (`tooltip: 'Redo'`), and 48dp Done check (`Symbols.check_rounded`).
- **Stage (`Expanded`, `canvas` / dark surface background)**:
  - Fitted `MockDocumentPage` (`0.707` aspect) + `RepaintBoundary(Stack([_CommittedPainter, _LivePainter, _SelectionOverlay]))`.
  - When `pageCount > 1`: compact page switcher pill (`<`, `"Page X of Y"`, `>`).
- **Bottom Tool Dock (`surface`, top hairline, `SafeArea(top: false)`)**:
  - **Context Bar** (above tool row):
    - Colour swatch row (`48dp` targets, `Semantics(selected)`) shown for `Pen`, `Highlighter`, `Text`, `Shapes`.
    - `Slider` (`height`, stroke width / eraser diameter in page-width norms) with live width dot + semantic value for `Pen`, `Highlighter`, `Shapes`, `Whiteout`, `Eraser`.
    - Shape kind chips (`Rectangle`, `Ellipse`, `Line`, `Arrow`) for `Shapes`.
    - Text hint (`"Tap the page to add text"`, plus `"Delete selected"` action button when item selected in `Select`).
  - **Primary Tool Row** (`ListView` horizontal, `ToolButton`, min 48dp): `Select`, `Pen`, `Highlighter`, `Text`, `Shapes`, `Whiteout`, `Eraser`.
- **`TextAnnotationDialog` (`AppDialog`, keyboard-safe)**: multi-line `AppTextField` (`0/200` counter, trims/blocks empty/whitespace and >200), size chips (`Small`, `Medium`, `Large`), colour palette, `"Cancel"` / `"Add"` (or `"Save"` on double-tap edit).

### 3.2 Shared `DocumentOverlay` (`lib/features/annotation/presentation/widgets/document_overlay.dart`)
- Lightweight stateless overlay rendered read-only inside `PostScanCanvas`, `SavedDocumentViewerScreen`, `PageManagerGridCard` thumbnails, and `PdfViewerScreen` (`PdfPageCard` if applicable). Early-exits when `(annotations.isEmpty && watermark == null && pageNumber == null)` so thumbnails stay fast.

---

## 4. Watermark & Page Numbers (`lib/features/watermark/`)

### 4.1 `WatermarkScreen` (`AppRoutes.watermark`)
- **Top Bar**: `BackTitleBar(title: 'Watermark', actions: [TextActionButton('Reset')])`.
- **Top Preview (`Container` height constrained cleanly for 360x640 & 1.3x scale)**:
  - Live `MockDocumentPage` + `WatermarkOverlay` + `PageNumberOverlay` (`ClipRect`), plus page switcher arrows when `pageCount > 1` so `skipFirstPage` and numbered formats preview on Pages 1, 2, 3+.
- **Scrollable Controls (`Expanded(SingleChildScrollView)` + keyboard `viewInsets`)**:
  1. **Card `"Watermark"`** (`surface`, `AppRadii.roundedCard`):
     - Optional top `TextActionButton("Remove watermark")` (destructive, opens `ConfirmDialog`) if previously applied.
     - `AppSwitch("Add watermark")`.
     - `AppTextField("Watermark text", maxLength: 40)` with validator helper text (`"Enter watermark text"` / `"Watermark is too long (max 40 characters)"`).
     - Colour palette (6 annotation colours + `Grey`), `Slider("Opacity")` (`"Opacity, <N> percent"`), `Slider("Size")`.
     - `SegmentedPill` rotation (`"Horizontal"`, `"Diagonal up"`, `"Diagonal down"`).
     - `3 x 3` interactive position grid (`Semantics(selected)`, dimmed & disabled when tiled).
     - `AppSwitch("Tile across page")` + `SegmentedPill` (`"All pages"`, `"Current page"`).
  2. **Card `"Page numbers"`**:
     - `AppSwitch("Add page numbers")`.
     - `Format` picker row showing live example (`"Page 3 of 12"`), `Position` picker row (6 positions), numeric `"Start from"` (`1..999`), `AppSwitch("Don't number the first page")`.
- **Footer**: `SecondaryButton("Cancel")` + `PrimaryButton("Apply")` (disabled while enabled section invalid or nothing enabled & nothing previously applied).
