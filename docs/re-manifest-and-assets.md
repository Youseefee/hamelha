# APK Structure, Manifest, Resources & SDK Analysis (`7mlne.apk`)

> **Target:** `c:\Users\Youseef\Desktop\snap\7mlne.apk`  
> **SHA-256:** `4528dddaa857c47e9ba74a0488d821a518678dab76f7d1f99260132d5a1153c7`  
> **Size:** `31,111,012` bytes (`29.67 MB`)  
> **Scope:** Static structure, decoded `AndroidManifest.xml`, APK signing metadata, third-party/ad/analytics SDK inventory, and UI/visual resources. No runtime execution or decompilation of method bodies was performed in this pass.

---

## 1. Evidence & Tooling Ledger

| Evidence ID | Tool / Command | Scope & Status |
|---|---|---|
| **EV-01** | `npx -y rea-agents@latest inspect-apk-signature ... --json` | **Blocked / Timed out (>60s):** `rea-agents@6.10.1` emitted `EBADENGINE` warning (requires Node `^22.23.4 \|\| ^24.22.1 \|\| >=26.12.1`; host is `v24.13.0`) and stalled during `prebuild-install` native addon fetch. Fell back to Android SDK Build-Tools `36.0.0` + Python binary/DEX parsers. |
| **EV-02** | `aapt2 dump badging 7mlne.apk` (`build-tools/36.0.0`) | **Complete:** Package identity, SDK levels, permissions, localized app labels. |
| **EV-03** | `aapt2 dump xmltree 7mlne.apk --file AndroidManifest.xml` | **Complete (`3,789` lines):** Full decoded manifest tree (components, intent filters, meta-data, providers, services). |
| **EV-04** | `aapt2 dump resources 7mlne.apk` | **Complete (`64,197` lines):** Full `resources.arsc` table (types, colors, strings, drawables, mipmaps, layouts). |
| **EV-05** | `apksigner verify --verbose --print-certs 7mlne.apk` | **Complete:** APK Signature Schemes v1/v2/v3 verification, signer DN, key algorithm, certificate & public key digests. |
| **EV-06** | Python `zipfile` + DEX header/type_ids parser | **Complete:** All `3,542` ZIP entries, `lib/`, `assets/`, `META-INF/`, `*.properties`, and all class/package prefixes across `classes.dex`–`classes6.dex`. |

---

## 2. App Identity & Framework / Tech Stack (Observed)

### Package & Build Metadata (EV-02, EV-03)
- **Package Name:** `com.snaptube.premium`
- **App Label:** `Snaptube` (localized across ~80+ locales, all `"Snaptube"`)
- **Version:** `versionName="7.69.0.76950110"`, `versionCode=76950110`
- **SDK Levels:** `minSdkVersion=21`, `targetSdkVersion=36`, `compileSdkVersion=36` (`platformBuildVersionName="16"`)
- **Application Class:** `com.snaptube.premium.app.PhoenixApplication`
- **Distribution Channel (`assets/channel.mf`):** `tube_snaptubecom`
- **Application Flags:** `persistent=true`, `allowBackup=false`, `hardwareAccelerated=true`, `largeHeap=true`, `supportsRtl=true`, `extractNativeLibs=true`, `usesCleartextTraffic=true`, `requestLegacyExternalStorage=true`, `preserveLegacyExternalStorage=true`

### Framework & Tech Stack (EV-06)
- **Primary Stack:** **Native Android (Java + Kotlin)** — **NOT** Flutter, React Native, Cordova, Ionic, Xamarin, or Sketchware (zero Flutter/RN/Cordova artifacts in `lib/` or `assets/`).
- **DEX Footprint:** 6 DEX files (`classes.dex` 8.47 MB, `classes2.dex` 8.94 MB, `classes3.dex` 8.98 MB, `classes4.dex` 7.87 MB, `classes5.dex` 8.40 MB, `classes6.dex` 1.99 MB).
- **UI & Architecture Libraries (from `META-INF/*.version`, `*.kotlin_module`, DEX):**
  - **AndroidX:** AppCompat, Activity/Fragment KTX, RecyclerView, ViewBinding & DataBinding, Core Splashscreen, Lifecycle, WorkManager, Room, DataStore Preferences, Browser (Custom Tabs).
  - **Material Components:** `com.google.android.material`
  - **Dependency Injection:** Dagger (`com.google.dagger`) — Hilt/Koin absent.
  - **Async / Reactive:** Kotlin Coroutines (`kotlinx_coroutines_android`, `core`, `play_services`) + RxJava2/RxJava1 (`io.reactivex`, `rx.internal`, `rxlifecycle`).
  - **Networking & Serialization:** OkHttp3, Retrofit2, Cronet (`org.chromium.net`), Gson, Protobuf (`com.google.protobuf`), Square Wire (`com.squareup.wire`), Jsoup (`org.jsoup`), Mozilla Rhino JS engine (`org.mozilla.javascript` — 500 classes, used for web extraction/JS execution).
  - **Media & Images:** AndroidX Media3 / ExoPlayer (`androidx.media3.exoplayer`, `com.snaptube.exoplayer`), Glide (`com.bumptech.glide`), Picasso (`com.squareup.picasso`), Lottie (`com.airbnb.lottie`), Matisse image picker (`com.zhihu.matisse`), Beaglebuddy ID3 tagger (`com.beaglebuddy.id3`), BRVAH RecyclerView adapter (`com.github.CymChad.brvah`).
  - **Storage:** Tencent MMKV (`libmmkv.so`, `com.tencent.mmkv`), Room SQLite, DataStore.
- **Native Libraries (`lib/`, 36 `.so` files across `arm64-v8a` and `armeabi-v7a`):**
  - Core media/utility: `libvideo_v1.so`, `libvideo_v1_v7a.so`, `libmp3cvt.so` (MP3 conversion), `libfastmd5_v1.so`, `libimagehash.so`, `libmmkv.so`, `libzstd-jni-1.5.7-11.so`, `libnms.so`.
  - Crash/APM/Daemon/Ad native libs (candidates for removal in clean rebuild): `libcrashlytics*.so` (4 libs), `libdaemon_api20.so`, `libdaemon_api21.so`, `libbuffer_pgl.so`, `libfile_lock_pgl.so`, `libpglarmor.so`, `libtt_ugen_layout.so` (Pangle/ByteDance), `libmatrix-hookcommon.so`, `libmatrix-pthreadhook.so` (Tencent Matrix, `armeabi-v7a` only).
- **Resource Obfuscation:** AAPT2/R8 resource path shortening is enabled (`res/-1.xml`, `res/-2.png`, etc., `3,289` entries), while logical resource names remain intact in `resources.arsc`.

---

## 3. APK Signing Metadata (EV-05)

Verified via `apksigner verify --verbose --print-certs`:
- **Verification Status:** `Verifies`
- **Schemes:** v1 (JAR): `true` | v2: `true` | v3: `true` | v3.1: `false` | v4: `false` | SourceStamp: `false`
- **Signer #1 DN:** `CN=wandoujia, OU=wandoujia, O=wandoulabs, L=beijing, C=CN`
- **Key Algorithm / Size:** `RSA` / `1024` bits
- **Certificate Digests:**
  - SHA-256: `1bb6854e6a5dac4c08afde8167ac513bc994d9e7775a795c8b882fded334fe9e`
  - SHA-1: `be135353437d704f3a37e2b413d040a5ddff4f19`
  - MD5: `bf2aae1159354601d9100b052ad0d498`
- **Public Key SHA-256:** `e1750cdf2d9caefd79043593faf53828066335f3a882d53ff12a8e11e4a64218`
- **JAR Signing File:** `META-INF/DEAMON2.RSA`, `META-INF/DEAMON2.SF`, `META-INF/MANIFEST.MF` (note: `apksigner` warns that `META-INF/*.version` and `*.kotlin_module` entries are not covered by v1 JAR signature).

---

## 4. Decoded `AndroidManifest.xml` Summary (EV-02, EV-03)

### Permissions (26 Declared)
- **Network & Core:** `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `WAKE_LOCK`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `REORDER_TASKS`
- **Storage:** `READ_EXTERNAL_STORAGE` (maxSdk 32), `WRITE_EXTERNAL_STORAGE` (maxSdk 32), `MANAGE_EXTERNAL_STORAGE`
- **Foreground Services:** `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `FOREGROUND_SERVICE_SPECIAL_USE`
- **High-Privilege / Cleaner / Ad-related (remove in clean rebuild unless needed):** `REQUEST_INSTALL_PACKAGES`, `REQUEST_DELETE_PACKAGES`, `SYSTEM_ALERT_WINDOW`, `PACKAGE_USAGE_STATS`, `GET_PACKAGE_SIZE`, `KILL_BACKGROUND_PROCESSES`, `QUERY_ALL_PACKAGES`, `com.android.permission.GET_INSTALLED_APPS`
- **Ads / Analytics / Push:** `com.google.android.gms.permission.AD_ID`, `com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE`, `com.google.android.c2dm.permission.RECEIVE`, `com.snaptube.premium.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`

### Component Inventory
- **Activities:** `125` | **Activity Aliases:** `3` | **Services:** `28` | **Receivers:** `28` | **Providers:** `11`

### Key Entry Points, Deep Links & Intent Filters
- **Launcher Entry:** `activity-alias` `com.snaptube.premium.activity.MainExploreAlias` → target `com.snaptube.premium.activity.ExploreActivity` (`ACTION_MAIN` + `CATEGORY_LAUNCHER`).
- **Share-to-Download (`ACTION_SEND`):**
  - `com.snaptube.premium.activity.ActionSendDispatchActivity` (`exported=true`): `ACTION_SEND` for `text/plain`, `image/*`, `video/*` (receives shared URLs/media from other apps).
  - `com.snaptube.premium.activity.LockFromSendActivity` (`exported=true`): `ACTION_SEND` and `ACTION_SEND_MULTIPLE` for `video/*`, `audio/*`, `image/*` (Vault locking).
- **Web & Custom Scheme Deep Links (`ACTION_VIEW`):**
  - `com.snaptube.linkhook.LinkHandleActivity` (`exported=true`): `http`/`https` (`www.snaptubeapp.com` and generic `http`/`https` + `snaptube.intent.action.OPEN_WEBVIEW`).
  - `com.snaptube.premium.sites.SpeedDialActivity`: `app://app/speeddial`
  - `com.snaptube.premium.activity.CreditsActivity`: `app://app/credits`
  - `com.snaptube.premium.preview.audio.LocalMediaPreviewActivity`: `content://` for `video/*`, `audio/*`
  - `com.snaptube.premium.vault.ui.ImagePreviewActivity`: `content://` for `image/*`
- **Notable Services (28 total):**
  - Core download/playback: `com.phoenix.download.DownloadService`, `com.snaptube.premium.localplay.download.BackgroundDownloadService`, `com.snaptube.premium.service.PlayerService`, `com.snaptube.premium.playback.window.WindowPlaybackService`, `com.snaptube.premium.ClipMonitor.ClipMonitorService`, `com.snaptube.premium.notification.ToolbarService`.
  - Ad/Daemon/Analytics services (remove in clean rebuild): `com.snaptube.ads.selfbuild.AdRedirectService`, `com.snaptube.ads.daemon.RebirthJobService`, `com.snaptube.ads.keeper.StubService`, `com.snaptube.ads.keeper.KeeperService`, `com.snaptube.premium.ads.anomaly.AdCloseTaskMonitorService`, `com.google.android.gms.measurement.AppMeasurementService`, `AppMeasurementJobService`, `io.intercom.android.sdk.fcm.IntercomFcmMessengerService`, `FirebaseMessagingService`, `SessionLifecycleService`.
- **Notable Providers (11 total):**
  - App/IPC: `SnaptubeContentProvider`, `SnaptubeExportedProvider`, `MainProcessProvider`, `MessageProcessProvider`, `GenericFileProvider`, `UDIDProvider`, `InitProvider` (`com.dywx.hybrid`).
  - Third-party: `FirebasePerfProvider`, `SensorsDataContentProvider`, `PicassoProvider`, `androidx.startup.InitializationProvider`.

---

## 5. Third-Party Ad Networks, Analytics & Trackers (100% Removal Checklist)

All items below were **observed directly** in `classes*.dex`, `AndroidManifest.xml`, `lib/`, or `META-INF/` (EV-03, EV-06):

### Ad Networks & Mediation (Present — Strip Completely)
1. **Pangle / ByteDance Global Ad SDK (`v8.1.6.8`):** `com.bytedance.sdk` (`4,104` classes), `com.bytedance.adsdk` (`640`), `com.bykv.vk` (`192`), `com.pgl.ssdk` (`87`), `libbuffer_pgl.so`, `libfile_lock_pgl.so`, `libpglarmor.so`, `libtt_ugen_layout.so`, `META-INF/com/pangle/global/pag-sdk/verification.properties`.
2. **Mintegral (MBridge):** `com.mbridge.msdk` (`3,732` classes).
3. **InMobi:** `com.inmobi.media` (`1,584` classes), `com.inmobi.ads`, `com.inmobi.sdk`, `com.inmobi.adquality`, `com.inmobi.compliance`.
4. **Google AdMob / GMA SDK:** `com.google.ads` (`995` classes), `com.google.android.gms.ads.*`, `play-services-ads-identifier` (`18.0.1`).
5. **Liftoff / Vungle:** `com.vungle.ads` (`687` classes), `com.snaptube.ads_vungle`, `META-INF/vungle-ads_release.kotlin_module`, `META-INF/ads_vungle_release.kotlin_module`.
6. **PubNative / HyBid Mediation:** `net.pubnative.mediation` (`401` classes), `net.pubnative.AdvertisingIdClient`.
7. **IAB Open Measurement (OMID):** `com.iab.omid` (`394` classes).
8. **Snaptube Proprietary Ad & Keep-Alive Stack:** `com.snaptube.ads` (`346` classes), `com.snaptube.ad` (`137`), `META-INF/ads_release.kotlin_module`, `META-INF/mediation_release.kotlin_module`, `assets/ads_guide.json`, `AdRedirectService`, `RebirthJobService`, `KeeperService`, `StubService`, `libdaemon_api20.so`, `libdaemon_api21.so`.
9. **Legacy MoPub MRAID & AppLovin stubs:** `com.mopub.mraid` (`69` classes), `com.applovin.communicator` / `com.applovin.impl`.

### Analytics, Telemetry, Crash & Support Trackers (Present — Strip Completely)
1. **SensorsData Analytics:** `com.sensorsdata.analytics` (`535` classes), `SensorsDataContentProvider`, `AutoTrack=true`.
2. **Firebase Suite:** `com.google.firebase` (`603` classes) — Analytics (`21.3.0`), Crashlytics + NDK (`libcrashlytics*.so`), Performance (`20.3.0`), Remote Config (`21.2.0`), ABT (`21.0.2`), Dynamic Links (`21.1.0`), Messaging (`23.1.1`), `play-services-measurement*` (`21.3.0`).
3. **ByteDance APM Insight:** `com.apm.insight` (`215` classes).
4. **Tencent Matrix APM:** `com.tencent.matrix` (`122` classes), `libmatrix-hookcommon.so`, `libmatrix-pthreadhook.so`.
5. **Zendesk & Intercom:** `com.wandoujia.zendesk` (`73` classes), `com.intercom.composer` / `IntercomFcmMessengerService`.
6. **Device Fingerprinting:** `com.dywx.premium.core.udid.impl.UDIDProvider`.

### Confirmed Absent in DEX (EV-06)
Unity Ads (`unity3d`), Meta Audience Network (`facebook.ads`), Start.io (`startapp`/`start.io`), Chartboost, Tapjoy, Fyber, Bigo, Smaato, Criteo, Amazon Ads, Yandex Ads, AppsFlyer, Flurry, Umeng, Bugly, Sentry, Mixpanel, Amplitude, OneSignal, Braze, CleverTap.

---

## 6. Visual / UI Resources & Assets Inventory (EV-04, EV-06)

### Resource Table Summary (`resources.arsc`)
| Resource Type | Count | Notes |
|---|---:|---|
| `id` | 2,967 | View IDs across 965 layouts |
| `string` | 2,005 | Localized across ~80+ languages |
| `attr` | 1,641 | Custom & Material/AndroidX attributes |
| `drawable` | 1,537 | Vector/PNG/WebP icons, shapes, selectors |
| `layout` | 965 | XML layouts (includes ad/cleaner/vault/browser/player screens) |
| `style` | 791 | Themes & widget styles |
| `color` | 737 | 481 hex color tokens + state lists |
| `dimen` | 501 | Spacing & typography sizes |
| `anim` / `animator` | 74 / 29 | Activity transitions & view animations |
| `mipmap` | 5 | `ic_launcher`, `ic_launcher_alias`, `ic_launcher_round` |
| `raw` / `xml` / `menu` / `navigation` | 5 / 11 / 22 / 4 | Network security config (`@0x7f150006`), menus, nav graphs |
| `font` | **0** | No bundled `.ttf`/`.otf` fonts; uses system Roboto / platform typography |

### Brand Color Palette (Observed from `resources_dump.txt`)
- **Primary Brand Yellow:** `snaptube_brand_main` = `#FFCD22` (`v5_accent_1_color` = `#FFCD22`, pressed `#F5C009`)
- **Secondary Accent Orange:** `v5_accent_2_color` = `#FFA100` (pressed `#EF8900`)
- **Accent Red / Error:** `v5_accent_3_color` = `#FF4949`, `notification_download_fail` = `#D83025`
- **Accent Blue:** `v5_accent_5_color` = `#3E8BFF`, `button_accent_medium_color` = `#13B3FF`
- **Success Green:** `notification_download_success` = `#33C585`
- **Light Surface & Text:** `snaptube_bg` = `#FFFFFF`, `snaptube_gray_weak` = `#F5F5F5`, `snaptube_content_main` = `#2F2F2F`, `snaptube_content_soft` = `#929292`, `snaptube_content_weak` = `#ADADAD`
- **Dark Surface & Text:** `snaptube_lib_gray00_opacity100` = `#171717`, `design_dark_default_color_surface` = `#121212`, `night_foreground_primary` = `#F2F5F7`

### Key UI Strings & Navigation Labels (Observed)
- `app_name`: `"Snaptube"`
- Main tabs / sections: `tab_sites` (`"Video sites"`), `tab_title_download` (`"Download"`), `tab_title_all_videos` (`"Video"`), `tab_title_all_musics` (`"Music"`), `tab_title_playlist` (`"Playlist"`), `me` (`"Me"`), `search` (`"Search"`), `history` (`"History"`), `share` (`"Share"`).

### App Icons & Assets (`assets/`, 34 entries)
- **Icons:** `mipmap/ic_launcher`, `mipmap/ic_launcher_round`, `mipmap/ic_launcher_alias`, `drawable/ic_launcher_foreground`, `drawable/ic_launcher_background`, `drawable/snaptube_logo`, `drawable/ic_st_logo`.
- **Site Directory & Extraction Assets:** `assets/full_sites.json` (`14,100` bytes — preconfigured sites list starting with YouTube `https://m.youtube.com`), `assets/js/loader.js`, `assets/youtube/getpo_precoded`, `assets/ad_block_host`, `assets/*_tab_response_search` (cached search/tab configs for `fbvideodown`, `sssgram`, `ssstik`, `in`, `group1`, `group2`).
- **Lottie Animations (15 `.lottie`/`.json` files):** Mostly cleaner/boost/vault/onboarding animations (`welcome.lottie`, `outside_download_guide.lottie`, `animation_file_permission_guide.lottie`, `trash_clean.lottie`, `clean_app_junk.lottie`, `animation_boost_loading.lottie`, etc.).

---

## 7. Inferences & Remaining Unknowns

### Inferences (Clearly Distinguished from Observed Facts)
1. **Bloat & Ad Weight:** Over 11,500+ DEX classes belong to ad networks, mediation, and analytics SDKs (Pangle, Mintegral, InMobi, AdMob, Vungle, PubNative, OMID, SensorsData, Firebase, Matrix, APM Insight), alongside bundled cleaner/boost/battery/vault modules (`com.dayuwuxian.clean`, `com.dayuwuxian.safebox`, `snap.clean.boost`). A clean rebuild focused on core media browsing, URL sharing, downloading, and playback can omit all of these.
2. **JS-Assisted Extraction:** The presence of `org.mozilla.javascript` (Rhino), `assets/js/loader.js`, `assets/youtube/getpo_precoded`, and `com.snaptube.extractor` indicates client-side JS evaluation for site/YouTube extraction.

### Unknowns
1. **Runtime Ad/Feature Toggles:** Dynamic server-side flags from Firebase Remote Config and Snaptube's own backend are not observable statically.
2. **Decompiled Business Logic:** Exact extraction pipelines, download manager state machine, and player internals are out of scope for this manifest/assets pass (owned by `docs/re-features-and-logic.md`).
3. **REA Native/JADX Provider:** `rea-agents@6.10.1` could not run on Node `v24.13.0` due to `EBADENGINE` + native prebuild stall; upgrading Node to `^24.22.1` or `^22.23.4` would restore REA CLI execution if needed later.
