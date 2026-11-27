import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hammelni/main.dart';
import 'package:hammelni/services/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _FakeWebViewPlatform extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    return _FakePlatformWebViewController(params);
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) {
    return _FakePlatformNavigationDelegate(params);
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    return _FakePlatformWebViewWidget(params);
  }
}

class _FakePlatformWebViewController extends PlatformWebViewController {
  _FakePlatformWebViewController(super.params) : super.implementation();

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setUserAgent(String? userAgent) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async {}

  @override
  Future<bool> canGoBack() async => false;

  @override
  Future<bool> canGoForward() async => false;

  @override
  Future<void> goBack() async {}

  @override
  Future<void> goForward() async {}

  @override
  Future<void> reload() async {}

  @override
  Future<String?> currentUrl() async => null;

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async => '[]';
}

class _FakePlatformNavigationDelegate extends PlatformNavigationDelegate {
  _FakePlatformNavigationDelegate(super.params) : super.implementation();

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async {}

  @override
  Future<void> setOnWebResourceError(
    WebResourceErrorCallback onWebResourceError,
  ) async {}

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async {}
}

class _FakePlatformWebViewWidget extends PlatformWebViewWidget {
  _FakePlatformWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  testWidgets('HammelniApp renders Arabic RTL shell and 4 navigation tabs',
      (WidgetTester tester) async {
    WebViewPlatform.instance = _FakeWebViewPlatform();
    SharedPreferences.setMockInitialValues(<String, Object>{});

    final settings = SettingsService();
    await settings.init();
    final extractor = MediaExtractorService();
    final downloads = DownloadManagerService(extractor: extractor);
    await downloads.init();
    final clipboardWatcher = ClipboardWatcher();

    await tester.pumpWidget(
      HammelniApp(
        settings: settings,
        extractor: extractor,
        downloads: downloads,
        clipboardWatcher: clipboardWatcher,
      ),
    );
    await tester.pumpAndSettle();

    // Verify RTL directionality
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);

    // Verify branding and ad-free badge
    expect(find.text('حملها'), findsWidgets);
    expect(find.text('بدون إعلانات'), findsOneWidget);

    // Verify 4 Arabic bottom navigation tabs
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المتصفح'), findsOneWidget);
    expect(find.text('التحميلات'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);

    extractor.dispose();
  });
}
