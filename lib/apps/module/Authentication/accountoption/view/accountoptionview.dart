
// ignore_for_file: prefer_const_constructors_in_immutables

/// ------------------------------------------------------------
/// Change Log
/// ------------------------------------------------------------
/// 2026-08-06
/// - Build This Screen
/// ------------------------------------------------------------

import 'package:get/get.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/apps/module/Authentication/accountoption/controller/accountoptioncontroller.dart';

class Accountoptionview extends GetView<Accountoptioncontroller> {
  Accountoptionview({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          Get.offAllNamed(Routes.ONBOARDING);
        },
        child: Scaffold(
          backgroundColor: Colorstheam.white,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: Colorstheam.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 56,
            titleSpacing: 0,
            leadingWidth: 56,
            leading: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Center(
                child: InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Get.offAllNamed(Routes.ONBOARDING);
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colorstheam.black,
                      border: Border.all(
                        color: Colorstheam.black,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        "asset/svg/arrowleft.svg",
                        width: 10,
                        height: 10,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(1.h),
              child: Container(
                height: 1.h,
                width: double.infinity,
                color: Colorstheam.clusterwhite,
              ),
            ),
          ),

          body: LayoutBuilder(
            builder: (context, constraints) {
              final bool isTablet = constraints.maxWidth >= 600;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isTablet ? 620 : double.infinity,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 28 : 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: isTablet ? 36 : 20.h),

                          // Create Account title
                          Text(
                            Apptext.createaccount,
                            style: TextStyle(
                              fontSize: isTablet ? 38 : 30.sp,
                              fontFamily: "Urbanist",
                              fontWeight: FontWeight.bold,
                              color: Colorstheam.black,
                            ),
                          ),

                          // Subtitle
                          Text(
                            Apptext.subtitle,
                            style: TextStyle(
                              fontSize: isTablet ? 18 : 16.sp,
                              fontFamily: "DMSans",
                              fontWeight: FontWeight.w400,
                              color: Colorstheam.black,
                            ),
                          ),

                          SizedBox(height: isTablet ? 28 : 18.h),

                          // Professional stylist heading
                          Center(
                            child: Text(
                              Apptext.areyouprosytlist,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: isTablet ? 27 : 22.sp,
                                fontFamily: "Urbanist",
                                fontWeight: FontWeight.bold,
                                color: Colorstheam.nobelblack,
                              ),
                            ),
                          ),

                          SizedBox(height: isTablet ? 18 : 12.h),

                          // Professional stylist card
                          Obx(
                                () => _optionCard(
                              isTablet: isTablet,
                              selected:
                              controller.selectedOption.value == 0,
                              title: "Yes, I’m a Licensed Stylist",
                              description:
                              "Unlock pro pricing, exclusive education resources, and early access to new collections.",
                              buttonText: "Pro Stylist Registration",
                              onTap: () {
                                HapticFeedback.lightImpact();
                                controller.selectOption(0);
                                Get.offAllNamed(
                                  Routes.PROSTYLISTREGISTRATION,
                                );
                              },
                            ),
                          ),

                          SizedBox(height: isTablet ? 20 : 16.h),

                          // Consumer card
                          Obx(
                                () => _optionCard(
                              isTablet: isTablet,
                              selected:
                              controller.selectedOption.value == 1,
                              title: "No, I’m a Consumer",
                              description:
                              "Create a basic account to browse collections and purchase premium hair extensions.",
                              buttonText: "Create Your Account",
                              onTap: () {
                                HapticFeedback.lightImpact();
                                controller.selectOption(1);
                                Get.offAllNamed(Routes.CREATEACCOUNT);
                              },
                            ),
                          ),

                          SizedBox(height: isTablet ? 34 : 28.h),

                          // Sign in
                          Center(
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                text: "Have an account?",
                                style: TextStyle(
                                  fontSize: isTablet ? 17 : 16.sp,
                                  fontWeight: FontWeight.w400,
                                  fontFamily: "DMSans",
                                  color: Colorstheam.nobelblack,
                                ),
                                children: [
                                  TextSpan(
                                    text: " Sign in",
                                    style: TextStyle(
                                      fontSize: isTablet ? 17 : 16.sp,
                                      color: Colorstheam.nobelblack,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: "DMSans",
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        Get.offAllNamed(Routes.LOGIN);
                                      },
                                  ),
                                ],
                              ),
                            ),
                          ),

                          SizedBox(height: isTablet ? 36 : 24.h),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _optionCard({
    required bool isTablet,
    required bool selected,
    required String title,
    required String description,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: isTablet ? 220 : 186.h,
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 20 : 10,
          vertical: isTablet ? 18 : 14.h,
        ),
        decoration: BoxDecoration(
          color: selected
              ? Colorstheam.nobelblack
              : Colorstheam.white,
          border: Border.all(
            color: Colorstheam.nobelblack,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isTablet ? 25 : 22.sp,
                fontFamily: "Urbanist",
                fontWeight: FontWeight.bold,
                color: selected
                    ? Colorstheam.clusterwhite
                    : Colorstheam.nobelblack,
              ),
            ),

            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isTablet ? 16 : 14.sp,
                fontFamily: "Urbanist",
                fontWeight: FontWeight.w500,
                color: selected
                    ? Colorstheam.clusterwhite
                    : Colorstheam.nobelblack,
              ),
            ),

            Container(
              width: double.infinity,
              height: isTablet ? 50 : 44.h,
              decoration: BoxDecoration(
                color: selected
                    ? Colorstheam.clusterwhite
                    : Colorstheam.white,
                border: Border.all(
                  color: selected
                      ? Colorstheam.clusterwhite
                      : Colorstheam.nobelblack,
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  buttonText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isTablet ? 17 : 16.sp,
                    fontFamily: "DMSans",
                    fontWeight: FontWeight.bold,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}