import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/apps/module/EducationScreen/onlinetraining/controller/onlinetrainingcontroller.dart';
import 'package:maliaextention/apps/module/EducationScreen/onlinetrainingviewclass/controller/onlinetrainingviewclasscontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/model/onlineeducationmodel.dart';

class Onlinetrainingview extends GetView<Onlinetrainingcontroller> {
  const Onlinetrainingview({super.key});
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
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1.h),
            child: Container(
              height: 1.h,
              width: double.infinity,
              color: Colorstheam.clusterwhite,
            ),
          ),
          title: Padding(
            padding: EdgeInsets.only(left: screensize.width * 0.04),
            child: Row(children: <Widget>[_backButton()]),
          ),
          actions: [
            _headerIcon(
              icon: "asset/svg/search.svg",
              onTap: () {
                HapticFeedback.lightImpact();
                final bottomNav = Get.find<Bottomnavigationcontroller>();
                bottomNav.selectedIndex.value = 1;
                bottomNav.currentPage.value = PageType.search;
              },
            ),
            SizedBox(width: 20.w),
            Padding(
              padding: EdgeInsets.only(right: screensize.width * 0.04),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  final bottomNav = Get.find<Bottomnavigationcontroller>();
                  bottomNav.selectedIndex.value = 0;
                  bottomNav.currentPage.value = PageType.viewcart;
                },
                child: Obx(() {
                  if (!Get.isRegistered<Cartcontroller>()) {
                    Get.put(Cartcontroller());
                  }
                  final cartController = Get.find<Cartcontroller>();
                  final quantity = cartController.totalQuantity;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      SvgPicture.asset(
                        "asset/svg/cart.svg",
                        height: 22.h,
                        width: 22.w,
                      ),
                      if (quantity > 0)
                        Positioned(
                          right: -9.w,
                          top: -8.h,
                          child: Container(
                            constraints: BoxConstraints(
                              minWidth: 17.w,
                              minHeight: 17.h,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 4.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colorstheam.nobelblack,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              quantity > 99 ? '99+' : quantity.toString(),
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontFamily: "Urbanist",
                                color: Colorstheam.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            children: <Widget>[
              SizedBox(height: screensize.height * 0.01),
              Padding(
                padding: EdgeInsets.only(left: screensize.width * 0.04),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    "Online Training",
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontFamily: "Urbanist",
                      fontWeight: FontWeight.bold,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: screensize.width * 0.04,
                  right: screensize.width * 0.04,
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    "Learn directly from Dimitra and certified Malia instructors with hands-on practice, real-time feedback, and the confidence to start booking clients immediately.",
                    style: TextStyle(
                      height: 1.4,
                      fontSize: 14.sp,
                      fontFamily: "DMSans",
                      fontWeight: FontWeight.w500,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                ),
              ),
              SizedBox(height: screensize.height * 0.01),
              Padding(
                padding: EdgeInsets.only(
                  left: screensize.width * 0.04,
                  right: screensize.width * 0.04,
                ),
                child: Divider(height: 1, color: Colorstheam.arabiangrey),
              ),
              SizedBox(height: screensize.height * 0.01),

              Padding(
                padding: EdgeInsets.only(
                  left: screensize.width * 0.04,
                  right: screensize.width * 0.04,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      "All Courses",
                      style: TextStyle(
                        fontSize: 22.sp,
                        fontFamily: "Urbanist",
                        fontWeight: FontWeight.bold,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                    Obx(
                          () => Text(
                        "Total ${controller.courses.length} Courses",
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: "DMSans",
                          fontWeight: FontWeight.bold,
                          color: Colorstheam.nobelblack.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: screensize.height * 0.01),

              Obx(() {
                if (controller.isLoading.value &&
                    controller.courses.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 50.h),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  );
                }

                if (controller.errorMessage.value.isNotEmpty &&
                    controller.courses.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: screensize.width * 0.04,
                      vertical: 30.h,
                    ),
                    child: Column(
                      children: [
                        Text(
                          controller.errorMessage.value,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: "DMSans",
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        GestureDetector(
                          onTap: controller.fetchOnlineEducationCourses,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 24.w,
                              vertical: 10.h,
                            ),
                            color: Colorstheam.nobelblack,
                            child: Text(
                              "Retry",
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: "DMSans",
                                fontWeight: FontWeight.w600,
                                color: Colorstheam.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (controller.courses.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 30.h),
                    child: Text(
                      "No courses available at the moment.",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: "DMSans",
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  );
                }

                return Column(
                  children: controller.courses.asMap().entries.map((entry) {
                    return Column(
                      children: [
                        _courseCard(
                          entry.value,
                          screensize,
                        ),
                        SizedBox(height: screensize.height * 0.01),
                      ],
                    );
                  }).toList(),
                );
              }),

            ],
          ),
        ),
      ),
    );
  }


  Widget _courseCard(
      OnlineEducationCourse course,
      Size screensize,
      ) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: screensize.width * 0.04,
      ),
      padding: EdgeInsets.only(bottom: 20.h),
      color: Colorstheam.clusterwhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product image
          if (course.imageUrl != null &&
              course.imageUrl!.isNotEmpty)
            Image.network(
              course.imageUrl!,
              width: double.infinity,
              height: 190.h,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'asset/image/image02.webp',
                  width: double.infinity,
                  height: 190.h,
                  fit: BoxFit.cover,
                );
              },
            ),

          SizedBox(height: 15.h),

          // Product title
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 15.w),
            child: Text(
              course.title,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colorstheam.nobelblack,
              ),
            ),
          ),

          SizedBox(height: 10.h),

          // Shopify product description
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 15.w),
            child: Text(
              course.description,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 14.sp,
                height: 1.5,
                color: Colorstheam.nobelblack,
              ),
            ),
          ),

          SizedBox(height: 16.h),

          // Login to see price
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 15.w),
            child: InkWell(
              onTap: () {
                Get.toNamed('/login');
              },
              child: Text(
                'Login to see price',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 14.sp,
                  decoration: TextDecoration.underline,
                  color: Colorstheam.nobelblack,
                ),
              ),
            ),
          ),

          SizedBox(height: 15.h),

          // View Details button
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 15.w),
            child: SizedBox(
              width: double.infinity,
              height: 40.h,
              child: ElevatedButton(

                onPressed: () {
                  HapticFeedback.lightImpact();

                  final detailController =
                  Get.isRegistered<Onlinetrainingviewclasscontroller>()
                      ? Get.find<Onlinetrainingviewclasscontroller>()
                      : Get.put(Onlinetrainingviewclasscontroller());

                  // Pass the tapped course to the detail controller.
                  detailController.setCourse(course);

                  final bottomNav =
                  Get.find<Bottomnavigationcontroller>();

                  bottomNav.selectedIndex.value = 3;
                  bottomNav.currentPage.value =
                      PageType.onlinetrainingviewclass;
                },

                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF242426),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                child: Text(
                  'View Details',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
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
        bottomNav.selectedIndex.value = 3;
        bottomNav.currentPage.value = PageType.education;
      },
      child: Container(
        width: 32.w,
        height: 32.h,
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

  Widget _headerIcon({required String icon, VoidCallback? onTap}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 22.w,
        height: 22.w,
        child: SvgPicture.asset(icon, width: 22.w, height: 22.w),
      ),
    );
  }
}
