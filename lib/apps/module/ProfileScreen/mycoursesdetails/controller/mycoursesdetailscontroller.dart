import 'package:get/get.dart';
import 'package:maliaextention/apps/model/kajabi_course_details_model.dart';
import 'package:maliaextention/apps/module/ProfileScreen/kajabi_course_service.dart';

class Mycoursesdetailscontroller extends GetxController {
  Mycoursesdetailscontroller({
    required this.courseId,
  });

  final String courseId;

  final KajabiCourseService _courseService = KajabiCourseService();

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;

  final Rxn<KajabiCourseDetails> courseDetails =
  Rxn<KajabiCourseDetails>();

  @override
  void onInit() {
    super.onInit();
    fetchCourseDetails();
  }

  Future<void> fetchCourseDetails() async {
    if (courseId.isEmpty) {
      errorMessage.value = 'Course ID is missing.';
      isLoading.value = false;
      return;
    }

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final details = await _courseService.fetchCourseDetails(courseId);

      courseDetails.value = details;
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshCourseDetails() async {
    await fetchCourseDetails();
  }
}