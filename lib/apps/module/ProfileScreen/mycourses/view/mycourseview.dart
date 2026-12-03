import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maliaextention/apps/model/kajabi_course_model.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycourses/controller/mycoursecontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycoursesdetails/controller/mycoursesdetailscontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycoursesdetails/view/mycoursedetailsview.dart';
class Mycourseview extends GetView<Mycoursecontroller> {
  const Mycourseview({super.key});
  static const Color _gold = Color(0xFFD5C19D);
  static const Color _background = Color(0xFFFAFAF9);
  static const Color _border = Color(0xFFEAE9E6);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: _buildAppBar(),
      body: Obx(() {
        if (controller.isLoading.value && controller.courses.isEmpty) {
          return _loadingView();
        }
        if (controller.hasError.value && controller.courses.isEmpty) {
          return _errorView();
        }
        if (controller.courses.isEmpty) {
          return _emptyView();
        }
        return RefreshIndicator(
          color: Colorstheam.nobelblack,
          backgroundColor: Colorstheam.white,
          onRefresh: controller.refreshCourses,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final int crossAxisCount = width >= 1050 ? 3 : width >= 650 ? 2 : 1;
              final double horizontalPadding = width >= 900 ? 32.w : 18.w;
              final double cardHeight = crossAxisCount == 1 ? 410.h : 430.h;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(horizontalPadding, 22.h, horizontalPadding, 35.h),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1150),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _heroSection(),
                          SizedBox(height: 34.h),
                          _sectionHeading(controller.courses.length),
                          SizedBox(height: 18.h),
                          if (controller.hasError.value)_refreshErrorBanner(),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: controller.courses.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 18.w,
                              mainAxisSpacing: 20.h,
                              mainAxisExtent: cardHeight,
                            ),
                            itemBuilder: (context, index) {
                              return _courseCard(
                                controller.courses[index],
                                index,
                              );
                            },
                          ),
                          SizedBox(height: 28.h),
                          _educationFooter(),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      }),
    );
  }
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: _background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64.h,
      titleSpacing: 0,
      title: Padding(
        padding: EdgeInsets.symmetric(horizontal: 18.w),
        child: Row(
          children: [
            _backButton(),
            SizedBox(width: 14.w),
            Text(
              'My Courses',
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 21.sp,
                fontWeight: FontWeight.w800,
                color: Colorstheam.nobelblack,
                letterSpacing: -0.4,
              ),
            ),
            const Spacer(),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
              decoration: BoxDecoration(color: Colorstheam.clusterwhite,),
              child: Row(
                children: [
                  Icon(
                    Icons.school_outlined,
                    size: 14.sp,
                    color: Colorstheam.nobelblack,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    'EDUCATION',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(1.h),
        child: Container(
          height: 1.h,
          color: _border,
        ),
      ),
    );
  }
  Widget _backButton() {
    return Material(
      color: Colorstheam.nobelblack,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.lightImpact();
          final bottomNav = Get.find<Bottomnavigationcontroller>();
          bottomNav.selectedIndex.value = 0;
          bottomNav.currentPage.value = PageType.home;
        },
        child: SizedBox(
          width: 37.w,
          height: 37.w,
          child: Center(
            child: SvgPicture.asset(
              'asset/svg/arrowleft.svg',
              width: 12.w,
              height: 12.w,
            ),
          ),
        ),
      ),
    );
  }
  Widget _heroSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(25.w, 25.h, 25.w, 24.h,),
      decoration: BoxDecoration(
        color: Colorstheam.nobelblack,
        border: Border.all(
          color: Colorstheam.nobelblack,
          width: 0.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 23.w,
                height: 1.2.h,
                color: _gold,
              ),
              SizedBox(width: 9.w),
              Text(
                'MALIÁ EDUCATION',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  color: _gold,
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          SizedBox(height: 22.h),
          Text(
            'Your next level\nstarts here.',
            style: TextStyle(
              fontFamily: 'Urbanist',
              color: Colorstheam.white,
              fontSize: 36.sp,
              height: 1.08,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          SizedBox(height: 13.h),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 430.w),
            child: Text(
              'Discover professional education designed to elevate your artistry, refine your technique and build your confidence.',
              style: TextStyle(
                fontFamily: 'DMSans',
                color: const Color(0xFFBDBDBD),
                fontSize: 12.sp,
                height: 1.65,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          SizedBox(height: 25.h),
          Container(
            height: 1,
            color: const Color(0xFF383838),
          ),
          SizedBox(height: 19.h),
          Row(
            children: [
              _heroStat(
                controller.courses.length.toString().padLeft(2, '0'),
                'COURSES',
              ),
              _statDivider(),
              _heroStat(
                controller.totalModules.toString(),
                'MODULES',
              ),
              _statDivider(),
              _heroStat(
                controller.totalLessons.toString(),
                'LESSONS',
              ),
            ],
          ),
        ],
      ),
    );
  }
  Widget _heroStat(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 25.sp,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 8.5.sp,
              letterSpacing: 1.1,
              color: const Color(0xFFAAAAAA),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
  Widget _statDivider() {
    return Container(
      width: 1,
      height: 36.h,
      margin: EdgeInsets.symmetric(horizontal: 13.w),
      color: const Color(0xFF444444),
    );
  }
  Widget _sectionHeading(int count) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR LEARNING SPACE',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.7,
                  color: Colorstheam.grey,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Explore your courses',
                style: TextStyle(
                  fontFamily: 'Urbanist',
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: Colorstheam.nobelblack,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h,),
          decoration: BoxDecoration(color: const Color(0xFFF0EEE9),),
          child: Text(
            '$count ${count == 1 ? 'COURSE' : 'COURSES'}',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 9.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: Colorstheam.nobelblack,
            ),
          ),
        ),
      ],
    );
  }
  Widget _courseCard(KajabiCourse course, int index) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        final bottomNav = Get.find<Bottomnavigationcontroller>();
        bottomNav.openCourseDetails(course.id);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: _border,
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colorstheam.nobelblack.withOpacity(0.035),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 190.h,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _courseImage(course),
                  Positioned(
                    left: 13.w,
                    top: 13.h,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h,),
                      decoration: BoxDecoration(color: Colorstheam.nobelblack.withOpacity(0.83)),
                      child: Text(
                        'COURSE ${('${index + 1}').padLeft(2, '0')}',
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          color: Colors.white,
                          fontSize: 8.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 13.w,
                    top: 13.h,
                    child: Container(
                      padding: EdgeInsets.all(7.w),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.94),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        size: 17.sp,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 45.h,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.25),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(15.w, 15.h, 15.w, 13.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Urbanist',
                        fontSize: 18.sp,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Expanded(
                      child: Text(
                        course.description.isNotEmpty ? course.description : 'Explore this professional education course from Maliá Extensions.',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 10.5.sp,
                          height: 1.5,
                          color: const Color(0xFF777777),
                        ),
                      ),
                    ),
                    SizedBox(height: 11.h),
                    Container(
                      height: 1,
                      color: _border,
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Expanded(
                          child: _courseMeta(
                            Icons.menu_book_outlined,
                            '${course.moduleCount} Modules',
                          ),
                        ),
                        Expanded(
                          child: _courseMeta(
                            Icons.play_circle_outline_rounded,
                            '${course.lessonCount} Lessons',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _courseImage(KajabiCourse course) {
    final imageUrl = course.thumbnailUrl;
    if (imageUrl == null || imageUrl.trim().isEmpty) {
      return _courseImageFallback();
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: const Color(0xFFF0EEE9),
          alignment: Alignment.center,
          child: SizedBox(
            width: 23.w,
            height: 23.w,
            child: CircularProgressIndicator(
              strokeWidth: 1.7,
              color: Colorstheam.nobelblack,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return _courseImageFallback();
      },
    );
  }
  Widget _courseImageFallback() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFECE8E0),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 40.sp,
              color: const Color(0xFF898176),
            ),
            SizedBox(height: 9.h),
            Text(
              'MALIÁ EDUCATION',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 9.sp,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF77716A),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _courseMeta(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14.sp,
          color: const Color(0xFF777777),
        ),
        SizedBox(width: 5.w),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 9.5.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF666666),
            ),
          ),
        ),
      ],
    );
  }
  Widget _educationFooter() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 17.w, vertical: 17.h,),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EEE9),
        border: Border.all(
          color: const Color(0xFFE8E5DF),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration:  BoxDecoration(
              color: Colorstheam.nobelblack,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_awesome_outlined,
              color: _gold,
              size: 19.sp,
            ),
          ),
          SizedBox(width: 13.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keep growing your artistry.',
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: Colorstheam.nobelblack,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  'Keep learning. Keep creating. Keep elevating.',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 10.sp,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF777777),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _loadingView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 27.w,
            height: 27.w,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 17.h),
          Text(
            'Preparing your education library...',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 12.sp,
              color: Colorstheam.grey,
            ),
          ),
        ],
      ),
    );
  }
  Widget _errorView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 30.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _stateIcon(Icons.cloud_off_outlined),
            SizedBox(height: 17.h),
            Text(
              'Unable to load courses',
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 22.sp,
                fontWeight: FontWeight.w800,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              controller.errorMessage.value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 11.sp,
                height: 1.6,
                color: Colorstheam.grey,
              ),
            ),
            SizedBox(height: 22.h),
            _retryButton(),
          ],
        ),
      ),
    );
  }
  Widget _emptyView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 30.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _stateIcon(Icons.menu_book_outlined),
            SizedBox(height: 17.h),
            Text(
              'Your library is waiting',
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 22.sp,
                fontWeight: FontWeight.w800,
                color: Colorstheam.nobelblack,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Your education library is currently empty. Refresh to check for available courses.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 11.sp,
                height: 1.6,
                color: Colorstheam.grey,
              ),
            ),
            SizedBox(height: 22.h),
            _retryButton(),
          ],
        ),
      ),
    );
  }
  Widget _stateIcon(IconData icon) {
    return Container(
      width: 75.w,
      height: 75.w,
      decoration: const BoxDecoration(
        color: Color(0xFFF0EEE9),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 34.sp,
        color: const Color(0xFF77716A),
      ),
    );
  }
  Widget _retryButton() {
    return ElevatedButton(
      onPressed: controller.refreshCourses,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colorstheam.nobelblack,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: 27.w,
          vertical: 14.h,
        ),
      ),
      child: Text(
        'TRY AGAIN',
        style: TextStyle(
          fontFamily: 'DMSans',
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    );
  }
  Widget _refreshErrorBanner() {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(13.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7EA),
        border: Border.all(
          color: const Color(0xFFEEDFC4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: Color(0xFF8A5A16),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Could not refresh courses. Showing your previously loaded courses.',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 10.sp,
                height: 1.45,
                color: const Color(0xFF76521F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}