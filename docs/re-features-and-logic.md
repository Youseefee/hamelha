# Reverse Engineering Report: Core Logic, Features & Architecture (`7mlne.apk`)

> **Target Artifact:** `c:\Users\Youseef\Desktop\snap\7mlne.apk`  
> **Analysis Method:** Static DEX class/string inspection across `classes.dex`–`classes6.dex` (50,965 total classes; 6,560 first-party classes), packaged asset inspection (`assets/*`), and native library inventory (`lib/arm64-v8a/*`, `lib/armeabi-v7a/*`).  
> **Scope Note:** All findings below are **static observations** unless explicitly marked as *Inference* or *Unknown*. The APK was not executed and no live network requests were issued.

---

## 1. Executive Summary & Identity

- **Observed Identity:** `7mlne.apk` ("حملني") is a **SnapTube** Android application build (first-party packages `com.snaptube.premium.*`, `com.snaptube.extractor.*`, `com.snaptube.taskManager.*`, `com.dayuwuxian.clean.*`, `com.dayuwuxian.safebox.*`, `com.wandoujia.download.*`).
  - Evidence: DEX string `https://dl-st.mb-cdn.com/release2/snaptube/gitlab/apk/com.snaptube.pro/7.58.1.75876301/Click_me_to_install_SnapTube_tube_snappro_dl.apk`, `assets/fbvideodown_tab_response_search` (`intent://snaptubeapp.com/search/...`), and 6,560 first-party classes.
- **Core Architecture:** Native Android (Java/Kotlin + AndroidX + Media3/ExoPlayer + Kotlin Coroutines + RxJava + OkHttp/Cronet + MMKV + native `.so` libraries + embedded Mozilla Rhino JS engine `org.mozilla.javascript.*`).
- **Primary Value Proposition:** All-in-one social media & video/audio downloader with an integrated browser/search hub, local media player, WhatsApp Status saver, private file vault, and phone cleaner/booster—heavily monetized via 7+ ad networks and 26+ ad placements.

---

## 2. Screens, Tabs & Navigation Flows

### 2.1 Main Shell & Bottom Navigation
- **Host Container:** `com.snaptube.premium.activity.ExploreActivity` (with `TabHostFragment`, `HomePageFragment`, `BaseTabNavigationFragment`).
- **Primary Tabs (Observed Fragments):**
  1. **Home / Search & Discovery:**
     - `SearchHomeFragment` / `SearchTabHomeFragment` / `SearchTabNavigationFragment`
     - `YouTubeHomeFragment` / `YouTubeHomeWebFragment` / `StaggeredDiscoveryFragment`
     - `SpeedDialFragment` (quick-access site shortcuts from `assets/full_sites.json`)
     - `SocialPasteDownloadFragment` / `SocialGuideFragment` (paste-link download flow)
  2. **My Files (Downloads & Local Media):**
     - `FilesTabNavigationFragment` → `FilesFragment`
     - `DownloadingTaskFragment` (active download queue, progress, pause/resume/cancel)
     - `DownloadedTaskFragment` & `DownloadedSelectFragment` (completed downloads, multi-select, batch actions)
     - `LocalSearchActivity` / `LocalSearchFragment` (search downloaded files)
  3. **Me / Library & Settings:**
     - `SettingTabNavigationFragment` → `SettingsHomeFragment` / `SettingsPreferenceFragment`
     - `MeYouTubeLibraryFragment` & `MeHistoryFragment`
     - `MeAboutActivity`, `MePoliciesActivity`, `CreditsActivity`

### 2.2 Search & Built-in Browser
- **Unified Multi-Platform Search:** `MixedSearchActivity` / `MixedSearchFragment` / `MixedSearchResultFragment` with tabs defined in `assets/*_tab_response_search` (`All`, `Playlist`, `Google`, `Facebook`, `Instagram`, `TikTok`):
  - `SearchYoutubeAllFragment`, `SearchVideoFragment`, `SearchChannelFragment`, `SearchPlaylistFragment`
  - `SearchFacebookFragment`, `InsSearchFragment`, `SearchTikTokFragment`, `SearchSiteFragment`
  - `HotQueryFragment` & `SearchHistoryFragment`
  - Autocomplete via `http://clients1.google.com/complete/search?nolabels=t&client=youtube&ds=yt`.
- **In-App Video Browser:**
  - `VideoWebViewActivity` / `YoutubeVideoWebViewActivity` / `CommonWebActivity` / `HybridWebViewActivity`
  - Multi-tab browsing (`WebTabsActivity`), Bookmarks (`BookmarkActivity`), Speed Dial (`SpeedDialActivity`), Web History (`WebHistoryFragment`, `WebHistorySelectFragment`), and built-in ad-block host list (`assets/ad_block_host`).
  - Floating download button / sniffed media sheet (`WebVideoListBottomFragment`).

### 2.3 Media Playback (Online & Offline)
- **Online Video & Shorts Player:**
  - `VideoPlaybackActivity` / `BaseVideoPlaybackActivity` / `VideoPlaybackFragment` / `YtbVideoDetailsFragment` / `YtbVideoDetailsMixFragment`
  - `ShortsPlayFragment` (vertical short-form feed)
  - `YtbCommentsFragment` / `RepliesBottomFragment` / `InputReplyBottomFragment`
  - `MinibarFloatDialogFragment` & `OnlinePlaylistFragment` (floating mini-player & queue)
- **Local Media Player (ExoPlayer / AndroidX Media3):**
  - `LocalMediaPreviewActivity`, `LocalVideoPlayFragment`, `AudioPreviewFragment`, `AudioPlayListFragment`, `VideoPlayListFragment`, `MusicBarFragment`
  - `DynamicLyricFragment` (synced lyrics), background audio ("video as audio"), playback speed control (`VideoSpeedGuideFragment`, `VideoAsAudioGuideFragment`, `VideoPlayFullScreenGuideFragment`).

### 2.4 Download Entry Points & Format Selection
- **Format Picker Sheet/Activity:**
  - `ChooseFormatActivity`, `ChoiceContainerActivity`, `SingleAllFormatActivity`, `ExternalYoutubeAllFormatActivity`, `ChooseFormatFragment`, `MediaTypeFormatFragment`
  - Platform-specific content pickers: `YoutubeContentFragment`, `YoutubeAllFormatFragment`, `SocialContentFragment`, `MultiContentUIFragment` (Instagram carousels), `MovieTvContentFragment`, `MetaSearchContentFragment`
  - Advanced selectors: `AudioTrackChoiceActivity` (multi-language audio tracks), `SubtitleChoiceActivity` (subtitles/captions), `LanguageChoiceActivity`
  - Batch / Playlist download: `BatchDownloadFormatFragment`, `MultiSelectActivity`, `MultiSelectDownloadFragment`, `YouTubeMultiSelectFragment`
- **External Entry Points:**
  - **Share Intent (`ACTION_SEND`):** `ActionSendDispatchActivity` → `ExternalDownloadDialogWrapperActivity` / `DownloadDialogWrapperActivity`
  - **Clipboard Auto-Detect:** `ClipMonitorService` + `ClipMonitorDownloadActivity` (monitors clipboard for supported URLs and pops up a quick-download dialog)
  - **Deep Links:** `DeepLinkActivity`, `LandingActivity`, `snaptubeapp.com` intent URIs.

### 2.5 Secondary Utility Modules (Bundled in Original APK)
- **WhatsApp Status Saver:** `WhatsAppStatusActivity`, `WhatsAppStatusFragment`, `WhatsAppDownloadFragment`, `WhatsAppStatusHelper`, `fileobserver/*`, `GalleryActivity` (reads WhatsApp `.Statuses` directory via storage permissions/FileObserver, previews images/videos, and saves copies).
- **Private Vault / SafeBox:** `VaultActivity`, `SingleVaultActivity`, `SafeBoxHomeFragment`, `PasswordFragment` (PIN/lock), `SecurityEmailFragment`, `VaultSelectFragment`, `VaultLocalSearchActivity`, `LockFromInsideActivity`, `LockFromSendActivity`.
- **Phone Cleaner / Booster / Battery Saver / Trash:** `CleanActivity`, `CleanHomeFragment`, `PhoneBoostActivity`, `BatteryCleanActivity`, `ScanAppJunkFragment`, `LargeFilesCleanFragment`, `DuplicatePhotoFragment`, `SimilarPhotoFragment`, `ScreenShotFragment`, `WhatsAppListFragment`, `RecycleBinFragment`, `NewTrashFragment`, `RestoreSuccessFragment` (uses `libimagehash.so` for duplicate/similar photo hashing).

---

## 3. Supported Platforms & Media Types

| Platform | Observed Support & Code Evidence | Media Types |
|---|---|---|
| **YouTube & YT Music** | `com.snaptube.extractor.pluginlib.sites.Youtube`, `com.snaptube.extractor.pluginlib.youtube.*`, `com.snaptube.dataadapter.youtube.*`, `com.mobiuspace.youtube.ump.*` | Videos (144p–4K), Shorts, Audio (MP3/M4A), Playlists, Channels, Multi-audio tracks, Subtitles |
| **TikTok** | `com.snaptube.video.videoextractor.impl.tiktok.TikTokCodec`, `TikTokExtractorType`, `SearchTikTokFragment` | Short videos (including watermark-free), Audio |
| **Instagram** | `InstagramVideoExtractor`, `InstagramCodec`, `MultiContentUIFragment`, `InsSearchFragment` | Reels, Posts, Carousels (multi-photo/video), Stories, Clips/Music |
| **Facebook** | `com.snaptube.extractor.pluginlib.sites.Facebook`, `FacebookCodec`, `VideoDataKeys`, `SearchFacebookFragment` | Videos, Reels, Watch, Embedded videos, DASH streams |
| **X / Twitter** | `api.twitter.com`, `api.x.com`, `x.com/i/api/graphql/.../TweetResultByRestId` | Tweet videos, GIFs, Images |
| **WhatsApp Status** | `com.snaptube.premium.whatsapp.*` | Status images & videos (local filesystem) |
| **Pinterest** | `www.pinterest.com/resource/PinResource/get/` | Pin videos & images |
| **Reddit** | `www.reddit.com/%s/.json`, `embed.reddit.com/%s/` | Reddit videos & media |
| **SoundCloud** | `api-v2.soundcloud.com/resolve`, `api-v2.soundcloud.com/tracks/` | Audio tracks |
| **Vimeo** | `player.vimeo.com/video/` | Videos |
| **Dailymotion** | `www.dailymotion.com/player/metadata/video/` | Videos |
| **Kwai** | `com.snaptube.video.videoextractor.impl.KwaiCodec` | Short videos |
| **Google Drive** | `com.snaptube.video.videoextractor.impl.google.GoogleDriveCodec` | Shared video/audio files |
| **Generic Web / 48+ Sites** | `assets/full_sites.json` (48 bookmarked sites incl. OK.ru, VK, AnimeFLV, etc.) + `BackgroundWebExtractProvider` + `MovieTvParseHelper` | Sniffed HTML5/HLS/MP4 streams via WebView |

---

## 4. Exact Download & Extraction Mechanism

### 4.1 Extraction Architecture (No Cobalt / No yt-dlp)
`7mlne.apk` does **not** use `yt-dlp` or `cobalt`. It uses a **hybrid on-device extraction engine** (`com.snaptube.extractor.pluginlib` + `com.snaptube.video.videoextractor.impl`) with optional WebView JS fallback and a proprietary SnapTube/Mobiuspace backend:

1. **YouTube Extraction Pipeline:**
   - **InnerTube API:** Calls `https://youtubei.googleapis.com/youtubei/v1/player?key=...`, `https://www.youtube.com/youtubei/v1/player|browse|next|search`, `https://music.youtube.com/youtubei/v1/browse`, and `https://charts.youtube.com/youtubei/v1/browse?alt=json`.
   - **Signature & `n`-parameter Deobfuscation:** Downloads `https://www.youtube.com/s/player/%s/player_ias.vflset/en_US/base.js` and executes extracted JS decipher functions on-device using embedded **Mozilla Rhino** (`org.mozilla.javascript.*`, `FunctionExtractor`, `VideoDecipherInfo`).
   - **PoToken / BotGuard Bypass:** `BotGuardPoTokenProvider`, `BaseJsPatchPoTokenProvider`, `PoTokenWebView`, `BaseJsPatchPoTokenWebView`, `PoTokenFailureBreaker`, calling `https://www.youtube.com/api/jnn/v1/Create` and `https://www.youtube.com/api/jnn/v1/GenerateIT`, backed by `assets/youtube/getpo_precoded`.
   - **SABR / UMP Streaming:** `SabrFormatStrategy`, `UmpRequestHelper`, and `com.mobiuspace.youtube.ump.*` (208 classes) for YouTube's protobuf-based UMP/SABR media delivery.
   - **Subtitles:** `Subtitle`, `AutoTranslateSourceSelector`, `SubtitleSource`, `SubtitleType`.

2. **Social Platform Direct Extractors (HTTP + JSON/GraphQL/HTML):**
   - **TikTok:** `https://www.tiktok.com/api/item/detail/?`, `https://www.tiktok.com/api/reflow/item/detail/?item_id=`, `https://www.tiktok.com/player/api/v1/items?item_ids=`, `https://t.tiktok.com/api/item/detail?itemId`, `https://www.tiktok.com/oembed?url=%s`, `api22-normal-c-alisg.tiktokv.com`.
   - **Instagram:** `https://www.instagram.com/graphql/query` (hardcoded `doc_id`s: `17867389474812335`, `17991233890457762`, `24852649951017035`, `8845758582119845`, `9418111908221703`; `query_hash=303a4ae99711322310f25250d988f3b7`), `https://i.instagram.com/api/v1/feed/reels_media/?reel_ids=`, `users/web_profile_info/?username=`, `clips/items/`, `oembed`.
   - **Facebook:** `https://www.facebook.com/api/graphql`, `https://m.facebook.com/api/graphql`, `https://web.facebook.com/api/graphql`, `https://www.facebook.com/video/embed?video_id=%s`, `https://www.facebook.com/video/playback/dash_mpd_debug.mpd?v=%s&dummy=.mpd`, `http://www.facebook.com/externalhit_uatext.php`.
   - **X / Twitter:** `https://api.twitter.com/1.1/guest/activate.json`, `https://api.x.com/1.1/statuses/show/%s.json?cards_platform=Web-12&...&tweet_mode=extended`, `https://x.com/i/api/graphql/2ICDjqPd81tulZcYrtpTuQ/TweetResultByRestId?`.
   - **SoundCloud / Reddit / Pinterest / Vimeo / Dailymotion:** Direct public/web JSON endpoints listed in Section 3.

3. **Background WebView & Proprietary Backend Fallbacks:**
   - **Hidden WebView JS Injection:** `BackgroundWebExtractProvider`, `BackgroundWebExtraInvoke`, `SiteInjectCode`, `assets/js/loader.js` (15.3 KB webpack bundle).
   - **SnapTube / Mobiuspace Backend (`thejeu.com` / `snaptube.app`):**
     - `https://api.thejeu.com/v2/video`, `/v2/video/search`, `/v1/video/bsd2`, `/adapter/v1/`
     - `https://online-config.thejeu.com/v2/onlineConfig` (remote config & extractor rules)
     - `https://plugins.thejeu.com` (dynamic extractor plugin updates)
     - `https://upgrade.thejeu.com`, `https://push.thejeu.com`, `https://misc.api.thejeu.com/availability`
     - `http://api.snaptube.app/video/simple/list?ids`, `http://api.snaptube.app/sm-video/c/story/`
     - `MobiuspaceVideoExtractor` (cloud fallback when local extraction fails).
   - *Note on Reachability:* Endpoint liveness was **not** probed dynamically; proprietary `thejeu.com` / `snaptube.app` endpoints are private to SnapTube and should **not** be depended on in a clean-room reconstruction.

### 4.2 Download, Muxing & Conversion Engine
- **Segmented HTTP Downloader (`com.wandoujia.download.rpc.*`):**
  - `HttpStreamDownloadTask`, `SingleThreadBlockDownloadTask`, `IBlockDownloadTask`, `SegmentInfo`, `DownloadBlockInfo`, `CrcCalculator`, `StorageUtil`.
  - Supports multi-segment parallel downloads, pause/resume, network-change handling (`NetworkStatusStub`), and storage path selection (`ChooseDownloadPathActivity`, `SwitchStorageActivity`).
- **Task Queue & Persistence (`com.snaptube.taskManager.*`):**
  - `TaskInfo`, `TaskInfoDBUtils`, `SnaptubeContentProvider`, `TaskMessageCenter`, `TaskReceiver` (notification actions).
- **Post-Processing (Muxing & Audio Conversion):**
  - `CombinTask`: Muxes separate DASH video + audio streams into MP4.
  - `M4a2Mp3Task` + `M4ANativeLib` + `libmp3cvt.so` + `libvideo_v1.so`: Converts M4A/video streams to MP3 on-device.
  - `FFmpegHelper` / `FfmpegTaskScheduler`: FFmpeg-based remuxing/conversion.
  - `com.beaglebuddy.id3.*` + `VideoMetaInfoHelper`: Writes ID3 tags (title, artist, cover art) into MP3 files.

---

## 5. Settings & UX Features

- **Download Settings (`DownloadSettingFragment`):** Default download path / SD card (`SwitchStorageActivity`), Wi-Fi-only toggle, concurrent download limit, file-exists handling (`FileExistDialogFragment`).
- **Playback Settings (`PlaybackSettingFragment`):** Hardware/software decoding, background play, floating window (`WindowPermissionActivity`).
- **Appearance (`ThemeDayNightSettingFragment`, `ThemeChangeActivity`):** Light / Dark / System theme.
- **Localization (`LanguageListFragment`, `LanguageRepository`, `YouTubeLanguageSyncManager`):** Multi-language UI (including Arabic RTL) synced with YouTube feed language (`assets/languages.json`, `assets/country_languages.json`).
- **Notifications (`NotificationSettingFragment`):** Download progress & completion notifications, push toggles.

---

## 6. Ad Placements & Monetization Map (To Remove Completely)

### 6.1 Bundled Ad & Tracking SDKs (Observed in DEX & `lib/`)
- **Ad Networks:** ByteDance/Pangle (`com.bytedance.sdk`, 3,816 classes; `com.bytedance.adsdk`, 575 classes; `libpglarmor.so`), Mintegral (`com.mbridge.msdk`, 3,656 classes), InMobi (`com.inmobi.media`, 1,580 classes), Google Ads/AdMob (`com.google.ads`, 992 classes), Vungle (`com.vungle.ads`, 662 classes), PubNative Mediation (`net.pubnative.mediation`, 335 classes), IAB Open Measurement (`com.iab.omid`, 367 classes), SnapTube Mediation/MRAID (`com.snaptube.ads`, 313 classes; `com.snaptube.ad`, 134 classes; `com.snaptube.premium.ads`, 90 classes).
- **Analytics/Telemetry:** SensorsData (`com.sensorsdata.analytics`, 515 classes), APM Insight (`com.apm.insight`, 209 classes), Tencent Matrix (`com.tencent.matrix`, 110 classes), Firebase/Crashlytics, `api-event.falconnet.app`, `config.ad.falconnet.app`, `callback.ad.snaptube.app`.

### 6.2 Observed Ad Placements (from `assets/ads_guide.json` & DEX Strings)
Every one of these triggers must be **completely omitted** in our clean, ad-free reconstruction:
1. **App Launch / Splash:** `SplashAdActivity`, `CleanSplashAdActivity`, `RewardSplashAdActivity`, `interstitial_launch`, `ad_splash_ad_*`.
2. **Download Triggers:** `start_download_interstitial`, `start_download_interstitial_gp`, `batch_download_reward`, `batch_download_reward_gp`, `download_outside_reward`, `download_outside_reward_gp`, `adpos_choose_format`, `adpos_detail_download`, `adpos_feed_download`, `adpos_youtube_download_`, `adpos_download_speedup`, `adpos_silence_download`.
3. **Feed, Search & Browser Banners:** `youtube_feedstream`, `youtube_details_top_banner`, `youtube_details_banner`, `search_video_result`, `browser_banner`, `play_list`, `AdCardInjectFragment`, `adpos_hot_search`.
4. **Media Playback & Local Player:** `audio_preview`, `local_play_audio_gp`, `local_play_video_gp`, `music_bar_next`, `adpos_playend`, `adpos_detail_playback`, `adpos_feed_playback`, `adpos_video_detail_continue_play`, `adpos_video_detail_full_screen`, `adpos_video_detail_listen_play`, `adpos_video_detail_speed_play`, `adpos_music_detail_continue_play`, `adpos_music_detail_lyrics`.
5. **Tabs & Settings:** `adpos_my_files`, `adpos_setting`, `adpos_landing_page`, `SocialGuideAdActivity`.
6. **Cleaner / Booster Interstitials:** `clean_interstitial`, `phone_boost_interstitial`, `battery_saver_interstitial`, `CleanAdRedirectActivity`, `adpos_cleaner_guide_upgrade_*`.

---

## 7. Observations vs. Inferences & Unknowns

- **Directly Observed (High Confidence):** All package/class names, Activities/Fragments, `assets/full_sites.json` (48 sites), `assets/ads_guide.json` (26 ad placements), native `.so` libraries (`libmp3cvt.so`, `libvideo_v1.so`, `libimagehash.so`, `libmmkv.so`, `libpglarmor.so`), and hardcoded API URLs in DEX string pools.
- **Inferences:**
  - The app's Arabic branding ("حملني" / `7mlne.apk`) is a localized/rebranded SnapTube distribution (v7.58.x era based on the `7.58.1.75876301` string).
  - For our clean ad-free reconstruction, we should focus on the core downloader, multi-platform URL extraction, format/quality selection, download manager, local media player, share/clipboard integration, WhatsApp Status saver (optional/clean), and dark/light Arabic+English UI—while dropping all 7+ ad SDKs, telemetry, and bloatware cleaner/booster interstitials.
- **Unknowns (Not Verified Statically):**
  - Exact runtime request headers/signatures dynamically computed in obfuscated `com.snaptube.video.videoextractor.impl.a..z` classes.
  - Current live HTTP status of third-party GraphQL `doc_id`s and `thejeu.com` endpoints (not probed).
