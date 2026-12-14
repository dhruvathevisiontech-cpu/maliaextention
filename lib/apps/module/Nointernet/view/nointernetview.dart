import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/animation/animated_button.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/apps/module/Nointernet/controller/nointernetcontroller.dart';

class Nointernetview extends GetView<Nointernetcontroller> {
  const Nointernetview({super.key});

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final bool isTablet = screenSize.width >= 600;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFFFFFFFF),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colorstheam.white,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 45.w : 25.w,
                  vertical: 20.h,
                ),
                child: Column(
                  children: <Widget>[
                    const Spacer(flex: 2),
                    SvgPicture.asset("asset/svg/maliablacklogo.svg"),
                    const Spacer(),
                    Container(
                      height: isTablet ? 270 : 230.h,
                      width: isTablet ? 270 : 230.w,
                      decoration: BoxDecoration(
                        color: Colorstheam.clusterwhite,
                        shape: BoxShape.circle,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          Container(
                            height: 165.h,
                            width: 165.w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colorstheam.white,
                            ),
                          ),
                          Icon(
                            Icons.wifi_off_rounded,
                            size: isTablet ? 100 : 90.sp,
                            color: Colorstheam.nobelblack,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 42.h),
                    Text(
                      'CONNECTION ON\nPAUSE.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        height: 1.3,
                        letterSpacing: 1.5,
                        fontFamily: "Urbanist",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.nobelblack,
                        fontSize: isTablet ? 32 : 28.sp,
                      ),
                    ),
                    SizedBox(height: 15.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 15.w),
                      child: Text(
                        'It seems your internet connection has taken a little break. Check your connection and come back to explore.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          height: 1.7,
                          fontSize: 14.sp,
                          fontFamily: "DMSans",
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const Spacer(),
                    AnimatedButton(
                      onTap: () {
                        controller.checkInternetConnection();
                      },
                      child: Container(
                        width: double.infinity,
                        height: 54.h,
                        color: Colorstheam.nobelblack,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              'TRY AGAIN',
                              style: TextStyle(
                                fontSize: 13.sp,
                                letterSpacing: 2,
                                fontFamily: "DMSans",
                                fontWeight: FontWeight.w600,
                                color: Colorstheam.clusterwhite,
                              ),
                            ),
                            SizedBox(width: 05.w),
                            Icon(
                              size: 17.sp,
                              Icons.arrow_forward_rounded,
                              color: Colorstheam.clusterwhite,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 22.h),
                    Text(
                      'WE’LL BE HERE WHEN YOU’RE BACK.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.sp,
                        letterSpacing: 1.5,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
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
