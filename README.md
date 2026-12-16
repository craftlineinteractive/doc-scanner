# Doc Scanner

A mobile document scanning application built with Flutter, Riverpod 3.x, and GoRouter. Phase 1 (`ui-complete`) delivers the full 34-feature UI across 68 routes; Part B (`dummy-data-cleared`) moves all sample documents and fixtures into dev-only `lib/dev/fixtures/` so production release builds start cleanly with empty data.

---

## Architecture Overview

```
lib/
├── app/                  # App entry point, GoRouter config, route registry (68 routes)
├── core/
│   ├── constants/        # AppConfig, assets, durations, limits, strings
│   ├── models/           # Shared models (ScanDocument, ScanFolder)
│   ├── stubs/            # Typed StubKind helper for unimplemented Phase 2 native actions
│   ├── theme/            # Tokens: AppColors, AppTypography, AppSpacing, AppRadii, AppShadows, DocColors
│   ├── utils/            # Validators and highlight helpers
│   └── widgets/          # Reusable design system primitives (buttons, inputs, cards, sheets, dialogs)
├── dev/
│   ├── demo_data_scope.dart # Debug-only DemoRootScope & runtime Demo data toggle
│   ├── fixtures/         # Isolated demo data & demoOverrides() (never loaded in kReleaseMode)
│   └── ui_gallery/       # Interactive UI gallery cataloging 316 screen states & components
└── features/             # 34 modular features (home, camera, scan_review, document_viewer,
                          # pdf_tools, ocr, ocr_languages, export, backup, local_backup,
                          # import_export, annotation, signature, watermark, app_lock,
                          # qr, search, tags, library, folders, trash, settings, themes,
                          # storage, account, auth, help, support, legal, about, drawer,
                          # premium, onboarding, system_states)
```

---

## Debug UI Gallery, Demo Data Toggle & Deep Linking

In debug mode (`kDebugMode`), the app boots directly into the **UI Gallery** (`/dev/gallery`):
- **Demo data switch (ON by default in Gallery):** Populates `lib/dev/fixtures/` so all 316 gallery states and screenshots render realistic documents, folders, tags, and history.
- **Open app with empty data button:** Turns demo fixtures OFF and launches `/home` in the exact empty fresh-install state shipped in release builds.
- In `kReleaseMode` (`lib/main.dart`), `DocScannerApp` launches directly inside a clean `ProviderScope` with zero fixture data loaded.

### Deep Linking Scheme
```bash
# Open Page Manager in OCR search mode:
adb shell am start -a android.intent.action.VIEW -d "docscanner:///page-manager?id=doc_multi_4&state=search&q=Invoice"

# Open PDF Viewer with Toolkit drawer opened:
adb shell am start -a android.intent.action.VIEW -d "docscanner:///pdf-viewer?toolkit=true"

# Open Premium Paywall:
adb shell am start -a android.intent.action.VIEW -d "docscanner:///premium"
```

---

## Testing & Verification

```bash
# Static analysis (must stay 0 issues):
dart analyze lib test

# Full unit, widget, empty-app, fixture-isolation, smoke & golden suite:
flutter test

# Navigation audit across all 68 routes:
dart run tool/audit_navigation.dart

# Release readiness placeholder gate:
flutter test --dart-define=RELEASE_CHECK=true test/release_blockers_test.dart
```

---

## Documentation
- [`docs/UI_COMPLETE.md`](docs/UI_COMPLETE.md): Frozen Phase 1 baseline metrics & audit summary.
- [`docs/DUMMY_DATA_INVENTORY.md`](docs/DUMMY_DATA_INVENTORY.md): Complete classification of all Phase 1 mock/demo items and their disposition.
- [`docs/LOGIC_STATUS.md`](docs/LOGIC_STATUS.md): 80-item Phase 2 engineering status table, wave plan, device matrix, and top 10 risks.
- [`docs/LOGIC_PHASE_HANDOFF.md`](docs/LOGIC_PHASE_HANDOFF.md): Checklist of `InMemory*` stores, Class B simulations, and Class C visuals to wire in Phase 2.
- [`docs/RELEASE_BLOCKERS.md`](docs/RELEASE_BLOCKERS.md): Placeholders, legal/copy sign-offs, and store requirements prior to release.
- [`docs/UI_AUDIT.md`](docs/UI_AUDIT.md): Mockup fidelity, dark mode, and accessibility audit records.
- [`docs/AI_RULES.md`](docs/AI_RULES.md): Development rules for theme tokens, Riverpod, git commits, and emulator checks.
