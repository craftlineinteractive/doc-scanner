# M18 Design Spec: App Lock & System States

## 1. Lock State Machine & Security Model
- **PinVault** (`InMemoryPinVault` in UI phase): stores only in memory, compares via constant-time character-by-character loop (never early-returns on mismatch), never logs/prints/serialises PINs, and never exposes PINs in routes, query parameters, test failures, or `Semantics`.
- **AppLockSettings**: `{ enabled, biometricEnabled, timeout (after1Minute default), hideRecentPreview (true default) }`, normalised on every change:
  - `enabled` requires `hasPin == true`.
  - `biometricEnabled` requires `enabled == true`.
- **LockState**: `{ locked, failedAttempts, lockedUntil, consecutiveBiometricFailures }`.
  - Wrong PIN attempts 1–4: shake `PinDots`, clear dots, show `"Incorrect PIN"`; on 3rd/4th failure append `"N attempts left before a temporary lock"`.
  - 5th failure: 30s lockout; 6th: 1m; 7th: 5m; 8th+: 15m (`"Too many attempts. Try again in M:SS"`), keypad disabled until `clockProvider` reaches `lockedUntil`. Counter resets only on successful PIN unlock.
  - Biometric: offered only when `enabled && biometricEnabled && availability == available && hasPin && consecutiveBiometricFailures < 3`.
- **Auto-Lock & Lifecycle (`AppLockGate`)**:
  - Wraps router output; **never locks `/dev/*` gallery routes**.
  - `immediately` locks if backgrounded `>= 3 seconds` (grace period avoids locking during OS pickers/system dialogs).
  - Cold start in release mode locks after splash/onboarding when `enabled && hasPin`.
  - Locking clears `sessionUnlockedDocumentsProvider`.
  - `PrivacyCover` overlays canvas + centered `AppLogo` + `"Doc Scanner"` when `inactive`/`paused` and `hideRecentPreview && hasPin`.

## 2. App Lock Screens & Shared Widgets
- **`PinDots` & `PinKeypad`** (`lib/core/widgets/inputs/`):
  - `PinDots`: 4–6 circles, shake animation (disabled under reduced motion), `Semantics` announces `"N digits entered"` only.
  - `PinKeypad`: 3×4 grid of `>= 64dp` circular keys (`0–9`, optional left biometric slot, right backspace), `Semantics` per key, no haptics in UI phase.
- **`AppLockSettingsScreen`** (`/settings/app-lock`, `BackTitleBar("App Lock")`):
  - Disabled: hero card (`lock` + `shield` composition, `"Protect Doc Scanner with a PIN"`, `"Your PIN is stored only on this device. We can't reset it for you."`) + `"App lock"` switch.
  - Enabled: `"App lock"` switch (requires `PinVerifyScreen` + `ConfirmDialog("Turn off app lock?")`), `"Change PIN"` (`PinVerify` -> `PinSetup`), `"Unlock with fingerprint or face"` switch (disabled with policy subtitle if unavailable; tests biometric once on enable), `"Lock app"` (`RadioDialog` with 4 timeouts), `"Hide app preview in recent apps"` switch, `"Locked documents: N"` info row.
- **`PinSetupScreen`** (`/app-lock/setup`):
  - Two steps (`Create a PIN` -> `Confirm your PIN`), `"Use 4 to 6 digits"`, `PinDots`, `PinKeypad`, primary CTA (`Continue` / `Confirm`, enabled at >=4 digits), helper error text, close confirms `"Cancel PIN setup?"` once >=1 digit entered. 3 mismatches restart to `create` with `"Let's start again"`. Digits cleared on `dispose`.
- **`LockScreen` (`/app-lock/lock`) & `PinVerifyScreen` (`/app-lock/verify`)**:
  - Centered `AppLogo`, title (`"Doc Scanner is locked"` / `"Enter your current PIN"` / `"Enter PIN to open"`), optional doc subtitle, `PinDots`, `"Unlock"` `PrimaryButton`, `PinKeypad`, `"Forgot PIN?"` button.
- **`ForgotPinSheet`** (`AppBottomSheet`):
  - Signed-in: `"Confirm with Google"` turns off app lock & clears vault. Signed-out: warning `InfoBanner` about reinstall/unbacked-up data + `"Close"`.
- **Locked Documents & `DocumentUnlockGate`**:
  - Locked + not session-unlocked docs show tinted lock placeholder (no page content) in `DocumentListCard`, `DocumentGridCard`, `FavouritesScreen`, and Search; Search masks snippet as `"Locked document"` and skips OCR matching on locked docs.
  - `requireDocumentUnlock(context, ref, doc)` gates Page Manager, Export, and Merge (single PIN entry unlocks all selected locked docs in one pass).
  - Home `DocumentOptionsSheet` adds `"Lock document"` / `"Unlock document"` below `"Move to folder"`; locking without PIN prompts `"Set up app lock first"`.

## 3. System State Widgets & Integrations
- **`ConnectivityBanner`** (`lib/core/widgets/feedback/`): slim warning banner `"You're offline. Backup and downloads resume when you're back online."` with dismiss `X`; shown on Home, Backup & Sync, and OCR Language Manager when `offline`.
- **`NoInternetView`**: full-page cloud-off illustration, `"No internet connection"`, `"Try again"` spinner button. Used in Backup Restore when offline and Sign-In offline error.
- **`AppErrorView`**: `"Something went wrong"`, optional `errorCode`, `"Try again"` + `"Copy error details"` (`"Details copied"`). Used as release `ErrorWidget.builder` fallback and gallery error view.
- **`NotFoundScreen` & `DocumentNotFoundView`**: GoRouter `errorBuilder` (`"This page isn't available"` -> `"Go to Home"`) and missing document view using `resolveDocument(id, library, fixtureIds)`.
- **`PermissionDeniedView`**: reusable for `camera` / `photos`, `permanentlyDenied` toggles `"Allow camera"` vs `"Open Settings"`, plus `"Import from gallery instead"` on Camera. Integrated into `CameraScreen` & `AddDocumentSheet`.
- **`LowStorageDialog`**: `AppDialog` `"Not enough storage space"` showing `shortfallMb` (`reserveMb = 50`), integrated into `ExportController`, `ToolJobController`, and `RestoreController`.
- **Skeletons (`HomeSkeleton`, `DocumentListSkeleton`, `PageGridSkeleton`)**: built with `ShimmerBox` (static when `MediaQuery.disableAnimations` is true).

## 4. Logic Phase Notes (Future Native/Backend)
1. **PIN Storage**: Replace `InMemoryPinVault` with salted Argon2id/PBKDF2 hash stored in `flutter_secure_storage`; never store raw PIN.
2. **Persistent Lockout & Monotonic Clock**: The failed-attempt counter and lockout expiration timestamp must be saved to disk (not only memory) and measured with a monotonic clock (e.g. `SystemClock.elapsedRealtime()`), so restarting the app or changing the phone wall-clock time cannot bypass the lockout.
2. **Android Recents Privacy**: `PrivacyCover` alone is insufficient against Android OS task snapshots; Phase 2 must toggle `WindowManager.LayoutParams.FLAG_SECURE` natively.
3. **Forgot PIN Recovery Risk**: Current `"Confirm with Google"` uses cached mock sign-in; owner must confirm risk and Phase 2 must require fresh OAuth re-authentication (`reauthenticateWithCredential`).
4. **3s Grace Period & Fixtures**: Keep 3s background grace period in `auto_lock_policy.dart`. Delete `kGalleryFixtureDocIds` in `document_resolver.dart` and seeded lock flag on `Rent_Agreement_2026` when real local DB lands.
5. **Async Skeletons**: `HomeSkeleton` / `DocumentListSkeleton` / `PageGridSkeleton` will bind directly to `AsyncValue.loading` when repositories become async.
