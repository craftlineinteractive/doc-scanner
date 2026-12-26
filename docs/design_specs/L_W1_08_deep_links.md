# Design Spec: Links Into the App (`F-007`, without app lock)

> **Scope:** what a `docscanner://` link from another app or a web page may open, when it opens, and what sits beneath it. No new screens, no new packages, no custom Kotlin. Demo and debug builds behave as before.

## 1. Audit: how links behaved before (release build of `a489e4f`, `emulator-5554`)

| Case | Before |
|---|---|
| Manifest | One `VIEW` filter for the whole `docscanner` scheme, `singleTop`, activity exported. Enough as it is |
| First run | The link opened at once. Onboarding, permissions and sign-in were skipped |
| Closed app | Opened over Home. The splash was skipped |
| Background, open | Replaced the whole stack with Home and the target, whatever the user was doing |
| `/account/delete`, `/export` | Opened directly |
| `/dev/*` | Home in release |
| Unknown or malformed | "This page isn't available", without Home beneath it |
| Missing folder | The first folder in the library opened instead |
| Android's own start option (`--es route /account/delete`) | The router reads it, so any path could be opened without the scheme |
| Android kills the app, user returns | The app restarts at Home and opened the old link again |
| Back to leave, then recent apps | Android starts the app with the old link again |

## 2. Path of a link

`ExternalLinkController` (`lib/app/links/`) is registered before the router, so links reach it first.

1. **Read.** The link that started the app comes from the platform's start route; later ones from `didPushRouteInformation`. In release the router ignores the platform's start route and sends anything with a scheme to Home, as a second lock.
2. **Check.** `parseExternalLink` returns a typed result. It is pure and never throws.
3. **Wait** until nothing in section 4 applies. Only the latest link is kept, in memory.
4. **Look up** a document or folder once the library has loaded (at most 5 s).
5. **Open once**: go to Home, then push the target. If the target is already on top, nothing happens.

## 3. What a link may open

`kExternalLinkPolicies` has one decision for every route in `kAllAppRoutes`. Default is deny, and a test fails when a new route has no decision.

| Result | Routes |
|---|---|
| Opens | search, favourites, documents, tags, trash, settings, themes, PDF settings, app language, OCR languages, PDF tools, QR history, QR generator, signatures, premium, storage, backup, account, help, feedback, about, privacy, terms |
| Opens after a check | `/viewer/pages?id=`, `/page-manager?id=`, `/viewer/saved?id=&page=`, `/folders/<id>` |
| Settings instead | app lock settings, PIN setup, PIN check, saved emails, local backup, import and export |
| Account instead | delete account |
| PDF tools instead | PDF viewer, merge, split, compress, page size, rotate/delete pages, images to PDF, text to PDF |
| Home | home, first-run screens, camera, adjust, review, arrange, new-scan viewer, OCR result, sign placement, annotate, watermark, export, export success, lock, every developer and preview route |

**Format.** Scheme `docscanner`, as `docscanner:///path` or `docscanner://path`. At most 512 characters. No user info, port, control character, space or backslash. No dot or escape in the path, checked before parsing because `Uri` resolves `..` silently. While the app runs, Flutter parses the link first, so `..` arrives already resolved; the resolved path then gets the same decision as any other link. Ids are 1 to 64 letters, digits, `-` or `_`; a page is up to 3 digits and is limited to the document's last page. Repeated ids are refused. Every other parameter is dropped.

**Bad links** go to Home with the existing "This page isn't available" page.

## 4. When a link waits

| Situation | What happens |
|---|---|
| Splash or first run | Waits for the last first-run step. If the saved flags cannot be read, the splash goes Home and the link follows |
| App lock on screen | Waits for unlocking |
| Dialog, sheet, menu or running job | Waits for it to close; a message says so |
| Annotate, rotate/delete pages, feedback | The existing "discard?" question appears. Staying keeps the work and the link |
| Other screens that can hold unsaved work (`kLinkWorkRoutes`) | No leave question exists, so the link waits and a message says so |
| A bad or refused link during any of these | Dropped with a message. The work stays |

Screens without a leave question: camera, adjust, review, arrange, new-scan viewer, OCR result, sign placement, watermark, export, merge, split, compress, page size, images to PDF, text to PDF, QR generator, themes, PIN setup, PIN check, delete account.

## 5. Documents and folders

| Found | Shown |
|---|---|
| In the library | The document or folder |
| Locked document | Home and "This document is locked." |
| In Trash | Home and "This document is in Trash." or "This folder is in Trash." |
| Deleted or never existed | "Document not found" or "This page isn't available", with "Go to Home" |
| Library cannot be read | "This page isn't available" |

**App-lock hook.** `lockedLinkCheckProvider` decides whether a locked document may open. It always refuses for now. `F-043`/`F-046` replace it with the PIN check; nothing else has to change.

## 6. Used once

- **Rotation** does not recreate the activity.
- **Android kills the app in the background.** Android then hands over the same link. When a link is used, a mark is written into Android's saved state, which exists only in this case. A restart with the mark ignores the link; tapping the same link again later still works.
- **Leaving with Back, then recent apps.** Android starts the app with the old link and no saved state, so Dart cannot tell it from a new tap. `android:autoRemoveFromRecents="true"` removes the finished app from recents. An app opened from its icon stays in recents, because Back only moves it to the background.

**Not restored after Android kills the app:** the screen the user was on. The app restarts at Home. Restoring screens needs state saving in every screen and is outside this scope. A link that was waiting for an editor is lost with it.

## 7. Privacy

Logs hold the kind (`screen`, `document`, `folder`, `home`, `notAllowed`, `invalid`) and the outcome, never the link, an id or a parameter. No message contains a title.

## 8. Debug and demo builds

The controller is off when `strictLinksProvider` is false (debug and profile). The router handles links as before, so developer routes and preview parameters keep working.
