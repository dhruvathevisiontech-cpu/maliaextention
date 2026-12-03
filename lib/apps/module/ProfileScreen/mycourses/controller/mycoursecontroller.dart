
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/model/kajabi_course_model.dart';
import 'package:maliaextention/apps/module/ProfileScreen/kajabi_course_service.dart';

class Mycoursecontroller extends GetxController {
  final KajabiCourseService _courseService = KajabiCourseService();

  final RxList<KajabiCourse> courses = <KajabiCourse>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchCourses();
  }

  Future<void> fetchCourses({bool showLoader = true}) async {
    if (isLoading.value) {
      debugPrint('KAJABI: Fetch already in progress.');
      return;
    }

    if (showLoader) {
      isLoading.value = true;
    }

    hasError.value = false;
    errorMessage.value = '';

    debugPrint('========== KAJABI COURSE FETCH START ==========');

    try {
      final result = await _courseService.fetchCourses();

      debugPrint('KAJABI: TOTAL COURSES RECEIVED: ${result.length}');

      for (int i = 0; i < result.length; i++) {
        final course = result[i];

        debugPrint('--------------------------------');
        debugPrint('COURSE ${i + 1}');
        debugPrint('ID: ${course.id}');
        debugPrint('TITLE: ${course.title}');
        debugPrint('MODULES: ${course.moduleCount}');
        debugPrint('LESSONS: ${course.lessonCount}');
        debugPrint('THUMBNAIL: ${course.thumbnailUrl}');
      }

      const expectedCourseId = '2149589049';

      final missingCourseFound = result.any(
            (course) => course.id == expectedCourseId,
      );

      debugPrint(
        'FIFTH COURSE (2149589049) RECEIVED: $missingCourseFound',
      );

      courses.assignAll(result);

      debugPrint('KAJABI: OBSERVABLE COURSE COUNT: ${courses.length}');
    } catch (e, stackTrace) {
      hasError.value = true;
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');

      debugPrint('KAJABI FETCH ERROR: $e');
      debugPrint('KAJABI STACK TRACE: $stackTrace');
    } finally {
      isLoading.value = false;

      debugPrint('========== KAJABI COURSE FETCH END ==========');
    }
  }

  Future<void> refreshCourses() async {
    await fetchCourses();
  }

  int get totalModules =>
      courses.fold(0, (total, course) => total + course.moduleCount);

  int get totalLessons =>
      courses.fold(0, (total, course) => total + course.lessonCount);
}
