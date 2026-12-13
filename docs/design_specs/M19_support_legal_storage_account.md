# M19 Design Spec: Support, Legal, Storage & Account

## 1. Shared Constants & Release Blockers
- **`AppConfig`** (`lib/core/constants/app_config.dart`): central `const` holder for `versionName = '1.0.0'`, `buildNumber = '1'`, `packageId = 'com.craftlineinteractive.docscanner'`, `developerName = 'Craftline Interactive'` (placeholder), `copyrightYear = 2026`, `supportEmail = 'support@example.com'` (placeholder), `websiteUrl`, `privacyPolicyUrl`, `termsUrl` (`https://example.com/...` placeholders), `storeUrl` (`https://play.google.com/store/apps/details?id=com.craftlineinteractive.docscanner`), and `legalEffectiveDate = '[Effective date]'`.
  - Used by Settings footer (`"Doc Scanner version 1.0.0"`), Drawer footer (`"Doc Scanner v1.0.0"` left, `"Build 1"` right), `AboutScreen`, feedback diagnostics, and share text.
- **`docs/RELEASE_BLOCKERS.md`** & **`test/release_blockers_test.dart`**: tracks every placeholder, mock implementation, legal/FAQ review, Play Data safety / account deletion web link, and demo credential that must be resolved before release. `release_blockers_test.dart` is skipped unless `--dart-define=RELEASE_CHECK=true`.

## 2. Screens, Dialogs & Interactions
Style anchors: `SettingsScreen`, `AppLockSettingsScreen` (hero card & banners), `BackupSyncScreen` (status card), M17 settings sub-screens, `TrashScreen`, and M12 bottom sheets.

### 2.1 `HelpScreen` (`/help`)
- **Widget Outline:** `Scaffold` -> `BackTitleBar("Help and FAQ")` -> `Padding` with `AppSearchField("Search help")` + live result count (`"N answers"` when searching) -> horizontally scrolling `ChoiceChip` row (`All` + 7 `FaqCategory` chips) -> `ListView.builder` of expandable FAQ accordion cards (or `EmptyState(showScanHints: false)` `"No answers found"` + `"Contact us"` button) -> footer card `"Still need help?"` with `"Contact us"` (opens `/feedback?type=question`) and `"Send feedback"`.
- **Reused Core Widgets:** `BackTitleBar`, `AppSearchField`, `HighlightedText`, `EmptyState`, `PrimaryButton`, `SecondaryButton`.
- **Accessibility & States:** Accordion rows wrap `Semantics(expanded: isOpen, button: true)`; chevron rotates smoothly (disabled under reduced motion); multiple rows can remain open; query parameters `q`, `category`, `open`.

### 2.2 `FeedbackScreen` (`/feedback`)
- **Widget Outline:** `Scaffold` -> `BackTitleBar("Contact us")` -> `SingleChildScrollView` (keyboard-safe at `360x640`) -> 4 `FeedbackType` chips -> multi-line message field (`0/1500` counter, destructive validation helper) -> optional `"Your email (optional)"` field (`"Only needed if you'd like a reply"`) -> `"Include app and device info"` `AppSwitch` + `ExpandableSection("What's included")` listing exact 5 `DiagnosticsInfo` lines -> `InfoBanner` explaining email app handoff -> sticky bottom `PrimaryButton("Send feedback")` with disabled reason above it when invalid.
- **Interaction Rules:** `PopScope` intercepts back when message is non-empty (`ConfirmDialog("Discard your message?")`). Send builds `mailto:` URI via `buildFeedbackMailto` (in-memory only, never logged/displayed), passes to `FeedbackSender`, shows `"Opening your email app is coming later"`, and pops.

### 2.3 `AboutScreen` (`/about`)
- **Widget Outline:** `Scaffold` -> `BackTitleBar("About")` -> `ListView`: centered `AppLogo(72)` + `"Doc Scanner"` + `"Version 1.0.0 (1)"` + `"Scan. Enhance. Organize."` -> `"Your files stay yours"` card with 3 icon rows (on-device storage, user's own Google Drive, zero server storage) -> `SettingsSection` rows (`Privacy Policy`, `Terms of Use`, `Open-source licences` via `showLicensePage`, `Rate Doc Scanner`, `Share Doc Scanner`, `Contact us`) -> footer `"© 2026 Craftline Interactive"`.

### 2.4 `LegalScreen` (`/legal/privacy`, `/legal/terms`)
- **Widget Outline:** `Scaffold` -> `BackTitleBar(doc.title)` -> `CustomScrollView` with `SliverList`: `InfoBanner` (warning) for `Draft notice` when `!kLegalTextIsFinal` -> sections with `Semantics(header: true)` headings, `SelectableText` paragraphs & bullets, `"Last updated"` label, and `"Open full policy on our website"` row (`"Opening links is coming later"`). Floating mini `"Back to top"` `FloatingActionButton` appears after scrolling down.

### 2.5 `RateAppDialog`
- **Widget Outline:** `AppDialog` titled `"Enjoying Doc Scanner?"`, body `"Your feedback helps us make it better."`, `PrimaryButton("Rate on Google Play")` (`"Opening the store is coming later"`), `SecondaryButton("Send feedback")` (opens `/feedback`), `TextActionButton("Not now")`.
- **Policy Note:** No star-rating pre-filter or review gating (Google Play policy discourages gating positive vs negative sentiment). Owner must re-verify current Play policy before enabling `shouldPromptForRating` in Phase 2.

### 2.6 `StorageScreen` (`/storage`)
- **Widget Outline:** `Scaffold` -> `BackTitleBar("Storage")` -> `ListView`: header card (`"<total> used by Doc Scanner"`, stacked `Row` of `Flexible` token-colored segments with min non-zero width + `Semantics` value announcement, `"<free> free on this device"`) -> legend list (`Documents`, `OCR languages`, `Cache`, `Trash`, `Local backups` using `DocColors`/category tokens) -> optional warning `InfoBanner("Your device is running low on space.")` when `isLowSpace(free)` -> `SettingsSection` actions (`Clear cache` -> `ConfirmDialog`, `Empty trash` -> `/trash`, `Manage OCR languages` -> `/ocr/languages`, `Local backups` -> snackbar) + read-only `"Trash keeps items for 30 days"`. Zero total renders empty track cleanly.

### 2.7 `AccountScreen` (`/account`) & `DeleteAccountScreen` (`/account/delete`)
- **AccountScreen:** Signed out shows centered card (`"You're not signed in"`, `"Continue with Google"` -> `/sign-in`). Signed in shows avatar, name, email, `StatusChip` (`Free` / `Pro`), `Manage subscription` (snackbar), `Backup and Sync` (`/backup`), `Sign out` (`ConfirmDialog` -> signed out), and separated `"Danger zone"` card with destructive `"Delete account"` row.
- **DeleteAccountScreen:** Headline `"Delete your account?"` -> `"What happens"` card (`Will be deleted` vs `Will stay`) -> `"Also delete my Doc Scanner backups from Google Drive"` switch -> Pro warning `InfoBanner` (`subscriptionWarningNeeded(plan)`) -> `"I understand this can't be undone"` checkbox -> `"Confirm it's you"` with `"Confirm with Google"` button (becomes green `"Confirmed"` chip) -> destructive `"Delete my account"` button -> `ConfirmDialog("Delete account permanently?")` -> non-dismissable step progress dialog (retryable on failure, resumes from failed step; success signs out, clears premium & backup state, keeps local docs/folders/tags, returns Home with `"Account deleted"`).

## 3. Logic Phase Notes (Future Native/Backend)
1. **AppConfig & Package Info:** Replace `AppConfig.versionName`/`buildNumber` with `package_info_plus` and replace all placeholder URLs/emails/developer names before release.
2. **Feedback & Share:** Swap `MockFeedbackSender` with `url_launcher` (`mailto:` / Play Store URL) and `share_plus` (`buildShareText`), and `DeviceInfoSource` with `device_info_plus`. Never log feedback body or user emails.
3. **Storage & Cache:** Compute real directory sizes and device free space via platform channel/`path_provider`; clear real temporary cache directory.
4. **Account Deletion & Play Policy:** Google Play requires both an in-app deletion flow AND an external web deletion link in the Data safety form (verify current Play policy). Real deletion must perform fresh OAuth re-authentication, delete Supabase user/subscription rows server-side, and optionally revoke/purge Drive `appdata` backups.
