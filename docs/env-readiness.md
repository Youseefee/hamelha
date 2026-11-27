# Build Environment & Tooling Readiness (`7mlne` Rebuild)

## 1. Local Toolchain Summary

| Component | Status | Version / Path |
| :--- | :--- | :--- |
| **OS** | Ready | Windows 11 (26H2, 10.0.26300.9818) |
| **Java / JDK** | Ready | OpenJDK `17.0.20.1` LTS (`JAVA_HOME=C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot`), `javac 17.0.20.1` |
| **Flutter** | Ready | `3.47.2` (channel `stable`) at `C:\flutter` |
| **Dart** | Ready | `3.13.2` (DevTools `2.60.0`) |
| **Node.js** | Installed | `v24.13.0` (`npm 11.6.2`) |
| **Python** | Installed | `3.14.3` |
| **Gradle Cache** | Ready | `C:\Users\Youseef\.gradle` (`caches`, `daemon`, `kotlin-profile`, `wrapper\dists\gradle-9.3.1-all`) |
| **Internet / Pub** | Ready | `https://pub.dev` → HTTP 200; `flutter doctor -v` confirmed all network resources available |

---

## 2. Android SDK (`C:\Users\Youseef\AppData\Local\Android\Sdk`)

- **Platforms:** `android-34`, `android-35`, `android-36`, `android-37.0`
- **Build-Tools:** `36.0.0`
  - `aapt2.exe`: present
  - `apksigner.bat`: present
  - `zipalign.exe`: present
  - `dexdump.exe`: present
- **Command-Line Tools:** `latest`, `latest-2`, `latest-verified`
- **NDK:** `28.2.13676358`
- **Platform-Tools:** `adb.exe`, `fastboot.exe`, `sqlite3.exe`, etc.
- **Licenses:** All standard licenses accepted (`android-sdk-license`, `android-sdk-preview-license`, `android-googletv-license`, `android-googlexr-license`, `android-sdk-arm-dbt-license`, `google-gdk-license`, `intel-android-extra-license`, `microxr-sysimage-license`, `mips-android-sysimage-license`).

---

## 3. Environment Variable & `flutter doctor` Caveats

- `JAVA_HOME` is **already set** globally (`C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot`).
- `ANDROID_HOME` and `ANDROID_SDK_ROOT` are **NOT set** in the default PowerShell session.
- `flutter doctor -v` passed Flutter (`3.47.2`), Windows, Chrome, Connected devices, and Network resources, but its `Android toolchain` check timed out after 4m30s (and `flutter config --list` showed no explicit `android-sdk` path).
- **Required for every Android/Flutter build command:**
  ```powershell
  $env:ANDROID_HOME = "C:\Users\Youseef\AppData\Local\Android\Sdk"
  $env:ANDROID_SDK_ROOT = "C:\Users\Youseef\AppData\Local\Android\Sdk"
  ```
  Also ensure `android/local.properties` contains:
  ```properties
  sdk.dir=C:\\Users\\Youseef\\AppData\\Local\\Android\\Sdk
  ```

---

## 4. REA CLI Status

- Running `npx -y rea-agents@latest --help` pulled `rea-agents@6.10.1`, which emitted `EBADENGINE` on Node `v24.13.0` (requires `^22.23.4 || ^24.22.1 || >=26.12.1`) and stalled during `prebuild-install`.
- **Guidance:** Do not rely on `rea-agents` CLI on this machine. Use Android SDK `build-tools/36.0.0` (`aapt2.exe`, `apksigner.bat`, `dexdump.exe`) and Python `3.14.3` directly.

---

## 5. Recommended Clean-Room Stack

### Recommendation: **Flutter 3.47.2 (Material 3 + Native RTL Arabic)**

| Criterion | Flutter 3.47.2 (Material 3 RTL) | Native Kotlin + Jetpack Compose |
| :--- | :--- | :--- |
| **Local Readiness** | Pre-installed (`3.47.2`), Dart `3.13.2`, pub.dev reachable | JDK 17 + SDK 34–36 + Gradle 9.3.1 cached |
| **Arabic RTL UI** | First-class (`flutter_localizations`, `Locale('ar')`, automatic mirroring) | Good (`CompositionLocalProvider(LocalLayoutDirection provides Rtl)`), more boilerplate |
| **Build Speed & Ergonomics** | Single-command `flutter build apk --release`, fast UI iteration | Requires setting up full Gradle/Compose/AGP project from scratch |
| **Android Native Features** | `webview_flutter`, `dio`, `just_audio`/`video_player`, plus thin Kotlin `MethodChannel` in `MainActivity.kt` for `ACTION_SEND` share intents & WhatsApp Status SAF | Direct access to `WebView`, `Media3/ExoPlayer`, `DownloadManager`, `ACTION_SEND` |

**Verdict:** Use **Flutter 3.47.2 (Material 3, Arabic RTL)** as the primary UI/app framework, with minimal Kotlin platform glue in `android/app/src/main/kotlin/.../MainActivity.kt` for `ACTION_SEND` share intents and MediaStore/SAF file saving. Target `minSdk = 21`, `compileSdk = 36`, `targetSdk = 36` (matching the installed SDK `android-36` and `build-tools/36.0.0`).

---

## 6. Exact Build & Verification Commands (PowerShell)

### 6.1 Configure SDK & Build Debug / Release APK
```powershell
$env:ANDROID_HOME = "C:\Users\Youseef\AppData\Local\Android\Sdk"
$env:ANDROID_SDK_ROOT = "C:\Users\Youseef\AppData\Local\Android\Sdk"

# Fetch dependencies
flutter pub get

# Build debug APK (fast sanity check)
flutter build apk --debug

# Build release APK (signed via android/key.properties or debug-signed for local testing)
flutter build apk --release
```

### 6.2 Generate a Local Release Keystore (one-time)
```powershell
keytool -genkeypair -v `
  -keystore android\app\release-keystore.jks `
  -alias 7mlne_release `
  -keyalg RSA -keysize 2048 -validity 10000 `
  -storepass 7mlne2026 -keypass 7mlne2026 `
  -dname "CN=7mlne, OU=Mobile, O=7mlne, L=Cairo, S=Cairo, C=EG"
```

### 6.3 Verify Output APK with Android SDK `build-tools/36.0.0`
```powershell
$bt = "C:\Users\Youseef\AppData\Local\Android\Sdk\build-tools\36.0.0"
$apk = "build\app\outputs\flutter-apk\app-release.apk"

& "$bt\aapt2.exe" dump badging $apk | Select-String "package:|sdkVersion:|targetSdkVersion:|application-label"
& "$bt\apksigner.bat" verify --verbose $apk
```
