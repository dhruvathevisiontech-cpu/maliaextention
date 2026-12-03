import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:maliaextention/apps/model/kajabi_course_details_model.dart';
import 'package:maliaextention/apps/model/kajabi_course_model.dart';

class KajabiCourseService {
  final FirebaseFunctions _functions =
  FirebaseFunctions.instanceFor(region: 'us-central1');

  Future<List<KajabiCourse>> fetchCourses() async {
    try {
      final callable = _functions.httpsCallable(
        'getKajabiCourses',
        options: HttpsCallableOptions(
          timeout: const Duration(seconds: 60),
        ),
      );

      final result = await callable.call();

      final response = Map<String, dynamic>.from(
        result.data as Map,
      );

      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Unable to fetch Kajabi courses.',
        );
      }

      final List<dynamic> courseData =
          response['courses'] as List? ?? [];

      final courses = courseData
          .whereType<Map>()
          .map(
            (course) => KajabiCourse.fromJson(
          Map<String, dynamic>.from(course),
        ),
      )
          .where((course) => course.id.isNotEmpty)
          .toList();

      return courses;
    } on FirebaseFunctionsException catch (e) {
      throw Exception(
        'Kajabi service error: ${e.message ?? e.code}',
      );
    } catch (e) {
      throw Exception('Unable to load Kajabi courses: $e');
    }
  }

  Future<KajabiCourseDetails> fetchCourseDetails(
      String courseId,
      ) async {
    try {
      final callable = _functions.httpsCallable(
        'getKajabiCourseDetails',
        options: HttpsCallableOptions(
          timeout: const Duration(seconds: 60),
        ),
      );

      final result = await callable.call({
        'courseId': courseId,
      });

      final response = Map<String, dynamic>.from(
        result.data as Map,
      );

      if (response['success'] != true) {
        throw Exception(
          response['message'] ??
              'Unable to fetch course details.',
        );
      }

      debugPrint(
        '========== KAJABI DETAILS RESPONSE ==========',
      );

      debugPrint(
        'RESOURCE TYPES: ${response['resourceTypes']}',
      );

      final included = response['included'] as List? ?? [];

      debugPrint(
        'TOTAL INCLUDED RESOURCES: ${included.length}',
      );

      for (final item in included) {
        if (item is! Map) continue;

        final resource =
        Map<String, dynamic>.from(item);

        debugPrint(
          'RESOURCE TYPE: ${resource['type']}',
        );

        debugPrint(
          'RESOURCE ID: ${resource['id']}',
        );

        debugPrint(
          'RESOURCE ATTRIBUTES: ${resource['attributes']}',
        );
      }

      debugPrint(
        '=============================================',
      );

      return KajabiCourseDetails.fromResponse(
        response,
      );

    } on FirebaseFunctionsException catch (e) {
      throw Exception(
        'Kajabi details error: ${e.message ?? e.code}',
      );
    } catch (e) {
      throw Exception(
        'Unable to load course details: $e',
      );
    }
  }

}
