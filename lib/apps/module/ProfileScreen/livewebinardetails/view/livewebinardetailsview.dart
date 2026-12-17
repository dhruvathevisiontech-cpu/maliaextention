
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:maliaextention/apps/module/ProfileScreen/livewebinardetails/controller/livewebinardetailscontroller.dart';
import 'package:maliaextention/apps/model/webinarmodel.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';

class Livewebinardetailsview extends GetView<Livewebinardetailscontroller> {
  const Livewebinardetailsview({super.key});

  @override
  Widget build(BuildContext context) {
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
                  'Live Webinars',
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
            child: Container(
              height: 1.h,
              color: Colorstheam.clusterwhite,
            ),
          ),
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return Center(
              child: SizedBox(
                height: 25.h,
                width: 25.w,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: Colorstheam.nobelblack,
                ),
              ),
            );
          }

          if (controller.errorMessage.value.isNotEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.errorMessage.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 14.sp,
                        color: Colors.grey,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    TextButton(
                      onPressed: controller.fetchWebinarDetails,
                      child: Text(
                        'TRY AGAIN',
                        style: TextStyle(
                          fontFamily: 'Urbanist',
                          fontWeight: FontWeight.w700,
                          color: Colorstheam.nobelblack,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final details = controller.webinarDetails.value;

          if (details == null) {
            return const Center(
              child: Text('No webinar details available.'),
            );
          }

          final heroImage = details.heroImageUrl.isNotEmpty
              ? details.heroImageUrl
              : controller.webinar.imageUrl;

          return RefreshIndicator(
            color: Colorstheam.clusterwhite,
            backgroundColor: Colorstheam.nobelblack,
            onRefresh: controller.fetchWebinarDetails,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(bottom: 35.h),
              children: [
                // HERO IMAGE
                if (heroImage.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: heroImage,
                    width: double.infinity,
                    height: 230.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 230.h,
                      color: Colorstheam.clusterwhite,
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 230.h,
                      color: Colorstheam.clusterwhite,
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 22.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 26.h),

                      // EYEBROW
                      if (details.eyebrow.isNotEmpty)
                        Text(
                          details.eyebrow,
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),

                      SizedBox(height: 10.h),

                      // TITLE
                      Text(
                        details.title.isNotEmpty
                            ? details.title
                            : controller.webinar.title,
                        style: TextStyle(
                          fontFamily: 'Urbanist',
                          fontSize: 28.sp,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: Colorstheam.nobelblack,
                        ),
                      ),

                      SizedBox(height: 16.h),

                      // INTRODUCTION
                      if (details.introduction.isNotEmpty)
                        Text(
                          details.introduction,
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 14.sp,
                            height: 1.7,
                            color: Colors.grey.shade800,
                          ),
                        ),

                      SizedBox(height: 25.h),

                      // WEBINAR SCHEDULE
                      if (details.schedule.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(18.w),
                          decoration: BoxDecoration(
                            color: Colorstheam.clusterwhite,
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.calendar_month_outlined,
                                size: 22.sp,
                                color: Colorstheam.nobelblack,
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Text(
                                  details.schedule,
                                  style: TextStyle(
                                    fontFamily: 'DMSans',
                                    fontSize: 14.sp,
                                    height: 1.6,
                                    fontWeight: FontWeight.w600,
                                    color: Colorstheam.nobelblack,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // COUNTDOWN
                      if (details.eventDateTimeUtc != null) ...[
                        SizedBox(height: 25.h),
                        Text(
                          'Days until webinar',
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 19.sp,
                            fontWeight: FontWeight.w700,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                        SizedBox(height: 13.h),
                        Row(
                          children: [
                            _countdownItem(
                              controller.countdownDays.value,
                              'Days',
                            ),
                            SizedBox(width: 10.w),
                            _countdownItem(
                              controller.countdownHours.value,
                              'Hours',
                            ),
                            SizedBox(width: 10.w),
                            _countdownItem(
                              controller.countdownMinutes.value,
                              'Mins',
                            ),
                          ],
                        ),
                      ],

                      // GOOGLE CALENDAR BUTTON
                      if (details.calendarUrl.isNotEmpty) ...[
                        SizedBox(height: 18.h),
                        _outlineButton(
                          text: 'Add to Google Calendar',
                          icon: Icons.calendar_month_outlined,
                          onPressed: () => _openUrl(details.calendarUrl),
                        ),
                      ],

                      // TOPICS
                      if (details.topics.isNotEmpty) ...[
                        SizedBox(height: 35.h),
                        Text(
                          "What we'll talk about",
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 23.sp,
                            fontWeight: FontWeight.w800,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                        SizedBox(height: 18.h),
                        ...details.topics.map(
                              (topic) => Padding(
                            padding: EdgeInsets.only(bottom: 20.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topic.title,
                                  style: TextStyle(
                                    fontFamily: 'Urbanist',
                                    fontSize: 17.sp,
                                    fontWeight: FontWeight.w700,
                                    color: Colorstheam.nobelblack,
                                  ),
                                ),
                                if (topic.description.isNotEmpty) ...[
                                  SizedBox(height: 7.h),
                                  Text(
                                    topic.description,
                                    style: TextStyle(
                                      fontFamily: 'DMSans',
                                      fontSize: 13.sp,
                                      height: 1.6,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],

                      // PROMOTION
                      if (details.promotionTitle.isNotEmpty) ...[
                        SizedBox(height: 12.h),
                        Divider(color: Colorstheam.clusterwhite),
                        SizedBox(height: 20.h),
                        Text(
                          details.promotionTitle,
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontSize: 23.sp,
                            fontWeight: FontWeight.w800,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        if (details.promotionDescription.isNotEmpty)
                          Text(
                            details.promotionDescription,
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 14.sp,
                              height: 1.7,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        if (details.promotionUrl.isNotEmpty) ...[
                          SizedBox(height: 20.h),
                          _primaryButton(
                            text: details.promotionButtonText.isNotEmpty
                                ? details.promotionButtonText
                                : 'Learn About The Class',
                            onPressed: () => _openUrl(details.promotionUrl),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _countdownItem(int value, String label) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        decoration: BoxDecoration(
          border: Border.all(
            color: Colorstheam.clusterwhite,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              value.toString().padLeft(2, '0'),
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 25.sp,
                fontWeight: FontWeight.w800,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 10.sp,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _outlineButton({
    required String text,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50.h,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18.sp),
        label: Text(
          text,
          style: TextStyle(
            fontFamily: 'Urbanist',
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colorstheam.nobelblack,
          side: BorderSide(color: Colorstheam.nobelblack),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4.r),
          ),
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String text,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colorstheam.nobelblack,
          foregroundColor: Colorstheam.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4.r),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Urbanist',
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null) return;

    try {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      Get.snackbar(
        'Unable to open link',
        'Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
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
}
