import 'package:flutter_test/flutter_test.dart';
import 'package:hammelni/models/models.dart';
import 'package:hammelni/services/services.dart';

void main() {
  group('MediaExtractorService', () {
    late MediaExtractorService extractor;

    setUp(() {
      extractor = MediaExtractorService();
    });

    tearDown(() {
      extractor.dispose();
    });

    test('detectPlatform identifies major platforms and direct URLs', () {
      expect(
        extractor.detectPlatform('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        MediaPlatform.youtube,
      );
      expect(
        extractor.detectPlatform('https://youtu.be/dQw4w9WgXcQ'),
        MediaPlatform.youtube,
      );
      expect(
        extractor.detectPlatform('https://vm.tiktok.com/ZM8xxxxxx/'),
        MediaPlatform.tiktok,
      );
      expect(
        extractor.detectPlatform('https://www.instagram.com/reel/abc123/'),
        MediaPlatform.instagram,
      );
      expect(
        extractor.detectPlatform('https://fb.watch/xyz123/'),
        MediaPlatform.facebook,
      );
      expect(
        extractor.detectPlatform('https://x.com/user/status/1234567890'),
        MediaPlatform.twitter,
      );
      expect(
        extractor.detectPlatform('https://www.reddit.com/r/flutter/comments/1/'),
        MediaPlatform.reddit,
      );
      expect(
        extractor.detectPlatform('https://vimeo.com/123456789'),
        MediaPlatform.vimeo,
      );
      expect(
        extractor.detectPlatform('https://www.dailymotion.com/video/x8abcde'),
        MediaPlatform.dailymotion,
      );
      expect(
        extractor.detectPlatform('https://pin.it/abc123'),
        MediaPlatform.pinterest,
      );
      expect(
        extractor.detectPlatform('https://soundcloud.com/artist/track'),
        MediaPlatform.soundcloud,
      );
      expect(
        extractor.detectPlatform('https://example.com/media/clip.mp4?token=1'),
        MediaPlatform.direct,
      );
      expect(
        extractor.detectPlatform('https://example.com/article/hello'),
        MediaPlatform.web,
      );
    });

    test('extractUrlFromText extracts first URL and trims trailing punctuation', () {
      expect(
        extractor.extractUrlFromText(
          'شاهد هذا الفيديو الرائع: https://youtu.be/dQw4w9WgXcQ! رائع جدا',
        ),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      expect(
        extractor.extractUrlFromText('بدون روابط هنا'),
        isNull,
      );
    });

    test('looksLikeUrl distinguishes URLs from search queries', () {
      expect(extractor.looksLikeUrl('https://youtube.com/watch?v=1'), isTrue);
      expect(extractor.looksLikeUrl('tiktok.com/@user/video/123'), isTrue);
      expect(extractor.looksLikeUrl('قرآن كريم بصوت جميل'), isFalse);
      expect(extractor.looksLikeUrl('flutter tutorial'), isFalse);
      expect(extractor.looksLikeUrl(''), isFalse);
    });
  });

  group('DownloadManagerService.sanitizeFileName', () {
    test('strips illegal filesystem characters and trims length', () {
      expect(
        DownloadManagerService.sanitizeFileName('فيديو: اختبار / 1*2?3"4<5>6|7'),
        'فيديو اختبار 1 2 3 4 5 6 7',
      );
      final longTitle = 'أ' * 120;
      expect(
        DownloadManagerService.sanitizeFileName(longTitle).length,
        lessThanOrEqualTo(80),
      );
      expect(
        DownloadManagerService.sanitizeFileName('   ...   '),
        startsWith('hammelni_'),
      );
    });
  });

  group('Model JSON serialization', () {
    test('DownloadTask round-trips through JSON', () {
      final created = DateTime.utc(2026, 1, 15, 10, 30);
      final completed = DateTime.utc(2026, 1, 15, 10, 32);
      final task = DownloadTask(
        id: 'dl_1',
        title: 'مقطع تجريبي',
        author: 'قناة حملني',
        platform: MediaPlatform.youtube,
        thumbnailUrl: 'https://img.youtube.com/vi/abc/hqdefault.jpg',
        sourceUrl: 'https://youtu.be/abc',
        downloadUrl: 'https://cdn.example.com/abc.mp4',
        qualityLabel: '720p',
        extension: 'mp4',
        isAudioOnly: false,
        filePath: '/data/downloads/test.mp4',
        publicDisplayPath: 'Download/7mlne/test.mp4',
        totalBytes: 102400,
        receivedBytes: 102400,
        speedBytesPerSec: 51200,
        status: DownloadStatus.completed,
        createdAt: created,
        completedAt: completed,
      );

      final restored = DownloadTask.fromJson(task.toJson());
      expect(restored.id, task.id);
      expect(restored.title, task.title);
      expect(restored.platform, MediaPlatform.youtube);
      expect(restored.status, DownloadStatus.completed);
      expect(restored.totalBytes, 102400);
      expect(restored.progress, 1.0);
      expect(restored.createdAt.toUtc(), created);
      expect(restored.completedAt?.toUtc(), completed);
    });

    test('AppSettings defaults to light mode and round-trips through JSON', () {
      const defaults = AppSettings();
      expect(defaults.themePreference, AppThemePreference.light);

      const settings = AppSettings(
        themePreference: AppThemePreference.dark,
        defaultQuality: '1080p',
        wifiOnly: true,
        autoDetectClipboard: false,
        saveToPublicDownloads: true,
      );

      final restored = AppSettings.fromJson(settings.toJson());
      expect(restored.themePreference, AppThemePreference.dark);
      expect(restored.defaultQuality, '1080p');
      expect(restored.wifiOnly, isTrue);
      expect(restored.autoDetectClipboard, isFalse);
      expect(restored.saveToPublicDownloads, isTrue);
    });
  });

  group('ClipboardWatcher', () {
    test('detects new URL once and deduplicates after markHandled', () async {
      final extractor = MediaExtractorService();
      addTearDown(extractor.dispose);

      var clipboardText = 'Check this out: https://youtu.be/dQw4w9WgXcQ';
      final watcher = ClipboardWatcher(
        readClipboard: () async => clipboardText,
      );

      final first = await watcher.checkNewSupportedUrl(extractor);
      expect(first, 'https://youtu.be/dQw4w9WgXcQ');

      watcher.markHandled(first!);
      final second = await watcher.checkNewSupportedUrl(extractor);
      expect(second, isNull);

      clipboardText = 'https://www.tiktok.com/@creator/video/987654321';
      final third = await watcher.checkNewSupportedUrl(extractor);
      expect(third, 'https://www.tiktok.com/@creator/video/987654321');
    });
  });
}
