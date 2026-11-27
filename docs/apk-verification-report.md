# Clean-Room APK Verification & Before/After Audit (`7mlne-ar-noads.apk`)

> **Verdict:** **PASS** — Zero ad SDKs, zero trackers, zero invasive permissions, verified v2 RSA-2048 release signature, Arabic RTL (`حملني`), `ACTION_SEND` share receiver, `FileProvider`, and custom launcher icons confirmed.  
> **Target APK:** `c:\Users\Youseef\Desktop\snap\7mlne-ar-noads.apk`  
> **SHA-256:** `d8614f33d0c0f5a420d869010231c2712dd8785c78b8a3a812dfdabbdee61059`  
> **Size:** `62,810,377` bytes (`59.90 MB`, universal fat APK bundling `arm64-v8a`, `armeabi-v7a`, and `x86_64` Flutter/Dart AOT libraries)  
> **Baseline:** `c:\Users\Youseef\Desktop\snap\7mlne.apk` (`docs/re-manifest-and-assets.md`)

---

## 1. Evidence Ledger

| Evidence ID | Tool / Command | Result |
|---|---|---|
| **VER-01** | `apksigner verify --verbose --print-certs 7mlne-ar-noads.apk` | **PASS (exit 0):** `Verifies`, APK Signature Scheme v2 (`true`), RSA 2048-bit, 0 warnings. |
| **VER-02** | `aapt2 dump badging 7mlne-ar-noads.apk` | **PASS:** `package='com.hammelni.app'`, `versionCode='200'`, `versionName='2.0.0'`, `minSdkVersion='24'`, `targetSdkVersion='36'`, `application-label='حملني'`. |
| **VER-03** | `aapt2 dump xmltree 7mlne-ar-noads.apk --file AndroidManifest.xml` | **PASS (149 lines):** Confirmed `supportsRtl=true`, 10 clean permissions, `ACTION_SEND` (`text/plain`) on `MainActivity`, `FileProvider` declarations, 0 ad/tracker components. |
| **VER-04** | `aapt2 dump resources 7mlne-ar-noads.apk` (`0x7f0c0000` / `ic_launcher`) | **PASS:** `mipmap/ic_launcher` (`0x7f0c0000`) + adaptive `drawable/ic_launcher_background` (`0x7f07005f`) & `drawable/ic_launcher_foreground` (`0x7f070060`) present. |
| **VER-05** | Python `zipfile` + DEX `type_ids` & raw byte scan (`verify_new_apk.py`) | **PASS:** 1 DEX (`3,075` classes), 12 `.so` libs, 313 ZIP entries, **0 hits** across all 27 forbidden ad/tracker/backend signatures. |

---

## 2. Before vs. After Comparison

| Metric | Original (`7mlne.apk`) | Clean-Room (`7mlne-ar-noads.apk`) | Delta / Outcome |
|---|---|---|---|
| **Package Name** | `com.snaptube.premium` | `com.hammelni.app` | Clean-room identity |
| **App Label** | `Snaptube` | `حملني` | Arabic-first branding |
| **Version** | `7.69.0.76950110` (`76950110`) | `2.0.0` (`200`) | Clean release |
| **SDK Levels** | `minSdk 21`, `targetSdk 36` | `minSdk 24`, `targetSdk 36` | Modern Android 7+ → 16 |
| **RTL Support** | `supportsRtl=true` | `supportsRtl=true` | Verified |
| **APK Signing** | v1/v2/v3, RSA-1024 (`CN=wandoujia`), v1 warnings | **v2, RSA-2048 (`CN=7mlne, L=Cairo, C=EG`), 0 warnings** | Stronger key, clean sig |
| **Total ZIP Entries** | `3,542` | `313` | **-91.2%** |
| **DEX Files / Classes** | `6` DEX / `50,965` classes | `1` DEX (`2.37 MB`) / `3,075` classes | **-94.0% classes** |
| **Native `.so` Libraries** | `36` (incl. Pangle, Crashlytics, Matrix, Daemons) | `12` (Flutter/Dart/DataStore across 3 ABIs only) | **0 ad/daemon/APM libs** |
| **Declared Permissions** | `26` (incl. `AD_ID`, `QUERY_ALL_PACKAGES`, `SYSTEM_ALERT_WINDOW`, `PACKAGE_USAGE_STATS`, `MANAGE_EXTERNAL_STORAGE`, `REQUEST_INSTALL_PACKAGES`) | `10` (only `INTERNET`, `ACCESS_NETWORK_STATE`, `POST_NOTIFICATIONS`, scoped storage/media, `WAKE_LOCK`, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`) | **-16 invasive/ad perms** |
| **Activities / Aliases** | `125` + `3` aliases | `2` (`MainActivity`, `WebViewActivity`) | **-98.4%** |
| **Services** | `28` (incl. `AdRedirectService`, `RebirthJobService`, `KeeperService`, `AppMeasurementService`) | `0` | **-100% background daemons** |
| **Receivers** | `28` | `2` (`SharePlusPendingIntent`, `ProfileInstallReceiver`) | **-92.9%** |
| **Providers** | `11` (incl. `SensorsData`, `FirebasePerf`, `UDIDProvider`) | `4` (`FileProvider`, `openfile.FileProvider`, `ShareFileProvider`, `InitializationProvider`) | **0 tracker providers** |
| **Ad Networks & Mediation** | `9` (Pangle, Mintegral, InMobi, AdMob, Vungle, PubNative, OMID, Snaptube Ads, MoPub/AppLovin) | **`0`** | **100% removed** |
| **Analytics / Trackers** | `6` (SensorsData, Firebase suite, APM Insight, Matrix, Zendesk/Intercom, UDID) | **`0`** | **100% removed** |

---

## 3. Signing Verification Details (VER-01)

- **Status:** `Verifies` (exit code `0`, zero warnings)
- **Scheme:** APK Signature Scheme v2 (`true`)
- **Signer #1 DN:** `CN=7mlne, OU=Mobile, O=7mlne, L=Cairo, ST=Cairo, C=EG`
- **Key Algorithm / Size:** `RSA` / `2048` bits
- **Certificate SHA-256:** `c42f1fedba640c23cf74dd9fd0b97699d393674c735bcc04725875cfc5805e6c`
- **Public Key SHA-256:** `17ee38693c1d70c3b0e2e351611940f5cf1ef43a4acc7251f9d8b33514bd9f63`

---

## 4. Manifest, Intent Filters & Resource Verification (VER-02, VER-03, VER-04)

- **Launcher & Share Entry (`com.hammelni.app.MainActivity`, `exported=true`):**
  - `android.intent.action.MAIN` + `android.intent.category.LAUNCHER`
  - `android.intent.action.SEND` + `android.intent.category.DEFAULT` + `mimeType="text/plain"` (Share-to-Download verified)
- **File Sharing Providers (`exported=false`, `grantUriPermissions=true`):**
  - `androidx.core.content.FileProvider` (`com.hammelni.app.fileprovider`)
  - `com.crazecoder.openfile.FileProvider` (`com.hammelni.app.fileProvider.com.crazecoder.openfile`)
  - `dev.fluttercommunity.plus.share.ShareFileProvider` (`com.hammelni.app.flutter.share_provider`)
- **Launcher Icons (`resources.arsc`):**
  - `mipmap/ic_launcher` (`0x7f0c0000`, multi-density PNGs)
  - `drawable/ic_launcher_background` (`0x7f07005f`) & `drawable/ic_launcher_foreground` (`0x7f070060`)

---

## 5. Zero-Ad / Zero-Tracker DEX & Binary Scan (VER-05)

Scanned all `3,075` DEX class descriptors, raw DEX bytes, and all `313` ZIP entry names in `7mlne-ar-noads.apk` against all 27 forbidden signatures:
- **Ad SDKs:** `bytedance`, `pangle`, `mbridge`, `mintegral`, `inmobi`, `admob`, `gms.ads`, `google.ads`, `vungle`, `liftoff`, `pubnative`, `iab.omid`, `mopub`, `applovin` → **0 hits**
- **Analytics / APM / Support:** `sensorsdata`, `firebase`, `crashlytics`, `apm.insight`, `tencent.matrix`, `zendesk`, `intercom` → **0 hits**
- **Original App / Backend Domains:** `snaptube`, `thejeu.com`, `snaptubeapp.com`, `snaptube.app`, `wandoujia`, `dayuwuxian` → **0 hits**

---

## 6. Notes & Remaining Scope Boundaries

- **APK Size (`59.90 MB`):** Larger than the original `29.67 MB` APK solely because `flutter build apk --release` builds a universal fat APK containing 3 ABI slices (`arm64-v8a`, `armeabi-v7a`, `x86_64`) of `libflutter.so` + `libapp.so`. Splitting per ABI (`--split-per-abi`) would reduce per-device APK size to ~20 MB if desired later.
- **Static Scope:** This report covers static binary, manifest, signature, and resource verification; live device/emulator runtime testing is outside this static audit scope.
