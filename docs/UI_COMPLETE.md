# Doc Scanner — UI Complete (Phase 1 Freeze)

**Status:** Frozen (`ui-complete`, `m20-ui-audit`)  
**Scope:** Milestones M0 through M20 Part A (pure UI, design system, navigation, accessibility, layout goldens, and in-memory mock flows).

> [!IMPORTANT]
> Phase 1 (`ui-complete`) contains **no real persistence, camera capture, PDF generation, OCR engine, cloud backup, biometric, or payment SDK code**. Every simulated job, repository, and debug preview state is isolated behind domain interfaces and documented for replacement in Phase 2 (Logic Phase) via [LOGIC_PHASE_HANDOFF.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/LOGIC_PHASE_HANDOFF.md) and [RELEASE_BLOCKERS.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/RELEASE_BLOCKERS.md).

---

## Frozen Baseline Metrics

| Metric | M20 Start Baseline (`a469acf`) | Frozen (`ui-complete`) | Notes |
|---|---|---|---|
| Route constants (`lib/app/routes.dart`) | 66 | 68 | +2 routes for Local Backup & Import/Export (A3) |
| Feature modules (`lib/features/`) | 32 | 34 | +`local_backup`, +`import_export` |
| Gallery entries (`lib/dev/ui_gallery/gallery_entries.dart`) | 302 | 316 | +14 entries under `36_local_backup_import_export` |
| Gallery smoke checks (`test/gallery_smoke_test.dart`) | 338 | 353 | 316 entries (360×800 1.0x/1.3x, 430×932, dark) + 37 AMOLED Rose group checks |
| Full `flutter test` suite | 525 passed, 4 skipped | 625 passed, 4 skipped | Skipped: 4 placeholder checks in `test/release_blockers_test.dart` |
| Layout golden PNGs (`test/goldens/pngs/`) | 0 | 48 | 40 light + 8 dark at 360×800 (`0.819 MB` total, < 3 MB cap) |
| Runtime dependencies (`pubspec.yaml`) | 7 | 7 | `cupertino_icons`, `flutter_riverpod`, `go_router`, `material_symbols_icons`, `google_fonts`, `flutter_animate`, `shimmer` |
| Dev dependencies (`pubspec.yaml`) | 1 | 1 | `flutter_lints` |
| Lines of Dart (`lib/` / `test/`) | 69,059 / 6,421 | 71,471 / 7,586 | Measured across all `.dart` files |
| `dart analyze lib test` | 0 issues | 0 issues | Clean across `lib/` and `test/` |
| Navigation audit (`tool/audit_navigation.dart`) | — | PASSED (68/68 routes) | Zero orphaned or unreachable routes |
| Smoke test runtime | 53.55 s | 59.09 s | Tiered multi-config smoke matrix |
| Full test suite runtime | 63.56 s | 77.9 s (~1m 18s) | Including golden tests & smoke suite |

---

## Key M20 Part A Deliverables

1. **Unified Stub Helper (`lib/core/stubs/stub_action.dart`, `test/stub_helper_test.dart`)**:
   - Replaced raw `"coming later"` / `"not available in the UI preview"` snackbars in `lib/` with typed `StubKind` calls (`showStubNotice`).
   - Automated guard test enforces zero raw stub strings outside `lib/core/stubs/` and `lib/dev/`.
2. **Completed Remaining UI Dead Ends (`lib/features/local_backup/`, `lib/features/import_export/`)**:
   - Connected Settings -> **Auto Local Backup and Restore** & **Document Import and Export**, Storage -> **Local backups**, and Home/Add Document **Import PDF/Images** entry points.
   - Added pure rules (`local_backup_rules.dart`, `import_rules.dart`), state notifiers, full screens, and contextual result/progress titles (`ToolResultScreen`, `SimulatedJobDialog`).
3. **Navigation & Back Stack Audit (`docs/NAVIGATION_MAP.md`, `docs/BACK_NAVIGATION.md`)**:
   - Added `lib/app/route_registry.dart` and `tool/audit_navigation.dart` verifying all 68 routes.
   - Wired remaining viewer/dialog/menu links (`LowStorageDialog` -> Storage, `SavedViewerPdfSubToolbar` actions, `HomeOverflowMenu` -> Backup).
   - Enabled Android 16 predictive back (`android:enableOnBackInvokedCallback="true"`), added `PopScope` guards for selection/search/drawer modes, back fallback to `/home` when deep-linked directly, and fixed Android 16 `KEYCODE_BACK` drawer dismissal in `HomeScreen`.
4. **Security & Debug State Isolation (`lib/dev/debug_state_params.dart`)**:
   - Added `debugStatesEnabledProvider` (`kDebugMode || kProfileMode`), typed `readDebugStateParam` / `readDebugBoolParam`, and query string sanitizers.
   - Release builds automatically ignore gallery/preview `?state=` overrides and redirect `/dev/*` and `/app-lock/lock` away from exposed debug routes.
5. **Visual, Dark Mode & Accessibility Audit (`docs/UI_AUDIT.md`, `test/goldens/layout_goldens_test.dart`)**:
   - Audited and captured M20 screens on emulator/automated capture, scoped `ProviderScope` overrides cleanly for empty gallery states, and verified 48 deterministic layout goldens (`0.819 MB`).

---

## Freeze References & Next Phase

- **Git Tag (audit milestone):** `m20-ui-audit`
- **Git Tag (annotated freeze):** `ui-complete`
- **Archive Branch:** `archive/ui-complete`
- **Next Step:** Execute **M20 Part B** (strip mock data & produce logic status list) on explicit confirmation (`continue to Part B`), then proceed into Phase 2 using [LOGIC_PHASE_HANDOFF.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/LOGIC_PHASE_HANDOFF.md).
