import 'dart:io';
import 'package:get/get.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/typo/apptext.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/animation/textselect.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/apps/module/Authentication/googleauthcontroller.dart';
import 'package:maliaextention/apps/module/Authentication/login/controller/logincontroller.dart';

class Loginview extends GetView<Logincontroller> {
  Loginview({super.key});
  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final horizontalPadding = isTablet ? 32.0 : 16.0;
    final titleSize = isTablet ? 36.0 : 30.sp;
    final subtitleSize = isTablet ? 18.0 : 16.sp;
    final labelSize = isTablet ? 16.0 : 14.sp;
    final fieldFontSize = isTablet ? 16.0 : 14.sp;
    final buttonFontSize = isTablet ? 17.0 : 16.sp;
    final buttonHeight = isTablet ? 54.0 : 44.h;
    final contentWidth = isTablet ? 520.0 : double.infinity;
    Size screensize = MediaQuery.of(context).size;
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
                child: _backButton(),
              ),
            ),
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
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
                      child: Column(
                        children: <Widget>[
                          Expanded(
                            child: SingleChildScrollView(
                              keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.only(
                                top: isTablet ? 24 : 16.h,
                                bottom: 24,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    Apptext.welcometext,
                                    style: TextStyle(
                                      fontSize: titleSize,
                                      fontFamily: "Urbanist",
                                      fontWeight: FontWeight.bold,
                                      color: Colorstheam.nobelblack,
                                    ),
                                  ),
                                  SizedBox(height: isTablet ? 8 : 2.h),
                                  Text(
                                    Apptext.subtitletext,
                                    style: TextStyle(
                                      fontSize: subtitleSize,
                                      fontFamily: "DMSans",
                                      fontWeight: FontWeight.w400,
                                      color: Colorstheam.nobelblack,
                                    ),
                                  ),
                                  SizedBox(height: isTablet ? 32 : 32.h),
                                  Form(
                                    key: controller.formKey,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(
                                                text: 'Email',
                                                style: TextStyle(
                                                  fontFamily: 'DMSans',
                                                  fontSize: labelSize,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colorstheam.black,
                                                ),
                                              ),
                                              TextSpan(
                                                text: '*',
                                                style: TextStyle(
                                                  fontFamily: 'DMSans',
                                                  fontSize: labelSize,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colorstheam.black,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(height: isTablet ? 10 : 8.h),
                                        Obx(() {
                                          return Container(
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(8),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colorstheam.black.withValues(alpha: 0.05),
                                                  blurRadius: 6,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: Theme(
                                              data: Theme.of(context).copyWith(
                                                textSelectionTheme: TextSelectionThemeData(
                                                  cursorColor: Colorstheam.black,
                                                  selectionColor: Colorstheam.black.withValues(alpha: 0.3),
                                                  selectionHandleColor: Colorstheam.black,
                                                ),
                                              ),
                                              child: TextFormField(
                                                controller: controller.inputController,
                                                onChanged: controller.onInputChanged,
                                                validator: controller.validateEmailField,
                                                cursorColor: Colorstheam.black,
                                                selectionControls: Textselect(),
                                                style: TextStyle(
                                                  fontSize: fieldFontSize,
                                                  fontFamily: "DMSans",
                                                  color: Colorstheam.black,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                                decoration: InputDecoration(
                                                  hintText: "Enter your email",
                                                  hintStyle: TextStyle(
                                                    fontSize: fieldFontSize,
                                                    fontWeight: FontWeight.w400,
                                                    fontFamily: "DMSans",
                                                    color: Colorstheam.lightgrey,
                                                  ),
                                                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: isTablet ? 18 : 14,),
                                                  errorText: controller.emailError.value.isEmpty ? null : controller.emailError.value,
                                                  suffixIcon: controller.inputController.text.isEmpty ? null : Icon(
                                                    controller.isEmailValid.value ? Icons.check_circle_outline : Icons.error_outline,
                                                    color: controller.isEmailValid.value ? Colorstheam.green : Colorstheam.Racingred,
                                                  ),
                                                  prefixIconConstraints: const BoxConstraints(
                                                    minWidth: 0,
                                                    minHeight: 0,
                                                  ),
                                                  enabledBorder: OutlineInputBorder(
                                                    borderRadius: BorderRadius.zero,
                                                    borderSide: BorderSide(
                                                      color: controller.inputController.text.isEmpty ? Colorstheam.Silver : controller.isEmailValid.value ? Colorstheam.green : Colorstheam.Racingred,
                                                    ),
                                                  ),
                                                  focusedBorder: OutlineInputBorder(
                                                    borderRadius: BorderRadius.zero,
                                                    borderSide: BorderSide(
                                                      color: controller.isEmailValid.value ? Colorstheam.green : Colorstheam.black,
                                                    ),
                                                  ),
                                                  errorStyle: TextStyle(
                                                    fontSize: isTablet ? 14 : 14.sp,
                                                    fontWeight: FontWeight.w400,
                                                    fontFamily: "DMSans",
                                                    color: Colorstheam.Racingred,
                                                  ),
                                                  errorBorder:
                                                  OutlineInputBorder(
                                                    borderRadius: BorderRadius.zero,
                                                    borderSide: BorderSide(
                                                      color: Colorstheam.Racingred,
                                                    ),
                                                  ),
                                                  focusedErrorBorder: OutlineInputBorder(
                                                    borderRadius: BorderRadius.zero,
                                                    borderSide: BorderSide(color: Colorstheam.Racingred,
                                                    ),
                                                  ),
                                                  filled: true,
                                                  fillColor: Colorstheam.white,
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                        SizedBox(height: isTablet ? 12 : 8.h),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: GestureDetector(
                                            onTap: () {
                                              HapticFeedback.lightImpact();
                                              Get.offAllNamed(
                                                Routes.FORGOTPASSWORD,
                                              );
                                            },
                                            child: Text(
                                              "Forgot Password?",
                                              style: TextStyle(
                                                fontSize: isTablet ? 15 : 13.sp,
                                                fontFamily: "DMSans",
                                                fontWeight: FontWeight.w500,
                                                color: Colorstheam.nobelblack,
                                              ),
                                            ),
                                          ),
                                        ),
                                        SizedBox(height: isTablet ? 28 : 24.h),
                                        Obx(() {
                                          return AnimatedButton(
                                            onTap: () {
                                              if (controller.isLoading.value) {
                                                return;
                                              }
                                              HapticFeedback.lightImpact();
                                              controller.login();
                                            },
                                            child: Container(
                                              height: buttonHeight,
                                              width: double.infinity,
                                              decoration: BoxDecoration(
                                                color: Colorstheam.black,
                                              ),
                                              child: Center(
                                                child: AnimatedSwitcher(
                                                  duration: const Duration(milliseconds: 250,),
                                                  child: controller.isLoading.value ? Row(
                                                    key: const ValueKey("loading",),
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: <Widget>[
                                                      const SizedBox(
                                                        width: 18,
                                                        height: 18,
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2.5,
                                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white,),
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        width: 12,
                                                      ),
                                                      Text(
                                                        "Sign In...",
                                                        style: TextStyle(
                                                          fontSize: buttonFontSize,
                                                          fontFamily: "Urbanist",
                                                          fontWeight: FontWeight.bold,
                                                          color: Colorstheam.white,
                                                        ),
                                                      ),
                                                    ],
                                                  ) : Text(
                                                    Apptext.login,
                                                    key: const ValueKey("login",),
                                                    style: TextStyle(
                                                      fontSize: buttonFontSize,
                                                      fontFamily: "Urbanist",
                                                      fontWeight: FontWeight.bold,
                                                      color: Colorstheam.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                        SizedBox(height: isTablet ? 16 : 12.h),
                                        Row(
                                          children: <Widget>[
                                            Expanded(
                                              child: Divider(
                                                color: Colorstheam.lightgrey,
                                                thickness: 1,
                                              ),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 12,),
                                              child: Text(
                                                "Or Continue With",
                                                style: TextStyle(
                                                  fontSize: isTablet ? 15 : 14.sp,
                                                  fontFamily: "DMSans",
                                                  fontWeight: FontWeight.w500,
                                                  color: Colorstheam.nobelblack,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Divider(
                                                color: Colorstheam.lightgrey,
                                                thickness: 1,
                                              ),
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: isTablet ? 20 : 16.h),
                                        Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.center,
                                          children: <Widget>[
                                            GestureDetector(
                                              onTap: () async {
                                                HapticFeedback.lightImpact();
                                                Get.find<GoogleAuthController>().signInWithGoogle();
                                              },
                                              child: SvgPicture.asset(
                                                "asset/svg/google.svg",
                                                height: isTablet ? 52 : 48.h,
                                                width: isTablet ? 52 : 48.w,
                                              ),
                                            ),

                                            if (Platform.isIOS) ...[
                                              SizedBox(
                                                width: isTablet ? 16 : 12.w,
                                              ),
                                              GestureDetector(
                                                onTap: () {
                                                  HapticFeedback.lightImpact();
                                                  Get.find<GoogleAuthController>().signInWithApple();
                                                },
                                                child: SvgPicture.asset(
                                                  "asset/svg/apple.svg",
                                                  height: isTablet ? 52 : 48.h,
                                                  width: isTablet ? 52 : 48.w,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.only(
                              top: 12,
                              bottom: isTablet ? 20 : 12,
                            ),
                            child: Center(
                              child: RichText(
                                textAlign: TextAlign.center,
                                text: TextSpan(
                                  text: "Don’t have an account?",
                                  style: TextStyle(
                                    fontSize: isTablet ? 17 : 16.sp,
                                    fontWeight: FontWeight.w400,
                                    fontFamily: "DMSans",
                                    color: Colorstheam.black,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: " Sign up",
                                      style: TextStyle(
                                        fontSize: isTablet ? 17 : 16.sp,
                                        color: Colorstheam.black,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: "DMSans",
                                      ),
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () {
                                          HapticFeedback.lightImpact();
                                          Get.offAllNamed(Routes.ACCOUNTOPTION);
                                        },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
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
  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        Get.offAllNamed(Routes.ONBOARDING);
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