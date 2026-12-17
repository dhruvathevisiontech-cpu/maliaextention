import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/apps/module/ProfileScreen/livewebinar/controller/livewebinarcontroller.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:maliaextention/apps/model/webinarmodel.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';

class Livewebinarview extends GetView<Livewebinarcontroller> {
  const Livewebinarview({super.key});

  @override
  Widget build(BuildContext context) {
    Size screensize = MediaQuery.of(context).size;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colorstheam.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colorstheam.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 64.h,
          titleSpacing: 0,
          title: Padding(
            padding: EdgeInsets.symmetric(horizontal: 22.w),
            child: Row(
              children: [
                _backButton(),
                SizedBox(width: 15.w),
                Text(
                  "Live Webinars",
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 21.sp,
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.nobelblack,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1.h),
            child: Container(height: 1.h, color: Colorstheam.clusterwhite),
          ),
        ),

        body: Obx(() {
          if (controller.isLoading.value) {
            return Center(
              child: SizedBox(
                width: 24.w,
                height: 24.w,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: Colorstheam.nobelblack,
                ),
              ),
            );
          }

          if (controller.errorMessage.value.isNotEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.errorMessage.value,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 13.sp,
                      color: Colorstheam.dimgrey,
                    ),
                  ),
                  SizedBox(height: 15.h),
                  ElevatedButton(
                    onPressed: controller.fetchWebinars,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colorstheam.nobelblack,
                      foregroundColor: Colorstheam.white,
                    ),
                    child: const Text('TRY AGAIN'),
                  ),
                ],
              ),
            );
          }

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: 19.w,
              vertical: 18.h,
            ),
            children: [
              Text(
                'Free live education for stylists',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20.sp,
                  fontFamily: 'Urbanist',
                  fontWeight: FontWeight.w600,
                  color: Colorstheam.burntearth,
                ),
              ),

              SizedBox(height: 10.h),

              Text(
                'Join Maliá educators live online, learn new techniques you can bring straight to your chair, and get your questions answered in real time.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  height: 1.5,
                  fontFamily: 'Urbanist',
                  fontWeight: FontWeight.w500,
                  color: Colorstheam.nobelblack,
                ),
              ),

              SizedBox(height: 25.h),

              if (controller.webinars.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 30.h),
                  child: Center(
                    child: Text(
                      'No upcoming webinars at the moment.',
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 13.sp,
                        color: Colorstheam.dimgrey,
                      ),
                    ),
                  ),
                ),

              ...controller.webinars.map(
                    (webinar) => _webinarCard(webinar),
              ),
            ],
          );
        }),

      ),
    );
  }

  Widget  _webinarCard(Webinar webinar) {
    return Container(
      margin: EdgeInsets.only(bottom: 25.h),
      decoration: BoxDecoration(
        color: Colorstheam.white,
        border: Border.all(
          color: Colorstheam.clusterwhite,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (webinar.imageUrl.isNotEmpty)
            CachedNetworkImage(
              imageUrl: webinar.imageUrl,
              width: double.infinity,
              height: 205.h,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: 205.h,
                color: Colorstheam.clusterwhite,
              ),
              errorWidget: (context, url, error) => Container(
                height: 205.h,
                color: Colorstheam.clusterwhite,
                alignment: Alignment.center,
                child: Icon(
                  Icons.image_not_supported_outlined,
                  color: Colorstheam.grey,
                ),
              ),
            ),

          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  webinar.date,
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.burntearth,
                  ),
                ),
                SizedBox(height: 8.h),

                Text(
                  webinar.title,
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 21.sp,
                    fontWeight: FontWeight.w700,
                    color: Colorstheam.nobelblack,
                  ),
                ),
                SizedBox(height: 8.h),

                Text(
                  webinar.meta,
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 11.sp,
                    color: Colorstheam.dimgrey,
                  ),
                ),
                SizedBox(height: 12.h),

                Text(
                  webinar.description,
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 12.sp,
                    height: 1.6,
                    color: Colorstheam.nobelblack,
                  ),
                ),
                SizedBox(height: 18.h),

                SizedBox(
                  width: double.infinity,
                  height: 46.h,
                  child: ElevatedButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      final bottomNav = Get.find<Bottomnavigationcontroller>();
                      bottomNav.openWebinarDetails(webinar);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colorstheam.nobelblack,
                      foregroundColor: Colorstheam.white,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    child: Text(
                      webinar.registrationText.isNotEmpty
                          ? webinar.registrationText.toUpperCase()
                          : 'REGISTER FREE',
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
            "asset/svg/arrowleft.svg",
            width: 10.w,
            height: 10.h,
          ),
        ),
      ),
    );
  }
}