import 'package:get/get.dart';
import 'package:pinput/pinput.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/apps/module/Authentication/forgotpassword/controller/forgotpasswordcontroller.dart';
import 'package:maliaextention/apps/module/Authentication/forgotpasswordcode/controller/forgotpasscodecontroller.dart';

class Forgotpasscodeview extends GetView<Forgotpasscodecontroller> {
  Forgotpasscodeview({super.key});
  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final horizontalPadding = isTablet ? 32.0 : 16.0;
    final contentWidth = isTablet ? 520.0 : double.infinity;
    final titleSize = isTablet ? 36.0 : 30.sp;
    final subtitleSize = isTablet ? 18.0 : 16.sp;
    final buttonFontSize = isTablet ? 17.0 : 16.sp;
    final buttonHeight = isTablet ? 54.0 : 44.h;
    void goBack() {
      HapticFeedback.lightImpact();
      final forgotPasswordController = Get.find<Forgotpasswordcontroller>();
      forgotPasswordController.inputController.clear();
      forgotPasswordController.emailError.value = "";
      forgotPasswordController.isEmailValid.value = false;
      Get.back();
    }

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
          goBack();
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
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
            ),
            leading: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Center(
                child: InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  onTap: goBack,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colorstheam.black,
                      border: Border.all(color: Colorstheam.black, width: 1.5),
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
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Center(
                  child: SizedBox(
                    width: contentWidth,
                    height: constraints.maxHeight,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.only(
                          top: isTablet ? 32 : 24.h,
                          bottom: 32,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              Apptext.forgotpasswordcode,
                              style: TextStyle(
                                fontSize: titleSize,
                                fontFamily: "Urbanist",
                                color: Colorstheam.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: isTablet ? 8 : 2.h),
                            RichText(
                              text: TextSpan(
                                text:
                                    "Enter 6 digit code that you receive on your email",
                                style: TextStyle(
                                  fontFamily: "DMSans",
                                  fontSize: subtitleSize,
                                  fontWeight: FontWeight.w500,
                                  color: Colorstheam.nobelblack,
                                ),
                                children: [
                                  TextSpan(
                                    text: " (${controller.email})",
                                    style: TextStyle(
                                      fontSize: subtitleSize,
                                      fontFamily: "DMSans",
                                      fontWeight: FontWeight.bold,
                                      color: Colorstheam.nobelblack,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: isTablet ? 28 : 20.h),
                            LayoutBuilder(
                              builder: (context, otpConstraints) {
                                final spacing = isTablet ? 16.0 : 8.0;
                                final pinWidth =
                                    ((otpConstraints.maxWidth - (spacing * 5)) /
                                            6)
                                        .clamp(38.0, 64.0);
                                final pinHeight = isTablet ? 60.0 : 48.h;
                                final defaultPinTheme = PinTheme(
                                  width: pinWidth,
                                  height: pinHeight,
                                  textStyle: TextStyle(
                                    fontFamily: "DMSans",
                                    fontWeight: FontWeight.bold,
                                    color: Colorstheam.nobelblack,
                                    fontSize: isTablet ? 22 : 16.sp,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colorstheam.white,
                                    border: Border.all(
                                      color: Colorstheam.Silver,
                                    ),
                                  ),
                                );
                                return Pinput(
                                  controller: controller.otpController,
                                  focusNode: controller.otpFocusNode,
                                  length: 6,
                                  autofocus: true,
                                  keyboardType: TextInputType.number,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  defaultPinTheme: defaultPinTheme,
                                  focusedPinTheme: defaultPinTheme.copyWith(
                                    textStyle: TextStyle(
                                      fontFamily: "DMSans",
                                      color: Colorstheam.black,
                                      fontWeight: FontWeight.bold,
                                      fontSize: isTablet ? 24 : 22.sp,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colorstheam.white,
                                      border: Border.all(
                                        color: Colorstheam.nobelblack,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  submittedPinTheme: defaultPinTheme.copyWith(
                                    textStyle: TextStyle(
                                      fontFamily: "DMSans",
                                      fontWeight: FontWeight.bold,
                                      color: Colorstheam.nobelblack,
                                      fontSize: isTablet ? 24 : 22.sp,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colorstheam.white,
                                      border: Border.all(
                                        color: Colorstheam.nobelblack,
                                      ),
                                    ),
                                  ),
                                  onCompleted: (_) {
                                    controller.verifyOtp();
                                  },
                                );
                              },
                            ),
                            SizedBox(height: isTablet ? 16 : 12.h),
                            Obx(() {
                              return controller.canResend.value
                                  ? Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: <Widget>[
                                        Text(
                                          "Email not received?",
                                          style: TextStyle(
                                            fontFamily: "DMSans",
                                            fontWeight: FontWeight.w400,
                                            color: Colorstheam.nobelblack,
                                            fontSize: isTablet ? 16 : 16.sp,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 4,
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                Text(
                                                  "Resend Code",
                                                  style: TextStyle(
                                                    fontFamily: "DMSans",
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        Colorstheam.nobelblack,
                                                    fontSize: isTablet
                                                        ? 16
                                                        : 16.sp,
                                                  ),
                                                ),
                                                Container(
                                                  height: 1.5.h,
                                                  width: isTablet ? 100 : 100.w,
                                                  color: Colorstheam.nobelblack,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      "Resend code in ${controller.seconds.value}s",
                                      style: TextStyle(
                                        fontFamily: "DMSans",
                                        fontWeight: FontWeight.w400,
                                        color: Colorstheam.nobelblack,
                                        fontSize: isTablet ? 16 : 16.sp,
                                      ),
                                    );
                            }),
                            SizedBox(height: isTablet ? 36 : 32.h),
                            Obx(
                              () => AnimatedButton(
                                onTap: () {
                                  if (controller.isLoading.value) return;
                                  HapticFeedback.lightImpact();
                                  controller.verifyOtp();
                                },
                                child: Container(
                                  height: buttonHeight,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colorstheam.nobelblack,
                                  ),
                                  child: Center(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      child: controller.isLoading.value
                                          ? Row(
                                              key: const ValueKey("loading"),
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                SizedBox(
                                                  width: 18.w,
                                                  height: 18.h,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    valueColor:
                                                        AlwaysStoppedAnimation<
                                                          Color
                                                        >(Colors.white),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  "Confirm...",
                                                  style: TextStyle(
                                                    fontFamily: "DMSans",
                                                    fontSize: buttonFontSize,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colorstheam
                                                        .clusterwhite,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : Text(
                                              "Confirm",
                                              key: const ValueKey("Confirm"),
                                              style: TextStyle(
                                                fontFamily: "DMSans",
                                                fontSize: buttonFontSize,
                                                fontWeight: FontWeight.bold,
                                                color: Colorstheam.clusterwhite,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
      ),
    );
  }
}
