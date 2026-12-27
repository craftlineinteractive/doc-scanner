# Release Blockers

Every item below is a placeholder, mock, or unresolved product/legal decision that **must** be resolved before releasing Doc Scanner to production.

Run the automated release-blocker check with:
```sh
flutter test --dart-define=RELEASE_CHECK=true test/release_blockers_test.dart
```

| Item | File or Place | Status |
|---|---|---|
| Production support email (`support@example.com`) | `lib/core/constants/app_config.dart` | OPEN |
| Website, Privacy Policy & Terms addresses (`example.com`). The owner sends the real ones when everything is done; until then the links open the texts inside the app | `lib/core/constants/app_config.dart` | OPEN |
| Developer / company legal name (`developerNameIsPlaceholder`) | `lib/core/constants/app_config.dart` | OPEN |
| Legal effective date (`[Effective date]`) & jurisdiction (`[Jurisdiction]`) | `lib/core/constants/app_config.dart`, `lib/features/legal/data/legal_content.dart` | OPEN |
| Qualified lawyer review of Privacy Policy & Terms drafts (`kLegalTextIsFinal`) | `lib/features/legal/domain/legal_document.dart`, `lib/features/legal/data/legal_content.dart` | OPEN |
| Owner review of all 18 FAQ answers | `lib/features/help/data/faq_content.dart` | OPEN |
| "Start like a Pro", the Pro popup and the paywall say "This payment is managed by Google", but buying is still simulated. Paywall subscription pricing & Google Play Billing product IDs | `lib/features/premium/` | OPEN |
| Google Play Store listing text, screenshots & feature graphic | Store console / release assets | OPEN |
| Production adaptive app icon & splash assets | `assets/doc_scanner.png`, built by `tool/generate_app_icons.py` into `android/app/src/main/res/` and `assets/images/` | DONE for Android; iOS still has the Flutter icon |
| Try the app on one 32-bit (armeabi-v7a) phone: open a photo and a document. The library is built for it but was never run there | `third_party/dartcv4/`, `lib/core/scan_engine/data/` | OPEN |
| Final package ID & release signing keystore | `android/app/build.gradle.kts`, `AppConfig.packageId` | OPEN |
| Google Play Data Safety form; check whether Google's account deletion rule applies to an app that only signs in to Drive | Google Play Console | OPEN |
| Analytics opt-in SDK & privacy disclosure decision | Architecture / `legal_content.dart` | OPEN |
| Crash reporting SDK & PII scrubbing decision | Architecture / `legal_content.dart` | OPEN |
| Replace all `InMemory*` stores & Class B simulations with real persistence & SDKs | `lib/features/*/application/`, `lib/dev/fixtures/` (see `docs/LOGIC_STATUS.md` & `docs/LOGIC_PHASE_HANDOFF.md`) | OPEN |
| Finalise local backup container extension (`.dsbak` placeholder) & scheduler | `lib/features/local_backup/domain/local_backup_rules.dart` | OPEN |
| Remove `InMemoryPdfPasswordChecker` & dev fixture `"demo1234"` test password | `lib/features/pdf_tools/domain/pdf_password_checker.dart`, `lib/dev/fixtures/demo_pdf_fixtures.dart` | OPEN |
| Remove dev gallery seeded PIN overrides & fixture `isLocked` flag | `lib/dev/fixtures/demo_lock_fixtures.dart`, `lib/dev/fixtures/demo_home_fixtures.dart` | OPEN |
| Remove `kGalleryFixtureDocIds` fallback in `resolveDocument` | `lib/features/system_states/domain/document_resolver.dart` | OPEN |
| Re-verify Google Play review-gating & rating prompt policy | `lib/features/support/domain/rating_rules.dart`, `RateAppDialog` | OPEN |
| Configure `android:allowBackup` / `dataExtractionRules` to prevent silent cloud backup of local SQLite DB & vault files | `android/app/src/main/AndroidManifest.xml`, `res/xml/data_extraction_rules.xml` | CLOSED (`allowBackup=false` + `data_extraction_rules.xml`) |
| Android launch window before Flutter starts is white when the phone is in light mode, even if the app theme is saved as Dark (needs a native change) | `android/app/src/main/res/values/styles.xml`, `drawable*/launch_background.xml` | OPEN |
| Try the camera on a real phone: focus, tap to focus, flash, shutter sound, volume keys, front camera, sideways photos, speed of the outline, a call, split screen, another app holding the camera, a full phone | `android/.../ScanCamera.kt`, `docs/design_specs/L_W2B_camera_and_drafts.md` | OPEN |
| Try on a real phone: the maker's own camera app ("System Camera"), HEIC photos, a real printer, sharing to WhatsApp and Gmail, a real ID card and an open book, a signature in real light | `lib/features/camera/application/capture_modes.dart`, `android/.../DeviceFiles.kt` | OPEN |
| PDFium is downloaded from GitHub while building, without a checksum | `pubspec.lock` (`pdfrx`) | OPEN |
| The licences page must also name OpenCV and PDFium (package licences are collected by Flutter, the native libraries' own texts were not checked) | `lib/app/bootstrap.dart` (`LicenseRegistry`) | OPEN |
| Owner confirmation: `camera.flash_mode` (including always-on) is remembered between launches | `lib/features/camera/application/flash_provider.dart` | OPEN |
| Database recovery UX decision (restore from backup vs start fresh with explicit user confirmation) | `lib/core/database/database_opener.dart` | OPEN |
| Database & vault encryption / locked-document storage decision (`F-046`, `F-090`, `F-098`; v1 is plaintext) | `lib/core/database/`, `lib/core/storage/` | OPEN |
| Monotonic clock channel (`SystemClock.elapsedRealtime()`) for lockout (`F-042`) & 30-day trash purge clock-tamper defense (`F-013` currently uses `maxKnownTimestampMs()` wall-clock guard) | `lib/features/app_lock/domain/lockout_policy.dart`, `lib/features/trash/domain/purge_policy.dart` | OPEN |
| Owner decision needed before any public push or release: **The GitHub repository is PUBLIC.** Its history contains the original mockup identity (names, email, sample document names) on every remote-tracking ref (`10` historical commits on `main` & `origin`; unauthenticated `GET https://github.com/craftlineinteractive/doc-scanner` returned HTTP `200`). **A history clean-up prompt is planned before any release.** | Git history (`0574afc`, `2a3c035`, etc.) | OPEN |
| The owner's network sometimes cannot reach GitHub; pushes are deferred; local commits and tags are authoritative. | Repository workflow / remotes | RECORDED |
| Clean-build prebuilt `sqlite3` hook download from GitHub requires warm `.dart_tool/hooks_runner/` cache or CI mirror for offline builds | `pubspec.lock` (`sqlite3 3.5.2`) | OPEN |
