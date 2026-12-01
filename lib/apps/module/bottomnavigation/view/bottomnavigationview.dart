import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';

class Bottomnavigationview extends GetView<Bottomnavigationcontroller> {
  const Bottomnavigationview({super.key});
  @override
  Widget build(BuildContext context) {
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? result) {
        },
        child: Scaffold(
          backgroundColor: Colorstheam.white,

          body: Obx(() {
            NavigationDebug.log(
              'IndexedStack BUILD START | index=${controller.selectedIndex.value}',
            );

            final stopwatch = Stopwatch()..start();

            final pages = [
              controller.visitedTabs.contains(0)
                  ? controller.currentHomePage
                  : const SizedBox.shrink(),

              controller.visitedTabs.contains(1)
                  ? controller.currentCollectionPage
                  : const SizedBox.shrink(),

              controller.visitedTabs.contains(2)
                  ? controller.currentWishlist
                  : const SizedBox.shrink(),

              controller.visitedTabs.contains(3)
                  ? controller.currentEducationPage
                  : const SizedBox.shrink(),

              controller.visitedTabs.contains(4)
                  ? controller.currentPofile
                  : const SizedBox.shrink(),
            ];

            NavigationDebug.log(
              'IndexedStack CHILDREN CREATED | ${stopwatch.elapsedMilliseconds}ms',
            );

            return IndexedStack(
              index: controller.selectedIndex.value,
              children: pages,
            );
          }),

          bottomNavigationBar: Obx(() {
            return Container(
              height: 72.h,
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              color: Colorstheam.nobelblack,
              child: Row(
                children: <Widget>[
                  _navItem(
                    "asset/svg/bottomnavigation/home.svg",
                    "Home",
                    0,
                  ),
                  _navItem(
                    "asset/svg/bottomnavigation/collection.svg",
                    "Collection",
                    1,
                  ),
                  _navItem(
                    "asset/svg/bottomnavigation/wishlist.svg",
                    "Wishlist",
                    2,
                  ),
                  _navItem(
                    "asset/svg/bottomnavigation/education.svg",
                    "Education",
                    3,
                  ),
                  _navItem(
                    "asset/svg/bottomnavigation/profile.svg",
                    "Profile",
                    4,
                  ),
                ],
              ),
            );
          }),
        )
    );
  }
  Widget _navItem(
      String iconPath,
      String label,
      int index,
      ) {
    final bool isSelected = controller.selectedIndex.value == index;
    return Expanded(
      child: GestureDetector(

        onTap: () {
          NavigationDebug.log('TAP START | $label');

          HapticFeedback.lightImpact();

          final stopwatch = Stopwatch()..start();

          controller.changeIndex(index);

          NavigationDebug.log(
            'TAP END | $label | ${stopwatch.elapsedMilliseconds}ms',
          );
        },

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          height: 72.h,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              AnimatedScale(
                scale: isSelected ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 250),
                child: SvgPicture.asset(
                  iconPath,
                  height: 21.h,
                  width: 21.w,
                  color: isSelected
                      ? Colorstheam.clusterwhite
                      : Colorstheam.clusterwhite.withValues(
                    alpha: 0.45,
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                child: isSelected
                    ? Column(
                  children: <Widget>[
                    SizedBox(height: 3.h),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontFamily: "Urbanist",
                        fontWeight: FontWeight.w600,
                        color: Colorstheam.clusterwhite,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    AnimatedContainer(
                      duration: const Duration(
                        milliseconds: 250,
                      ),
                      width: 18.w,
                      height: 2.h,
                      decoration: BoxDecoration(
                        color: Colorstheam.clusterwhite,
                      ),
                    ),
                  ],
                )
                    : const SizedBox(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class NavigationService {
  static int? redirectTabIndex;
  static PageType? redirectPage;
}