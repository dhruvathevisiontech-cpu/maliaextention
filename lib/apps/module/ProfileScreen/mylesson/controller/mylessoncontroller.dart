import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/model/kajabi_course_details_model.dart';

class Mylessoncontroller extends GetxController {
  Mylessoncontroller({required this.lesson});

  final KajabiLesson lesson;

  final RxString videoUrl = ''.obs;
  final RxList<String> videoUrls = <String>[].obs;
  final RxBool isVideoLoading = true.obs;
  final RxString videoError = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchTestVideoUrl();
  }

  Future<void> fetchTestVideoUrl() async {
    try {
      isVideoLoading.value = true;
      videoError.value = '';
      videoUrl.value = '';
      videoUrls.clear();

      final callable = FirebaseFunctions.instanceFor(
        region: 'us-central1',
      ).httpsCallable('getTestLessonVideoUrl');

      final result = await callable.call({'lessonId': lesson.id.toString()});

      final data = Map<String, dynamic>.from(result.data as Map);

      final rawVideoUrls = data['videoUrls'];

      if (rawVideoUrls is List) {
        videoUrls.assignAll(
          rawVideoUrls
              .map((url) => url.toString().trim())
              .where((url) => url.isNotEmpty),
        );
      }

      // Backward compatibility for lessons with a single video.
      if (videoUrls.isEmpty) {
        final singleUrl = data['videoUrl']?.toString().trim() ?? '';

        if (singleUrl.isNotEmpty) {
          videoUrls.add(singleUrl);
        }
      }

      if (videoUrls.isEmpty) {
        throw Exception('Firebase returned no video URLs.');
      }

      videoUrl.value = videoUrls.first;

      debugPrint('Lesson video URLs received: ${videoUrls.length}');
    } on FirebaseFunctionsException catch (error) {
      videoError.value = error.message ?? 'Unable to load the video.';
      debugPrint(
        'Firebase video function error: ${error.code} - ${error.message}',
      );
    } catch (error) {
      videoError.value = 'Unable to load the video. Please try again.';
      debugPrint('Video URL error: $error');
    } finally {
      isVideoLoading.value = false;
    }
  }
}
