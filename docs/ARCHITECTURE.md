# Doc Scanner — Phase 2 Architecture

## 1. Layer Responsibilities (`lib/`)

Doc Scanner uses a feature-first Clean Architecture enforced by [test/architecture_test.dart](../test/architecture_test.dart):

| Layer | Location | Allowed Dependencies | Responsibility |
|---|---|---|---|
| **Domain** | `lib/features/<f>/domain/` | Pure Dart (`dart:*`, `foundation.dart` for `@immutable`), other domain models | Entities, value objects, validators, state machines, repository interfaces (`abstract class`) |
| **Application** | `lib/features/<f>/application/` | Domain + Riverpod (`flutter_riverpod`) | `Notifier` / `NotifierProvider` state orchestration, dependency consumption via domain interfaces |
| **Data** | `lib/features/<f>/data/` | Domain + OS/Storage/Network packages | Concrete `Drift`/SQLite, file vault, `package_info_plus`, Android MethodChannel implementations |
| **Presentation** | `lib/features/<f>/presentation/` | Domain, Application (`ref.watch`/`ref.read`), `lib/core/widgets/`, `lib/core/theme/` | Screens, bottom sheets, dialogs, custom painters |
| **Core** | `lib/core/` | Flutter, theme tokens, shared utilities | Theme (`AppColors`, `DocColors`, `AppTypography`, `AppSpacing`), `AppConfig`, `AppLogger`, `AppFailure`, reusable widgets |
| **Composition Root** | `lib/app/bootstrap.dart` & `lib/app/providers/production_overrides.dart` | Any layer (specifically `data/` wiring) | Initializes platform bindings, error hooks, logger, font assets, and registers real `data/` implementations |
| **Dev / Fixtures** | `lib/dev/` | Never imported by `lib/main.dart` or `lib/app/app.dart` (enforced by `no_dev_imports_test.dart`) | UI Gallery, visual state inspector, `DemoRootScope` sample data overrides |

Temporary UI-phase exceptions (3 domain UI types, 6 presentation-to-data mocks, and 5 application-to-data mocks) are explicitly allowlisted in [test/architecture_test.dart](../test/architecture_test.dart) with `// remove as logic is built`; CI fails on any new violation or stale entry.

---

## 2. Composition Root & Boot Order (`lib/app/bootstrap.dart`)

`launchWithBootstrap(AppEnvironment env)` initializes the app deterministically and never blocks startup indefinitely:

1. `WidgetsFlutterBinding.ensureInitialized()` runs first.
2. **Global Error Hooks** (`FlutterError.onError`, `PlatformDispatcher.instance.onError`) are installed immediately, chaining prior handlers and keeping `FlutterError.presentError` in debug builds.
3. **Logger Setup** (`AppLogger.instance.configure(isReleaseMode: env == AppEnvironment.prod)`).
4. **Platform Version** (`loadPlatformAppVersion()` via `package_info_plus`), wrapped in a 2-second timeout; falls back to `AppConfig.fallbackVersionName`/`fallbackBuildNumber` with a warning log on failure.
5. **Bundled Inter Fonts** (`_configureBundledFonts`): disables runtime HTTP font fetching (`GoogleFonts.config.allowRuntimeFetching = false`), registers `assets/google_fonts/OFL.txt` once under `'google_fonts'`, and verifies the 4 static Inter `.ttf` files in debug mode only.
6. If startup itself throws before `runApp`, `BootstrapFallbackApp` renders a plain-widget retry screen (`Try again`) with zero provider dependencies.

In `ProviderScope`, `productionOverrides(bootstrapResult)` runs underneath `demoOverrides()` (when `DemoRootScope` enables demo fixtures in debug builds), so demo overrides cleanly sit on top without modifying production behavior.

---

## 3. Recipe: Replacing an `InMemory*` Mock with a Real Implementation

Follow this 4-step workflow in every later Wave 1–6 feature prompt:

1. **Domain interface:** Define (or reuse) an `abstract class <Feature>Repository` (or service interface) in `lib/features/<feature>/domain/`.
2. **Data implementation:** Implement the real SQLite/file/OS class in `lib/features/<feature>/data/`. Keep all heavy I/O and SDK imports out of `domain/`, `application/`, and `presentation/`.
3. **Provider wiring:** Keep the default Riverpod provider in `lib/features/<feature>/application/` pointing at the empty `InMemory*` implementation (or throwing `UnimplementedError` once fixtures move), and remove its stale allowlist line from `test/architecture_test.dart`.
4. **Register once:** Wire `featureRepositoryProvider.overrideWithValue(RealFeatureRepository(...))` **only** inside `lib/app/providers/production_overrides.dart`. Never import `data/` from `presentation/`.

---

## 4. Logging, Redaction & Failure Model

- **Logger (`lib/core/logging/app_logger.dart`):** Use `AppLogger.instance` or `ref.read(appLoggerProvider)` (`d`, `i`, `w`, `e`). Debug and info calls are dropped in release builds; warnings and errors enter an in-memory 300-entry ring buffer (`recentEntries`). Logs are never written to disk or sent over the network.
- **Privacy Redaction (`lib/core/logging/redaction.dart`):** Every log message and `String` field value is scrubbed by idempotent `redact()`/`redactFields()` rules (emails -> `[EMAIL]`, digit runs >=6 -> `[NUMBER]`, Windows/Android/`file://` paths to EOL/quote/bracket -> `[PATH]`, bearer/JWT tokens -> `[TOKEN]`, PIN/password key-values -> `$1=[REDACTED]`, quoted segments >40 chars or containing separators -> `"[REDACTED]"`). Numeric and boolean fields pass through untouched. **Never log document names, folder names, tags, saved emails, user emails, PINs, file paths, or OCR text.**
- **Typed Failures (`lib/core/errors/app_failure.dart`):** `sealed class AppFailure` (`storageFull`, `storageUnavailable`, `permissionDenied`, `permissionPermanentlyDenied`, `offline`, `timeout`, `network`, `notFound`, `invalidData`, `validation`, `cancelled`, `unsupported`, `unknown`) maps raw `FileSystemException` (`osError.errorCode` `28`/`112` checked first), `PlatformException`, `SocketException`, `HttpException`, and `TimeoutException` into user-safe messages and `AppErrorView.fromFailure(...)` recovery actions.

---

## 5. Test Support Helpers (`test/support/`)

- `flutter_test_config.dart` + `font_test_helper.dart`: preserves Ahem metrics across all tests so `textScaleFactor: 1.3` overflow smoke checks remain strict and goldens stay untouched; real Inter loading is verified separately in [test/bundled_fonts_opt_in_test.dart](../test/bundled_fonts_opt_in_test.dart).
- `test_container.dart`: `createContainer(withDemo:, fixedNow:, versionInfo:, logger:, overrides:)` builds deterministic Riverpod `ProviderContainer`s.
- `fake_logger.dart`: `FakeLogger` captures all log levels post-redaction without printing to console.
- `temp_dir_scope.dart`: `TempDirScope` provisions isolated `Directory.systemTemp` sandboxes with clean `dispose()` cleanup.
