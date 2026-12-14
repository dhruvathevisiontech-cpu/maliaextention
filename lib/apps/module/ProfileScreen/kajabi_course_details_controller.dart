import 'package:get/get.dart';
import 'package:maliaextention/apps/model/kajabi_course_details_model.dart';
import 'package:maliaextention/apps/module/ProfileScreen/kajabi_course_service.dart';

class KajabiCourseDetailsController extends GetxController {
  KajabiCourseDetailsController({required this.courseId});
  final String courseId;
  final KajabiCourseService _courseService = KajabiCourseService();
  final Rxn<KajabiCourseDetails> course = Rxn<KajabiCourseDetails>();
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;
  @override
  void onInit() {
    super.onInit();
    fetchCourseDetails();
  }
  Future<void> fetchCourseDetails() async {
    if (isLoading.value) return;
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';
    try {
      final result = await _courseService.fetchCourseDetails(courseId);
      course.value = result;
    } catch (e, stackTrace) {
      hasError.value = true;
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }
  Future<void> retry() async {
    await fetchCourseDetails();
  }
}