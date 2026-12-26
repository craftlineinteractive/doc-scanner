# Doc Scanner Back Navigation Audit

Audited and enforced under Milestone M20 Step A5 (`test/back_navigation_test.dart`, `android/app/src/main/AndroidManifest.xml`, and manual `emulator-5554` walkthroughs).

## 1. Back Navigation Rules & Enforcement
1. **Predictive Back Enabled:** `AndroidManifest.xml` sets `android:enableOnBackInvokedCallback="true"`. Zero deprecated `WillPopScope` widgets exist anywhere in `lib/`.
2. **Drawer Close on Back (`HomeScreen`):** `HomeScreen` tracks `onDrawerChanged` and sets `PopScope(canPop: !isSelecting && !_isDrawerOpen)` so Android 16 predictive `KEYCODE_BACK` closes the drawer cleanly rather than exiting the app.
3. **Selection Mode Exit on Back:** `HomeScreen`, `FolderDetailScreen`, `AllDocumentsScreen`, `FavouritesScreen`, and `TrashScreen` wrap `Scaffold` with `PopScope(canPop: !isSelecting)` to clear selection on Back.
4. **Search & Dialog Unsaved Guards:**
   - `PageManagerScreen` (`!_isSearchActive`) and `PdfViewerScreen` (`!state.searchActive`) close in-screen search before popping.
   - `FeedbackScreen`, `AnnotationEditorScreen`, `RotateDeletePagesScreen`, and `PinSetupScreen` prompt or clean up on Back when dirty/confirming.
   - `JobProgressDialog`, `DeleteProgressDialog`, `RestoreProgressDialog`, and `LockScreen` block dismissal via `PopScope(canPop: false)` while modal work/security gates are active.
5. **Deep-Link Back-to-Home Stack** (debug and demo; release uses `ExternalLinkController`, which always puts Home beneath the target, see `design_specs/L_W1_08_deep_links.md`):
   - `createRouter` normalizes short aliases (`/adjust`, `/review-scan`, `/arrange-pages`, `/page-manager`) and pushes known non-first-run `docscanner:///` sub-routes over `/home`, so system Back unwinds cleanly to `/home`.
   - `BackTitleBar` and `CameraTopBar` fall back to `GoRouter.maybeOf(context)?.go(AppRoutes.home)` whenever `!Navigator.of(context).canPop()`.
   - Unknown `docscanner:///` routes render `NotFoundScreen` with a working `"Go to Home"` button.

## 2. Verification Matrix
| Check Scope | Details | Label |
|---|---|---|
| Single-hop `handlePopRoute()` across 43 primary & sub-screens | Verified all 43 routes push from `/home` and unwind cleanly with `canPop() == false` | `PASS-TEST` |
| Multi-hop router chains unwind in order | 5 multi-hop chains (`Settings -> LocalBackup -> Backup`, `Storage -> Trash`, `Account -> Delete`, `PageManager -> SavedViewer -> Watermark`, `PdfToolsHub -> Split`) | `PASS-TEST` |
| Deep-link back-to-Home stack (10 routes + alias) | `settings`, `settings/pdf`, `backup/local`, `import-export`, `viewer/pages`, `page-manager`, `folders/folder_client_files`, `trash`, `help`, `pdf-tools/merge` via `adb shell am start` + `KEYCODE_BACK` AND `back_navigation_test.dart` | `PASS-TOUCH` & `PASS-TEST` |
| Unknown deep link `docscanner:///nope` | Verified `NotFoundScreen` renders on emulator (`a5_dl_nope.png`) and returns to Home on button tap in test | `PASS-TOUCH` & `PASS-TEST` |
| Home Drawer open -> `KEYCODE_BACK` | Caught and fixed Android 16 predictive-back bug on `HomeScreen` (`_isDrawerOpen`); verified drawer closes without exiting (`a5_b_drawer_closed.png`) | `PASS-TOUCH` & `PASS-TEST` |
| Home & Trash selection mode -> `KEYCODE_BACK` | Long-press selection -> `KEYCODE_BACK` clears selection while keeping screen open (`a5_b_select_on.png`, `a5_trash_sel2.png` -> `a5_trash_unsel2.png`) | `PASS-TOUCH` & `PASS-TEST` |
| Search w/ keyboard open -> `KEYCODE_BACK` | Tapped Home search -> `KEYCODE_BACK` dismissed/unwound to Home (`a5_b_search_kbd.png`) | `PASS-TOUCH` |
| Folder -> Home & Document -> PageManager -> SavedViewer -> Home | Verified touch walkthrough unwinding back to Home (`a5_folder.png`, `a5_saved_viewer2.png` -> `a5_chain_end_home2.png`) | `PASS-TOUCH` |
| Predictive back left-edge swipe gesture | Verified `adb input swipe 8 1200 420 1200 220` from `docscanner:///settings` returned to Home (`a5_after_edge_swipe.png`) | `PASS-TOUCH` |
| `PdfViewer` search & `FeedbackScreen` dirty discard guards | Verified via `handlePopRoute()` in `test/back_navigation_test.dart` | `PASS-TEST` |
