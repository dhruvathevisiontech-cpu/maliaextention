import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Hostclassview extends StatefulWidget {
  const Hostclassview({super.key});

  @override
  State<Hostclassview> createState() => _HostclassviewState();
}

class _HostclassviewState extends State<Hostclassview>
    with AutomaticKeepAliveClientMixin {
  late final WebViewController _webViewController;

  bool isLoading = true;
  bool hasError = false;

  static const String hostClassUrl =
      'https://maliaextensions.com/pages/host-class-app';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();

    _webViewController = WebViewController()
      ..setBackgroundColor(Colors.white)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (!mounted) return;

            setState(() {
              isLoading = true;
              hasError = false;
            });
          },

          onPageFinished: (String url) {
            if (!mounted) return;

            setState(() {
              isLoading = false;
            });
          },

          onWebResourceError: (WebResourceError error) {
            debugPrint('[HOST CLASS WEBVIEW] Error: ${error.description}');

            // Only show the error screen for main-frame failures.
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                isLoading = false;
                hasError = true;
              });
            }
          },
        ),
      );

    _loadHostClassPage();
  }

  Future<void> _loadHostClassPage() async {
    try {
      await _webViewController.loadRequest(Uri.parse(hostClassUrl));
    } catch (e) {
      debugPrint('[HOST CLASS WEBVIEW] Loading failed: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Future<void> _loadInitialPage() async {
    try {
      await _webViewController.loadRequest(Uri.parse(hostClassUrl));
    } catch (e) {
      debugPrint('[HOST CLASS] Initial loading failed: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Future<void> _reloadPage() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      await _webViewController.reload();
    } catch (e) {
      debugPrint('[HOST CLASS WEBVIEW] Reload failed: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        final bottomNav = Get.find<Bottomnavigationcontroller>();
        bottomNav.selectedIndex.value = 4;
        bottomNav.currentPage.value = PageType.profile;
      },
      child: Container(
        width: 32.w,
        height: 32.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colorstheam.nobelblack,
        ),
        child: Center(
          child: SvgPicture.asset(
            'asset/svg/arrowleft.svg',
            width: 10.w,
            height: 10.h,
          ),
        ),
      ),
    );
  }

  Widget _errorView() {
    return Positioned.fill(
      child: Container(
        color: Colorstheam.white,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off, size: 42, color: Colors.black),
                const SizedBox(height: 16),
                const Text(
                  'Unable to load the form.',
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please check your internet connection and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 14,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _reloadPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final screensize = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colorstheam.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        scrolledUnderElevation: 0,
        backgroundColor: Colorstheam.white,
        elevation: 0,
        titleSpacing: 0,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1.h),
          child: Container(height: 1.h, color: Colorstheam.clusterwhite),
        ),
        title: Padding(
          padding: EdgeInsets.only(left: screensize.width * 0.04),
          child: Row(
            children: [
              _backButton(),
              SizedBox(width: 12.w),
              Text(
                'Host A Class',
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: Colorstheam.nobelblack,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: WebViewWidget(controller: _webViewController)),
          if (isLoading && !hasError)
            Positioned.fill(
              child: Container(
                color: Colors.white,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.black),
                ),
              ),
            ),

          // Error screen.
          if (hasError) Positioned.fill(child: _errorView()),
        ],
      ),
    );
  }

  @override
  void dispose() {
    debugPrint('[HOST CLASS] Hostclassview disposed.');
    super.dispose();
  }
}
