# kycs — KYC Simulation (Android / Flutter)

A Flutter Android app that walks a user through a simulated KYC flow
(document capture → liveness → submission). **It is not a real KYC
product.** Its purpose is to collect training material for recognition
software.

## Build

Requirements:
- Flutter stable ≥ 3.41 (Dart 3.11)
- Android SDK: compileSdk/targetSdk 36, minSdk 24
- JDK 17

```
flutter pub get
flutter analyze
flutter build apk --release
```

A GitHub Actions workflow at `.github/workflows/myrelease.yml` builds
`app-release.apk` and uploads it as an artifact on push to `main` or via
manual `workflow_dispatch`.

## Permissions

Requested on demand, per Android best practice:

| Permission | Used for |
|---|---|
| `CAMERA` | Document + selfie capture |
| `RECORD_AUDIO` | Continuous video recording |
| `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | Device-data location & Wi-Fi SSID/BSSID (required on Android 10+) |
| `READ_PHONE_STATE` / `READ_PHONE_NUMBERS` | Best-effort telephony data |
| `ACCESS_WIFI_STATE` / `ACCESS_NETWORK_STATE` | Connectivity and Wi-Fi info |
| `WRITE_EXTERNAL_STORAGE` (≤ API 28) | Offline bundle written to Downloads |
| `INTERNET` | API + uploads |

Denied permissions do not block the flow — affected fields are left
empty, except camera (required for the capture screens).

## Architecture

```
lib/
  main.dart                         ProviderScope + MaterialApp
  app/router.dart                   Named routes for 7 screens
  app/theme.dart                    M3 light/dark
  core/constants.dart               Base URL + defaults (offline)
  core/logger.dart
  data/
    api_client.dart                 Dio (15 s timeout on /start)
    kyc_repository.dart             start() / sendResult()
    models/                         Request & response DTOs (manual parse)
  state/
    session_controller.dart         Online/offline, captured files, upl_urls
    upload_controller.dart          Per-file progress + overall
  services/
    upload_service.dart             PUT w/ 3-attempt exponential backoff
    device_data_service.dart        Device / location / network / telephony
    offline_bundle_service.dart     data.json → zip → share
    permissions_service.dart
  features/
    welcome/                        WebView + Proceed
    user_form/                      email + ref_code + country → /start
    doc_select/                     Two large labelled buttons
    doc_capture/                    Continuous video + 1-or-2 photos
    liveness/                       Phase A prompts + Phase B color flashes
    additional/                     Conditional extra text field
    submission/                     Progress UI + success / zip-share
  widgets/                          Small shared widgets
```

State management: **Riverpod**. HTTP: **Dio**. Camera: **camera**.
Face detection: **google_mlkit_face_detection**.

## Offline mode

Any failure of `POST /api/v1/start` (network, ≥15 s timeout, non-2xx,
bad JSON, or a missing required field) flips the session to offline
mode. In offline mode the app:

- uses built-in defaults (`Passport`, `ID card`, the 6 liveness colors
  from the spec, default capture messages), skips the extra-field
  screen, and **does not attempt any uploads**;
- on submission, writes `data.json`, zips all media +
  `data.json` into `kyc_<unix_ts>.zip` in the device's Downloads
  directory (falling back to external/app storage if Downloads isn't
  writable), and launches the system share sheet.

## Third-party packages

`flutter_riverpod`, `dio`, `webview_flutter`, `country_picker`,
`permission_handler`, `camera`, `google_mlkit_face_detection`,
`device_info_plus`, `package_info_plus`, `geolocator`,
`connectivity_plus`, `network_info_plus`, `path_provider`, `archive`,
`share_plus`, `screen_brightness`, `intl`.

## Platform notes & known limitations

- **Video codec**: the `camera` plugin does not expose codec selection
  on Android — it records H.264 MP4 by default. Selecting H.265 would
  require a custom Kotlin platform channel using `MediaRecorder` /
  CameraX directly; documented as out-of-scope per the brief's "your
  choice" allowance.
- **Cellular / SIM data**: Privileged fields (ICCID, neighbor cells,
  raw RSRP) require `READ_PRIVILEGED_PHONE_STATE`, which is only
  granted to system-signed apps. The collector records best-effort
  fields only and leaves the rest empty.
- **Downloads folder on API 29+**: relies on
  `path_provider.getDownloadsDirectory()`. If the platform refuses, the
  bundle is written to app external storage and still shared through
  the system share sheet.
- **iOS**: out of scope.

## End-to-end verification

1. `flutter pub get && flutter analyze` — zero issues.
2. `flutter build apk --debug` and install on a physical device.
3. Online: network up → walk the 7 screens → confirm `result` returns
   2xx and all 11 PUTs succeed in the upload list.
4. Offline: enable airplane mode → submit the form → confirm offline
   mode is entered, captures proceed, and the zip is created in
   Downloads before the share sheet opens.
5. Deny location / phone on first prompt → flow continues, related
   fields in `data.json` / `device_data` are empty.
6. Toggle system dark mode → liveness stays white; other screens adapt.
