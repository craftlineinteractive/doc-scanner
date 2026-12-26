# Design Spec: Runtime Permissions & Connectivity (`F-004`, `F-005`)

> **Scope:** ask Android for the camera for real, know whether a network is available, and share one Wi-Fi-only rule between OCR language downloads and backup. No new screens. The one UI addition is "Skip for now" on the offline Sign-In page. Demo mode behaves as before.

## 1. Packages

| Package | Version | Licence | Why this version |
|---|---|---|---|
| `permission_handler` | `^12.0.3` | MIT | Newest 12.x. 13.x needs `compileSdk 37`; the project stays on 36 |
| `connectivity_plus` | `^7.3.2` | BSD-3-Clause | Newest; builds with AGP 9.0.1 |

Both were checked with a release build before any code was written on top of them.

**Manifest.** We declare `CAMERA`, with `android.hardware.camera` and `.autofocus` as not required so Google Play does not hide the app from devices without them. `connectivity_plus` adds `ACCESS_NETWORK_STATE`. `androidx.core` adds its own private `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. Nothing adds `INTERNET`, and we do not either. We never declare `READ_MEDIA_IMAGES` or storage permissions.

## 2. Permissions

`PermissionService` (`system_states/domain/permission_service.dart`) has `status`, `request`, `openSettings` and `settlePendingRequest`. The real one is registered only in `productionOverrides`; demo and tests get `InMemoryPermissionService`.

| Status | Meaning |
|---|---|
| `notAsked` | Android will show its dialog |
| `notRequired` | This feature needs no permission |
| `granted` / `limited` | Usable |
| `denied` | Refused, can ask again |
| `permanentlyDenied` | Android no longer shows the dialog; only phone settings help |
| `restricted` | Blocked by device policy |
| `PermissionFailed` | The check itself failed; never treated as granted |

Rules:

1. Nothing is requested at app start. The camera is requested from the onboarding permissions screen or on opening the camera.
2. A grant is never saved. It is read again when the app resumes, because the user can revoke it and "Only this time" expires.
3. One request at a time. A second tap joins the running request.
4. **Photos** are `notRequired`: import will use the Android photo picker. The row keeps its "Optional" badge and never shows "Allowed".
5. **A "permanently denied" reading is not trusted on its own.** The package remembers the first refusal, so an expired "Only this time" after an earlier refusal also reads as permanent. Opening the camera, or returning from phone settings, therefore makes one request. If the refusal really is permanent Android answers at once without a dialog.
6. Android can drop a request without answering it. One second after the app resumes, a request that is still open is settled from the current status, so the screen cannot hang.
7. Until the answer is known the camera page is plain black. It never shows the viewfinder without permission.

## 3. Connectivity

`ConnectivityService` (`system_states/domain/connectivity_service.dart`) gives `current`, `changes`, `refresh` and `reportRequestFailure`.

**It means a network is available, not that the internet was reached.** A Wi-Fi network with a login page or no internet still counts as online. No server is contacted. A later feature whose real request fails calls `reportRequestFailure()`, which reads the network again; that feature must show its own error.

- First value: published at once. Going online or changing type: at once.
- Going offline: published after 1.5 s without a network, so moving from Wi-Fi to mobile does not flash the banner.
- Equal values are not repeated. The network is read again on resume.
- Unknown (not read yet, or the read failed) does not show the banner, but the Wi-Fi-only rule asks first.

The banner's dismissal resets whenever the connection status changes.

## 4. Wi-Fi-only rule

`decideNetworkUse` (`system_states/domain/wifi_only_rule.dart`) is the only place this is decided.

| Network | Wi-Fi only on | Wi-Fi only off |
|---|---|---|
| None | offline | offline |
| Wi-Fi, ethernet (with or without VPN) | allowed | allowed |
| Mobile, other (Bluetooth, satellite) | ask | allowed |
| VPN alone | ask | allowed |
| Any of the above mixed with mobile or other | ask | allowed |
| Unknown | ask | allowed |

Wi-Fi and ethernet count as unmetered because they normally cost nothing per MB. Android reports a VPN together with the network beneath it, so that network decides. **Limit:** a phone hotspot looks like ordinary Wi-Fi; the package does not report Android's own "metered" flag.

Downloads and backup are still simulated. When offline, a download shows the existing "You are offline" message and backup shows its existing "Could not reach Google Drive" error.
