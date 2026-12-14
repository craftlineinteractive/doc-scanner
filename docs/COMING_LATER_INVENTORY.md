# Coming Later Inventory: Simulated & Dummy Actions

This document tracks all features, capabilities, and behaviors in **Doc Scanner** that are currently simulated with mock data or `StubKind` toast notifications via `showStubNotice` in `lib/core/stubs/stub_action.dart` ("*is coming later*" / "*not available in the UI preview*") as specified in the Phase 1 UI-only milestone deliverables (M1 through M20 Part A). Note that **Global Search** and **First-Run Onboarding / Permissions / Sign-In UI** were completed in M11, **Folder Detail, Sort, Move, Merge, Multi-Selection, and Document Options** were completed in M12, **Export & Backup and Sync UI** were completed in M13, **OCR Languages, Accent Themes + AMOLED Dark Mode, and QR Results / Scan History / Generator UI** were completed in M14, **Signature, Annotation, and Watermark with Page Numbers UI** were completed in M15, the **PDF Tools Hub & Tool Screens (Merge, Split, Compress, Page Size, Rotate/Delete, Password/Unlock, Images/Text to PDF, ZIP, Pickers)** were completed in M16, **Tags, Favourites, All Documents, Document Details, Home Sections Driven by Settings, PDF Settings, Send to Email, and App Language** were completed in M17, **App Lock (PIN & Biometric), Locked Documents, Privacy Cover, and System States** were completed in M18, **Help & FAQ, Contact/Feedback, About, Legal Drafts, Rate/Share, Storage, Account & Delete Account** were completed in M19, and **Local Backup & Restore, Document Import & Export, `StubKind` Centralisation, Navigation/Back/Security Audits & Layout Goldens** were completed in M20 Part A.

---

## 1. Authentication, Permissions & Cloud Services
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Google Sign-In Flow | Sign-In (`/sign-in`), Backup (`/backup`) & Drawer | Mock loading delay updating `drawerUserProvider`, Skip, and Error gallery states | Google Sign-In SDK / OAuth2 / Firebase Auth |
| Sign-In Legal Links | Sign-In (`/sign-in`) | Snackbars: `"Terms of Service is coming later"` / `"Privacy Policy is coming later"` | WebView or external browser policy URLs |
| Runtime OS Permissions | Permissions (`/permissions`) | Mock `PermissionsNotifier` toggling `Required`/`Optional` to `Allowed`; Denied `"Open Settings"` shows `"Opening Settings is not available in the UI preview"` | `permission_handler` native runtime dialogs & App Settings intent |
| Cloud Sync & Google Drive Backup | Backup (`/backup`), Settings (`/settings`), Drawer | Simulated `BackupController` state machine (signed-out, ready, running 78%, paused, complete, 4 error states), `RestoreSheet`, `RestoreProgressDialog`, `AutoBackupFrequencySheet` (`MockBackupRepository`); `"Switching Google accounts is coming later"`, `"Managing Drive storage is coming later"` | Google Drive REST API (`drive.appdata` hidden app data folder) |
| Auto Local Backup and Restore | Settings (`/settings`), Storage (`/storage`), `/backup/local` | Full in-memory `LocalBackupScreen` with `MockLocalBackupRepository`, keep-count pruning (3/5/10), `canRestoreBackup` low-storage guard & simulated `JobProgressDialog`; `"Share file is coming later"` | Local encrypted `.dsbak` (final format) archive engine & scheduled background WorkManager job |
| Document Import and Export | Settings (`/settings`), `/import-export`, `AddDocumentSheet` | Full in-memory `DocumentImportExportScreen`, `ImportPickerSheet`, `validateImportBatch` (200 MB / 100 files / allowed types), `ImagePickerSheet`, `ZipExportSheet` adding to `libraryStoreProvider` | Native `file_picker` / `image_picker` & real file ingestion |

---

## 2. Hardware & Camera Pipeline
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Camera Viewfinder | Camera (`/camera`) | Synthetic document canvas with textured desktop and lighting gradient | `camera` or `camerawesome` native platform view |
| Flashlight / Torch | Camera Top Bar | State toggle (`off`, `on`, `auto`, `torch`) updating icon | Native camera lens torch API |
| Live Edge Detection | Camera Viewfinder | Math-interpolated SVG/Path corner brackets | OpenCV / ML Kit Document Scanner API |
| System Camera Handoff | Settings (`/settings`) | Settings switch toggle | Android `MediaStore.ACTION_IMAGE_CAPTURE` intent |
| Shutter Sound & Haptics | Camera Settings | Toggle switch | `audioplayers` or system shutter tone |

---

## 3. PDF Processing & Export Engine
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| PDF Document Rendering | PDF Viewer (`/pdf-viewer`) | Synthetic vector report layout drawn with `CustomPainter` | Native PDF viewer engine (`pdfx` or Android `PdfRenderer`) |
| Merge / Split / Compress / Page Size / Rotate-Del | PDF Tools Hub (`/pdf-tools`), `/pdf-tools/merge`, `/split`, `/compress`, `/page-size`, `/pages` | Full in-memory UI screens with pure Dart validation, estimators, 30-step page edit history, and simulated `ToolJobController` + `ToolResultScreen`; `"Browse files is coming later"` / `"Importing files is coming later"` | `pdf` / `syncfusion_flutter_pdf` package manipulation & native file pickers |
| PDF Password Protection & Unlock | PDF Toolkit & Hub (`Add Pass`, `Unlock`) | Pro-gated `SetPasswordDialog` (`Add Pass`), `MockPdfPasswordChecker` (`demo1234` in `UnlockDialog`), and simulated job results | PDF AES-256 encryption & decryption via native PDF library |
| Convert to Image / Text / ZIP & Drive Link | PDF Toolkit & Hub (`To Image`, `To Text`, `To ZIP`, `Share via Google Drive link`) | `To Text` opens OCR Result; `To Image` opens `ExportSheet` (JPG); `To ZIP` opens `ZipExportSheet`; `GoogleDriveLinkSheet` shows `"Drive sharing is coming later"` when signed in | Background isolate export pipeline & Drive sharing API |
| Export Flow & Success Actions | Export (`/export`, `/export/success`) | Full `ExportSheet` (PDF/JPG/PNG/Word/TXT), `SetPasswordDialog` (Pro-gated), `ExportProgressDialog`, `ExportSuccessScreen`; buttons trigger `"Opening files is coming later"`, `"Share is coming later"`, `"Upload is coming later"` and simulated `"Path copied"` | Native `pdf` / image / DOCX generators, OS file opener & Drive queue uploader |
| Share Document | PDF Bottom Dock, Viewer, Home Selection Bar, OCR | Most viewer/PDF/Home entry points open `ExportSheet`; direct Share CTAs show `"Share is coming later"` | `share_plus` native OS share sheet |
| Print Document | PDF Bottom Dock | Snackbar: `"Print is coming later"` | Android Print Spooler (`printing` package) |

---

## 4. OCR, Global Search & QR Tools
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Text Recognition Engine | Scan Review & OCR Result (`/ocr-result`) | Mock pre-parsed text from legal consulting agreement | Google ML Kit Text Recognition (`google_mlkit_text_recognition`) |
| OCR Language Packs | OCR Language Picker & Manager (`/ocr/languages`) | 16-language catalog (`OcrLanguagesNotifier`) with simulated timer downloads, update/retry/delete, Wi-Fi gate dialog & synced `ocrDefaultLanguageProvider` | Google ML Kit on-device language model downloader (`nl-lang` / `text-recognition-*`) |
| Search within Scanned Text & Global Search | Global Search (`/search`) & Page Manager | Pure Dart `search()` over mock index & OCR snippets; highlights matched tokens | Full-text SQLite FTS5 / inverted search index |
| Voice Search | Global Search (`/search`) | Mic icon shows `"Voice search is coming later"` | Speech-to-text (`speech_to_text`) |
| Copy Scanned Text | OCR Result Screen | Floating `"Copied to Clipboard!"` toast | `flutter/services` `Clipboard.setData` |
| QR Scanner Result, History & Generator | Camera QR mode, `/qr/history`, `/qr/generator` | Interactive `Auto Detect` cycles mock URL/Wi-Fi/Contact/Text payloads (`QrResultSheet`), swipe-to-delete `QrHistoryScreen` with Undo, and validated deterministic-matrix `QrGeneratorScreen`; device intents (`Connect to Wi-Fi`, `Add Contact`, `Call`, `Open Link`, `Save image`, `Share`, `Copy`) show simulated snackbars | Mobile Scanner live camera barcode stream, OS Wi-Fi suggestion/contact/dialer intents, `url_launcher`, and PNG/SVG QR image saver |

---

## 5. Monetization, Themes & Security
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| In-App Purchases & Pro Theme Gating | Premium Paywall (`/premium`), Themes (`/themes`) & Export (`/export`) | Plan selection, Pro theme gating (Emerald, Sunset, Violet, Rose, Graphite) & `isPremiumProvider` state | Google Play Billing (`in_app_purchase` package) |
| App Themes & AMOLED Dark Mode | Themes (`/themes`), Settings (`Theme`, `Accent Theme`) | Live in-memory `themeModeProvider`, `accentPresetProvider` (7 WCAG-verified presets), and `amoledProvider` (`#000000` canvas) | `SharedPreferences` local theme persistence |
| App Lock / Protect Document | Settings (`/settings`), `/app-lock`, `/app-lock/setup`, `/app-lock/lock` | In-memory `InMemoryPinVault` (constant-time verify), `MockBiometricAuthenticator`, `AppLockGate` with `PrivacyCover`, exponential lockout countdown, and `ForgotPinSheet` (cached Google sign-in mock); `Open system settings` in permanently denied dialog shows snackbar | `flutter_secure_storage` salted slow hash (Argon2id/PBKDF2), `local_auth` biometric prompt, `FLAG_SECURE` / iOS snapshot blur, and fresh OAuth re-authentication for PIN recovery |

---

## 6. Signature, Annotation & Watermark Persistence
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Handwritten Signatures | `/signatures`, `/signatures/place`, Viewer, PDF Toolkit | Full in-memory `SavedSignaturesNotifier` (5-cap, Undo, `SignaturePadSheet`, `SignPlacementScreen`) painting normalized strokes via `CustomPainter` | Local encrypted SQLite/file persistence + PDF/PNG vector/raster flattening on export |
| Page Annotations | `/annotate`, Viewer, Page Manager | Full in-memory `AnnotationEditorNotifier` (50-step Undo/Redo, Pen/Highlighter/Text/Shapes/Whiteout/Eraser/Select) & shared `DocumentOverlay` | Persistent annotation storage per document/page + PDF/image flattening on export |
| Watermark & Page Numbers | `/watermark`, Viewer, PDF Viewer | Live in-memory `watermarkProvider` & `pageNumbersProvider` rendered in `DocumentOverlay` across viewers and PDF pages | Flattening watermark & page-number layers into exported PDF/image files |

---

## 7. Library Organisation & Settings Sub-Screens (M17)
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Tags, Tri-State Assignment & Filtering | `/tags`, `TagPickerSheet`, `TagEditorSheet`, Home | In-memory `TagsStoreNotifier` + `MockTagsRepository` (6 seeded tags, 30-tag cap, 10-tag/doc cap, Undo delete) | Persistent SQLite/Drift tag & join tables |
| Favourites & All Documents | `/favourites`, `/documents`, Home Favourites strip | Derived from `libraryStoreProvider` `isFavorite` flag with live toggle + Undo | Persistent bookmark index |
| Document Details & Path Copy | `LibraryDocumentDetailsSheet` (Home `DocumentOptionsSheet`) | Deterministic `buildDocumentDetails` metadata rows & `"Path copied"` snackbar | Real filesystem metadata + `Clipboard.setData` |
| Send to Email & Saved Recipients | `/settings/emails`, `ToEmailSheet` | In-memory `SavedEmailsNotifier` (10-cap, default promotion, >20 MB banner) & `"Sent PDF/JPG to ... (simulated)"` | OS mail composer intent / SMTP share sheet |
| PDF Settings & App Language | `/settings/pdf`, `/settings/language` | `pdfDefaultsProvider` wired to `ExportOptionsNotifier` & `PageSizeScreen`; `appLanguageProvider` preview-only (app stays English) | `SharedPreferences` + `flutter_localizations` / `intl` ARB bundles |

---

## 8. App Lock, Document Locking & System States (M18)
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Document Locking & Unlock Gate | `DocumentOptionsSheet`, `SelectionMoreSheet`, `DocumentUnlockGate`, `SearchScreen`, `MergePdfScreen` | `isLocked` flag in `LibraryStoreNotifier` + session-unlocked IDs; `LockedDocumentPlaceholder` hides thumbnails and search suppresses OCR snippets until unlocked | Encrypted local document storage / key wrapping tied to user auth & vault |
| Connectivity & Offline Gates | `ConnectivityBanner`, `NoInternetView`, `HomeScreen`, `BackupSyncScreen`, `SignInScreen`, `OcrLanguageManagerScreen` | In-memory `connectionStatusProvider` (`wifi`, `mobile`, `offline`) + gallery overrides | `connectivity_plus` live network reachability & reachability probes |
| Storage Space & Permissions | `LowStorageDialog`, `PermissionDeniedView`, `ExportSheet`, `RestoreSheet` | In-memory `freeStorageMbProvider` & `PermissionsNotifier` (`granted`, `denied`, `permanentlyDenied`); `"Manage storage"` opens `/storage` (fallback toast when no router); `"Open Settings"` shows snackbar | Native disk-space query (`disk_space_plus` / platform channel) & `permission_handler` `openAppSettings()` |
| Loading Skeletons & Error Fallbacks | `HomeSkeleton`, `DocumentListSkeleton`, `PageGridSkeleton`, `AppErrorView`, `DocumentNotFoundView`, `NotFoundScreen`, `main.dart` | In-memory `homeLoadingProvider` / `documentLoadErrorProvider`, `resolveDocument` with `kGalleryFixtureDocIds` fallback, and `ReleaseErrorFallback` (`kReleaseMode`) | Real async repository loading states, structured error reporting, and removal of `kGalleryFixtureDocIds` |

---

## 9. Help, Support, Legal, Storage & Account (M19)
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Help & FAQ | `/help` (`HelpScreen`, `kFaqItems`) | Static 18-question FAQ catalog + pure Dart `searchFaq` & category chips | Owner-reviewed FAQ copy + optional remote updates |
| Contact & Feedback Email | `/feedback` (`FeedbackScreen`, `MockFeedbackSender`, `MockDeviceInfoSource`) | In-memory `buildFeedbackMailto` URI + `"Opening your email app is coming later"` snackbar | `url_launcher` `mailto:` composer + `device_info_plus` |
| Legal Drafts & Website Links | `/legal/privacy`, `/legal/terms` (`LegalScreen`, `kLegalTextIsFinal = false`) | Unreviewed legal drafts with warning banner; `"Opening links is coming later"` | Lawyer-finalised policy/terms (`kLegalTextIsFinal = true`) + `url_launcher` |
| Rate & Share App | `RateAppDialog`, `AboutScreen`, Drawer | `"Opening the store is coming later"` / `"Share is coming later"` using `buildShareText` | `url_launcher` Play Store link + `share_plus` + Play In-App Review |
| Storage & Cache | `/storage` (`StorageScreen`, `storageUsageProvider`) | Derived from mock library/OCR/trash/localBackups + seeded `142 MB` cache; `"Local backups"` opens `LocalBackupScreen` | Real directory sizes, free disk query & temp cache deletion |
| Account & Delete Account | `/account`, `/account/delete` (`MockAccountRepository`, `DeleteAccountController`) | Timed simulated steps with failure/retry, clears mock sign-in & Pro flag | Fresh Google OAuth re-auth, Supabase user deletion, Drive purge & Play web deletion URL |
