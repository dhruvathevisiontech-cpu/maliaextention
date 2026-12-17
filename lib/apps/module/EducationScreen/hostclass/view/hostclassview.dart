
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/hostclass/controller/hostclasscontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Hostclassview extends GetView<Hostclasscontroller> {
  const Hostclassview({super.key});


  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();

        final bottomNav = Get.find<Bottomnavigationcontroller>();

        // First switch away from the WebView.
        bottomNav.changeIndex(4);
        bottomNav.currentPage.value = PageType.profile;

        // Delete the old controller after Flutter has removed
        // the WebViewWidget from the widget tree.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (Get.isRegistered<Hostclasscontroller>()) {
            debugPrint('[HOST CLASS] Deleting old WebView controller.');

            Get.delete<Hostclasscontroller>(force: true);
          }
        });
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
    return Center(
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
              onPressed: controller.reloadPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          child: Container(
            height: 1.h,
            color: Colorstheam.clusterwhite,
          ),
        ),
        title: Padding(
          padding: EdgeInsets.only(
            left: MediaQuery.of(context).size.width * 0.04,
          ),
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

      body: Column(
        children: [
          Expanded(
            child: Obx(() {
              if (controller.hasError.value) {
                return _errorView();
              }

              return Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      color: Colors.white,
                      child: WebViewWidget(
                        key: const ValueKey('host-class-webview'),
                        controller: controller.webViewController,
                      ),
                    ),
                  ),

                  if (controller.isLoading.value)
                    Positioned.fill(
                      child: Container(
                        color: Colors.white,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(
                                color: Colors.black,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Loading... ${controller.loadingProgress.value}%',
                                style: const TextStyle(
                                  fontFamily: 'DMSans',
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ],
      ),

    );
  }
}
