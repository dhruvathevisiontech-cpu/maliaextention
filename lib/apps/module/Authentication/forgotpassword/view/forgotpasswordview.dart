import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/animation/textselect.dart';
import 'package:maliaextention/apps/module/Authentication/forgotpassword/controller/forgotpasswordcontroller.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/typo/apptext.dart';

class Forgotpasswordview extends GetView<Forgotpasswordcontroller> {
  Forgotpasswordview({super.key});
  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final horizontalPadding = isTablet ? 32.0 : 16.0;
    final contentWidth = isTablet ? 520.0 : double.infinity;
    final titleSize = isTablet ? 36.0 : 30.sp;
    final subtitleSize = isTablet ? 18.0 : 16.sp;
    final labelSize = isTablet ? 16.0 : 14.sp;
    final fieldFontSize = isTablet ? 16.0 : 14.sp;
    final buttonFontSize = isTablet ? 17.0 : 16.sp;
    final buttonHeight = isTablet ? 54.0 : 44.h;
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
          Get.offAllNamed(Routes.LOGIN);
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
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Get.offAllNamed(Routes.LOGIN);
                  },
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
                              Apptext.forgotpasswordtitle,
                              style: TextStyle(
                                fontSize: titleSize,
                                fontFamily: "Urbanist",
                                color: Colorstheam.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: isTablet ? 8 : 2.h),
                            Text(
                              Apptext.forgotpasswordsubtitle,
                              style: TextStyle(
                                fontFamily: "DMSans",
                                fontSize: subtitleSize,
                                fontWeight: FontWeight.w400,
                                color: Colorstheam.nobelblack,
                              ),
                            ),
                            SizedBox(height: isTablet ? 36 : 32.h),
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
                                            fontSize: labelSize,
                                            fontFamily: 'DMSans',
                                            fontWeight: FontWeight.w600,
                                            color: Colorstheam.nobelblack,
                                          ),
                                        ),
                                        TextSpan(
                                          text: '*',
                                          style: TextStyle(
                                            fontSize: labelSize,
                                            fontFamily: 'DMSans',
                                            fontWeight: FontWeight.w600,
                                            color: Colorstheam.nobelblack,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: isTablet ? 10 : 8.h),
                                  Obx(() {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        textSelectionTheme:
                                            TextSelectionThemeData(
                                              cursorColor: Colorstheam.black,
                                              selectionColor: Colorstheam.black
                                                  .withValues(alpha: 0.3),
                                              selectionHandleColor:
                                                  Colorstheam.black,
                                            ),
                                      ),
                                      child: TextFormField(
                                        controller: controller.inputController,
                                        onChanged: controller.onInputChanged,
                                        validator:
                                            controller.validateEmailField,
                                        cursorColor: Colorstheam.black,
                                        selectionControls: Textselect(),
                                        style: TextStyle(
                                          fontFamily: "DMSans",
                                          fontSize: fieldFontSize,
                                          color: Colorstheam.black,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: "Enter your email",
                                          hintStyle: TextStyle(
                                            fontFamily: "DMSans",
                                            fontSize: fieldFontSize,
                                            fontWeight: FontWeight.w500,
                                            color: Colorstheam.lightgrey,
                                          ),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: isTablet ? 18 : 14,
                                          ),
                                          errorText:
                                              controller
                                                  .emailError
                                                  .value
                                                  .isEmpty
                                              ? null
                                              : controller.emailError.value,
                                          suffixIcon:
                                              controller
                                                  .inputController
                                                  .text
                                                  .isEmpty
                                              ? null
                                              : Icon(
                                                  controller.isEmailValid.value
                                                      ? Icons
                                                            .check_circle_outline
                                                      : Icons.error_outline,
                                                  color:
                                                      controller
                                                          .isEmailValid
                                                          .value
                                                      ? Colorstheam.green
                                                      : Colorstheam.Racingred,
                                                ),
                                          prefixIconConstraints:
                                              const BoxConstraints(
                                                minWidth: 0,
                                                minHeight: 0,
                                              ),
                                          enabledBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color:
                                                  controller
                                                      .inputController
                                                      .text
                                                      .isEmpty
                                                  ? Colorstheam.Silver
                                                  : controller
                                                        .isEmailValid
                                                        .value
                                                  ? Colorstheam.green
                                                  : Colorstheam.Racingred,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color:
                                                  controller.isEmailValid.value
                                                  ? Colorstheam.green
                                                  : Colorstheam.black,
                                            ),
                                          ),
                                          errorStyle: TextStyle(
                                            fontFamily: "DMSans",
                                            fontWeight: FontWeight.w500,
                                            color: Colorstheam.Racingred,
                                            fontSize: isTablet ? 14 : 14.sp,
                                          ),
                                          errorBorder: OutlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colorstheam.Racingred,
                                            ),
                                          ),
                                          focusedErrorBorder:
                                              OutlineInputBorder(
                                                borderSide: BorderSide(
                                                  color: Colorstheam.Racingred,
                                                ),
                                              ),
                                          filled: true,
                                          fillColor: Colorstheam.white,
                                        ),
                                      ),
                                    );
                                  }),
                                  SizedBox(height: isTablet ? 32 : 24.h),
                                  Obx(() {
                                    return AnimatedButton(
                                      onTap: () {
                                        if (controller.isLoading.value) {
                                          return;
                                        }
                                        HapticFeedback.lightImpact();
                                        if (!(controller.formKey.currentState
                                                ?.validate() ??
                                            false)) {
                                          return;
                                        }
                                        if (!controller.isEmailValid.value) {
                                          return;
                                        }
                                        final email = controller
                                            .inputController
                                            .text
                                            .trim();
                                        Get.toNamed(
                                          Routes.FORGOTPASSWORDCODE,
                                          arguments: {'email': email},
                                        );
                                      },
                                      child: Container(
                                        height: buttonHeight,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: Colorstheam.black,
                                        ),
                                        child: Center(
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 250,
                                            ),
                                            child: controller.isLoading.value
                                                ? Row(
                                                    key: const ValueKey(
                                                      "loading",
                                                    ),
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: <Widget>[
                                                      const SizedBox(
                                                        width: 18,
                                                        height: 18,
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
                                                        "Send...",
                                                        style: TextStyle(
                                                          fontFamily: "DMSans",
                                                          fontSize:
                                                              buttonFontSize,
                                                          color:
                                                              Colorstheam.white,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  )
                                                : Text(
                                                    Apptext.send,
                                                    key: const ValueKey("Send"),
                                                    style: TextStyle(
                                                      color: Colorstheam.white,
                                                      fontSize: buttonFontSize,
                                                      fontFamily: "DMSans",
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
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
