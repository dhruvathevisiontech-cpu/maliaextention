
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:maliaextention/apps/model/kajabi_course_details_model.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycoursesdetails/controller/mycoursesdetailscontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';

class Mycoursedetailsview extends GetView<Mycoursesdetailscontroller> {
  const Mycoursedetailsview({super.key});

  static const Color _gold = Color(0xFFD5C19D);
  static const Color _background = Color(0xFFFAFAF9);
  static const Color _border = Color(0xFFEAE9E6);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: _buildAppBar(),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(
              color: _gold,
            ),
          );
        }

        if (controller.errorMessage.value.isNotEmpty) {
          return _buildError();
        }

        final course = controller.courseDetails.value;

        if (course == null) {
          return _buildEmpty();
        }

        return _buildCourseContent(course);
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
              padding: EdgeInsets.symmetric(
                horizontal: 11.w,
                vertical: 7.h,
              ),
              decoration: const BoxDecoration(
                color: Colorstheam.clusterwhite,
              ),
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

          // Return to the course list inside the Profile section.
          bottomNav.currentPage.value = PageType.mycourse;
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

  Widget _buildCourseContent(KajabiCourseDetails course) {
    return RefreshIndicator(
      color: _gold,
      onRefresh: controller.refreshCourseDetails,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 1000.w),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 18.w,
                vertical: 22.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCourseHeader(course),
                  SizedBox(height: 24.h),
                  _buildCourseStats(course),
                  SizedBox(height: 30.h),
                  _buildSectionHeading('Course Curriculum'),
                  SizedBox(height: 14.h),

                  if (course.modules.isEmpty &&
                      course.unassignedLessons.isEmpty)
                    _buildNoCurriculum()
                  else ...[
                    ...course.modules.asMap().entries.map((entry) {
                      return _buildModuleCard(
                        entry.value,
                        entry.key,
                      );
                    }),

                    if (course.unassignedLessons.isNotEmpty) ...[
                      SizedBox(height: 12.h),
                      _buildUnassignedLessons(
                        course.unassignedLessons,
                      ),
                    ],
                  ],

                  SizedBox(height: 35.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCourseHeader(KajabiCourseDetails course) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (course.thumbnailUrl != null &&
            course.thumbnailUrl!.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                course.thumbnailUrl!,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return _imagePlaceholder();
                },
              ),
            ),
          ),
          SizedBox(height: 20.h),
        ] else ...[
          _imagePlaceholder(),
          SizedBox(height: 20.h),
        ],

        Text(
          course.title,
          style: TextStyle(
            fontFamily: 'Urbanist',
            fontSize: 27.sp,
            fontWeight: FontWeight.w800,
            height: 1.15,
            color: Colorstheam.nobelblack,
          ),
        ),

        if (course.description.trim().isNotEmpty) ...[
          SizedBox(height: 10.h),
          Text(
            course.description,
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 13.sp,
              height: 1.6,
              color: Colors.black54,
            ),
          ),
        ],
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 190.h,
      decoration: BoxDecoration(
        color: const Color(0xFFF0EFEC),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Icon(
        Icons.school_outlined,
        size: 42.sp,
        color: Colors.black38,
      ),
    );
  }

  Widget _buildCourseStats(KajabiCourseDetails course) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 16.w,
        vertical: 18.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: _statItem(
              Icons.menu_book_outlined,
              '${course.moduleCount}',
              'Modules',
            ),
          ),
          Container(
            width: 1,
            height: 35.h,
            color: _border,
          ),
          Expanded(
            child: _statItem(
              Icons.play_lesson_outlined,
              '${course.lessonCount}',
              'Lessons',
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(
      IconData icon,
      String value,
      String label,
      ) {
    return Column(
      children: [
        Icon(
          icon,
          size: 20.sp,
          color: _gold,
        ),
        SizedBox(height: 6.h),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Urbanist',
            fontSize: 21.sp,
            fontWeight: FontWeight.w800,
            color: Colorstheam.nobelblack,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'DMSans',
            fontSize: 11.sp,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeading(String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Urbanist',
        fontSize: 21.sp,
        fontWeight: FontWeight.w800,
        color: Colorstheam.nobelblack,
      ),
    );
  }

  Widget _buildModuleCard(
      KajabiModule module,
      int index,
      ) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(Get.context!).copyWith(
            dividerColor: Colors.transparent,
          ),
          child: ExpansionTile(
            tilePadding: EdgeInsets.symmetric(
              horizontal: 15.w,
              vertical: 5.h,
            ),
            childrenPadding: EdgeInsets.fromLTRB(
              15.w,
              0,
              15.w,
              14.h,
            ),
            leading: Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F1E9),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Text(
                  '${index + 1}'.padLeft(2, '0'),
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ),
            ),
            title: Text(
              module.title,
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 15.sp,
                fontWeight: FontWeight.w800,
                color: Colorstheam.nobelblack,
              ),
            ),
            subtitle: Padding(
              padding: EdgeInsets.only(top: 4.h),
              child: Text(
                '${module.lessons.length} lessons',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 11.sp,
                  color: Colors.black54,
                ),
              ),
            ),
            children: [
              if (module.description.trim().isNotEmpty) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    module.description,
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 12.sp,
                      height: 1.5,
                      color: Colors.black54,
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
              ],
        
              if (module.lessons.isEmpty)
                _emptyLessons()
              else
                ...module.lessons.asMap().entries.map((entry) {
                  return _buildLessonTile(
                    entry.value,
                    entry.key,
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLessonTile(
      KajabiLesson lesson,
      int index,
      ) {
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAF9),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: _border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(8.r),
          onTap: () {
            HapticFeedback.lightImpact();

            final bottomNav =
            Get.find<Bottomnavigationcontroller>();

            bottomNav.openLesson(lesson);
          },
          child: Padding(
            padding: EdgeInsets.all(12.w),
            child: Row(
              children: [
                Icon(
                  Icons.play_circle_outline,
                  size: 22.sp,
                  color: Colorstheam.nobelblack,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: Colorstheam.nobelblack,
                        ),
                      ),
                      if (lesson.duration != null &&
                          lesson.duration!.isNotEmpty) ...[
                        SizedBox(height: 4.h),
                        Text(
                          '${lesson.duration} minutes',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 10.sp,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (lesson.status.isNotEmpty)
                  Text(
                    lesson.status,
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 10.sp,
                      color: Colors.black54,
                    ),
                  ),
                SizedBox(width: 5.w),
                Icon(
                  Icons.chevron_right,
                  size: 19.sp,
                  color: Colors.black45,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnassignedLessons(List<KajabiLesson> lessons) {
    return Container(
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Additional Lessons',
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 12.h),
          ...lessons.asMap().entries.map((entry) {
            return _buildLessonTile(
              entry.value,
              entry.key,
            );
          }),
        ],
      ),
    );
  }

  Widget _emptyLessons() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Text(
        'No lessons available in this module.',
        style: TextStyle(
          fontFamily: 'DMSans',
          fontSize: 12.sp,
          color: Colors.black54,
        ),
      ),
    );
  }

  Widget _buildNoCurriculum() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(22.w),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Column(
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: 35.sp,
            color: Colors.black38,
          ),
          SizedBox(height: 10.h),
          Text(
            'No curriculum available yet',
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 15.sp,
              fontWeight: FontWeight.w700,
              color: Colorstheam.nobelblack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 40.sp,
              color: Colors.black45,
            ),
            SizedBox(height: 14.h),
            Text(
              'Unable to load course',
              style: TextStyle(
                fontFamily: 'Urbanist',
                fontSize: 19.sp,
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
                fontSize: 12.sp,
                color: Colors.black54,
              ),
            ),
            SizedBox(height: 18.h),
            ElevatedButton(
              onPressed: controller.refreshCourseDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colorstheam.nobelblack,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Text(
        'Course details are not available.',
        style: TextStyle(
          fontFamily: 'DMSans',
          fontSize: 13.sp,
          color: Colors.black54,
        ),
      ),
    );
  }
}
