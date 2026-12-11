# Coming Later Inventory: Simulated & Dummy Actions

This document tracks all features, capabilities, and behaviors in **Doc Scanner** that are currently simulated with mock data or toast notifications ("*is coming later*") as specified in the Phase 1 UI-only milestone deliverables (M1 through M13). Note that **Global Search** and **First-Run Onboarding / Permissions / Sign-In UI** were completed in M11, **Folder Detail, Sort, Move, Merge, Multi-Selection, and Document Options** were completed in M12, and **Export & Backup and Sync UI** were completed in M13.

---

## 1. Authentication, Permissions & Cloud Services
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Google Sign-In Flow | Sign-In (`/sign-in`), Backup (`/backup`) & Drawer | Mock loading delay updating `drawerUserProvider`, Skip, and Error gallery states | Google Sign-In SDK / OAuth2 / Firebase Auth |
| Sign-In Legal Links | Sign-In (`/sign-in`) | Snackbars: `"Terms of Service is coming later"` / `"Privacy Policy is coming later"` | WebView or external browser policy URLs |
| Runtime OS Permissions | Permissions (`/permissions`) | Mock `PermissionsNotifier` toggling `Required`/`Optional` to `Allowed`; Denied `"Open Settings"` shows `"Opening Settings is not available in the UI preview"` | `permission_handler` native runtime dialogs & App Settings intent |
| Cloud Sync & Google Drive Backup | Backup (`/backup`), Settings (`/settings`), Drawer | Simulated `BackupController` state machine (signed-out, ready, running 78%, paused, complete, 4 error states), `RestoreSheet`, `RestoreProgressDialog`, `AutoBackupFrequencySheet` (`MockBackupRepository`); `"Switching Google accounts is coming later"`, `"Managing Drive storage is coming later"` | Google Drive REST API (`drive.appdata` hidden app data folder) |
| Auto Local Backup and Restore | Settings (`/settings`) | Snackbar toast `"Auto Local Backup and Restore is coming later"` | Local archive backup scheduler & storage picker |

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
| Merge / Split Files | PDF Toolkit (`/pdf-viewer?toolkit=true`) | Snackbar: `"Merge Files is coming later"` / `"Split PDF is coming later"` | `pdf` / `syncfusion_flutter_pdf` package manipulation |
| PDF Password Protection | PDF Toolkit | Interactive dialog collecting password and returning simulated success toast | PDF encryption standard AES-256 via native PDF library |
| Convert to Image / Text / ZIP | PDF Toolkit | `To Text` opens OCR Result; `To Image` opens `ExportSheet` (JPG); `To ZIP` shows snackbar | Background isolate export pipeline producing file archives |
| Export Flow & Success Actions | Export (`/export`, `/export/success`) | Full `ExportSheet` (PDF/JPG/PNG/Word/TXT), `SetPasswordDialog` (Pro-gated), `ExportProgressDialog`, `ExportSuccessScreen`; buttons trigger `"Opening files is coming later"`, `"Share is coming later"`, `"Upload is coming later"` and simulated `"Path copied"` | Native `pdf` / image / DOCX generators, OS file opener & Drive queue uploader |
| Share Document | PDF Bottom Dock, Viewer, Home Selection Bar, OCR | Most viewer/PDF/Home entry points open `ExportSheet`; direct Share CTAs show `"Share is coming later"` | `share_plus` native OS share sheet |
| Print Document | PDF Bottom Dock | Snackbar: `"Print is coming later"` | Android Print Spooler (`printing` package) |

---

## 4. OCR & Global Search
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| Text Recognition Engine | Scan Review & OCR Result (`/ocr-result`) | Mock pre-parsed text from legal consulting agreement | Google ML Kit Text Recognition (`google_mlkit_text_recognition`) |
| Search within Scanned Text & Global Search | Global Search (`/search`) & Page Manager | Pure Dart `search()` over mock index & OCR snippets; highlights matched tokens | Full-text SQLite FTS5 / inverted search index |
| Voice Search | Global Search (`/search`) | Mic icon shows `"Voice search is coming later"` | Speech-to-text (`speech_to_text`) |
| Copy Scanned Text | OCR Result Screen | Floating `"Copied to Clipboard!"` toast | `flutter/services` `Clipboard.setData` |

---

## 5. Monetization & Security
| Feature | Location | Current Simulation | Planned Real Integration |
|---|---|---|---|
| In-App Purchases | Premium Paywall (`/premium`) | Plan selection, terms links, simulated purchase snackbars | Google Play Billing (`in_app_purchase` package) |
| App Lock / Protect Document | Settings (`/settings`) | Settings tile with `"Protect Document is coming later"` toast | `local_auth` biometric (fingerprint/Face ID/PIN) prompt |
