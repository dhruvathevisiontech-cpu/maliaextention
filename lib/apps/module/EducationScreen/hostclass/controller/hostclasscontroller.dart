
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:maliaextention/typo/apptext.dart';

class Hostclasscontroller extends GetxController {
  // WebView configuration
  static const String hostClassUrl =
      'https://maliaextensions.com/pages/host-class-app';

  late final WebViewController webViewController;

  final RxBool isLoading = true.obs;
  final RxBool hasError = false.obs;
  final RxInt loadingProgress = 0.obs;
  @override
  void onInit() {
    super.onInit();

    debugPrint('[HOST CLASS] Controller initialized.');
    initializeWebView();
  }

  void initializeWebView() {
    debugPrint('[HOST CLASS WEBVIEW] Initializing WebView.');
    debugPrint('[HOST CLASS WEBVIEW] URL: $hostClassUrl');

    webViewController = WebViewController()
      ..setBackgroundColor(Colors.white)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            debugPrint('[HOST CLASS WEBVIEW] Page started: $url');

            isLoading.value = true;
            hasError.value = false;
          },

          onProgress: (int progress) {
            loadingProgress.value = progress;
            debugPrint('[HOST CLASS WEBVIEW] Progress: $progress%');
          },

          onPageFinished: (String url) async {
            debugPrint('[HOST CLASS WEBVIEW] Page finished: $url');

            isLoading.value = false;
            hasError.value = false;
            loadingProgress.value = 100;

            await inspectLoadedPage();
          },

          onHttpError: (HttpResponseError error) {
            debugPrint(
              '[HOST CLASS WEBVIEW] HTTP ERROR: '
                  '${error.response?.statusCode} | '
                  '${error.request?.uri}',
            );
          },

          onWebResourceError: (WebResourceError error) {
            debugPrint(
              '[HOST CLASS WEBVIEW] RESOURCE ERROR: '
                  'code=${error.errorCode} | '
                  'description=${error.description} | '
                  'mainFrame=${error.isForMainFrame}',
            );

            if (error.isForMainFrame == true) {
              isLoading.value = false;
              hasError.value = true;
            }
          },
        ),
      );

    loadHostClassPage();
  }

  Future<void> loadHostClassPage() async {
    try {
      debugPrint('[HOST CLASS WEBVIEW] Starting page load.');

      isLoading.value = true;
      hasError.value = false;
      loadingProgress.value = 0;

      await webViewController.loadRequest(
        Uri.parse(hostClassUrl),
      );
    } catch (e, stackTrace) {
      debugPrint('[HOST CLASS WEBVIEW] Loading failed: $e');
      debugPrint('[HOST CLASS WEBVIEW] StackTrace: $stackTrace');

      isLoading.value = false;
      hasError.value = true;
    }
  }

  Future<void> reloadPage() async {
    try {
      debugPrint('[HOST CLASS WEBVIEW] Reload requested.');

      isLoading.value = true;
      hasError.value = false;
      loadingProgress.value = 0;

      await webViewController.reload();
    } catch (e, stackTrace) {
      debugPrint('[HOST CLASS WEBVIEW] Reload failed: $e');
      debugPrint('[HOST CLASS WEBVIEW] StackTrace: $stackTrace');

      isLoading.value = false;
      hasError.value = true;
    }
  }

  Future<void> inspectLoadedPage() async {
    try {
      final result = await webViewController.runJavaScriptReturningResult('''
      JSON.stringify({
        title: document.title,
        bodyHeight: document.body.scrollHeight,
        documentHeight: document.documentElement.scrollHeight,
        bodyWidth: document.body.scrollWidth,
        bodyBackground: getComputedStyle(document.body).backgroundColor,
        bodyVisibility: getComputedStyle(document.body).visibility,
        bodyDisplay: getComputedStyle(document.body).display,
        bodyOpacity: getComputedStyle(document.body).opacity,
        formCount: document.querySelectorAll('form').length,
        iframeCount: document.querySelectorAll('iframe').length,
        visibleInputs: [...document.querySelectorAll('input, select, textarea')]
          .filter(el => el.getBoundingClientRect().width > 0)
          .length
      });
    ''');

      debugPrint('[HOST CLASS RENDER DIAGNOSTIC] $result');
    } catch (e) {
      debugPrint('[HOST CLASS RENDER DIAGNOSTIC] Failed: $e');
    }
  }

}
