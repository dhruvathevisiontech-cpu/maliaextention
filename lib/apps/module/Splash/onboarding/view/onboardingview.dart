
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/apps/module/Splash/onboarding/controller/onboardingcontroller.dart';

class Onboardingview extends GetView<Onboardingcontroller> {
  Onboardingview({super.key});

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width >= 600;

    final contentWidth = isTablet
        ? 520.0
        : screenSize.width;

    final horizontalPadding = isTablet ? 32.0 : 16.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colorstheam.white,
        body: SafeArea(
          child: Center(
            child: SizedBox(
              width: contentWidth,
              height: screenSize.height,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: isTablet ? 36 : 8),

                    // Main Heading
                    Text(
                      Apptext.MainText,
                      style: TextStyle(
                        fontSize: isTablet ? 36 : 30.sp,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Urbanist',
                        color: Colorstheam.nobelblack,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Subtitle
                    Text(
                      Apptext.onboardingsubtitle,
                      style: TextStyle(
                        fontSize: isTablet ? 18 : 16.sp,
                        fontWeight: FontWeight.w400,
                        fontFamily: 'DMSans',
                        color: Colorstheam.nobelblack,
                      ),
                    ),

                    const Spacer(),

                    // Login Button
                    Obx(
                          () => AnimatedButton(
                        onTap: () async {
                          HapticFeedback.lightImpact();
                          controller.selectButton(0);

                          await Future.delayed(
                            const Duration(milliseconds: 200),
                          );

                          Get.offAllNamed(Routes.LOGIN);
                        },
                        child: Container(
                          height: isTablet ? 54 : 44.h,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: controller.selectedButton.value == 0
                                ? Colorstheam.nobelblack
                                : Colorstheam.white,
                            border: Border.all(
                              color: Colorstheam.nobelblack,
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              Apptext.login,
                              style: TextStyle(
                                fontSize: isTablet ? 17 : 16.sp,
                                fontFamily: 'Urbanist',
                                fontWeight: FontWeight.bold,
                                color: controller.selectedButton.value == 0
                                    ? Colorstheam.white
                                    : Colorstheam.nobelblack,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: isTablet ? 12 : 8.h),

                    // Signup Button
                    Obx(
                          () => AnimatedButton(
                        onTap: () async {
                          HapticFeedback.lightImpact();
                          controller.selectButton(1);

                          await Future.delayed(
                            const Duration(milliseconds: 200),
                          );

                          Get.offAllNamed(Routes.ACCOUNTOPTION);
                        },
                        child: Container(
                          height: isTablet ? 54 : 44.h,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: controller.selectedButton.value == 1
                                ? Colorstheam.nobelblack
                                : Colorstheam.white,
                            border: Border.all(
                              color: Colorstheam.nobelblack,
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              Apptext.signup,
                              style: TextStyle(
                                fontSize: isTablet ? 17 : 16.sp,
                                fontFamily: 'Urbanist',
                                fontWeight: FontWeight.bold,
                                color: controller.selectedButton.value == 1
                                    ? Colorstheam.white
                                    : Colorstheam.nobelblack,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: isTablet ? 28 : 20.h),

                    // Continue as Guest
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Get.offAllNamed(Routes.BOTTOMNAV);
                        },
                        child: RichText(
                          text: TextSpan(
                            text: 'Continue as ',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: isTablet ? 17 : 16.sp,
                              fontWeight: FontWeight.w400,
                              color: Colorstheam.black,
                            ),
                            children: [
                              TextSpan(
                                text: 'Guest User',
                                style: TextStyle(
                                  fontFamily: 'DMSans',
                                  fontSize: isTablet ? 17 : 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colorstheam.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: isTablet ? 32 : 24.h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}