import 'dart:convert';

import 'package:get/get.dart';
import 'package:maliaextention/apps/model/onlineeducationmodel.dart';

class Onlinetrainingviewclasscontroller extends GetxController {
  final Rxn<OnlineEducationCourse> selectedCourse =
  Rxn<OnlineEducationCourse>();

  final RxBool isWishlisted = false.obs;
  final RxInt selectedAction = 0.obs;
  final RxBool isExpanded = false.obs;

  void setCourse(OnlineEducationCourse course) {
    selectedCourse.value = course;
    isWishlisted.value = false;
    isExpanded.value = false;
    selectedAction.value = 0;

    print('[ONLINE DETAIL] Selected course: ${course.title}');
  }

  OnlineEducationCourse? get course => selectedCourse.value;

  String getCourseValue(String key) {
    return course?.courseFields[key]?['value']?.toString() ?? '';
  }

  String getCourseImage(String key) {
    return course?.courseFields[key]?['imageUrl']?.toString() ?? '';
  }

  String get courseTitle {
    final title = getCourseValue('course_title');
    return title.isNotEmpty ? title : course?.title ?? '';
  }

  String get courseShortInfo => getCourseValue('course_short_info');

  String get courseDescriptionTitle =>
      getCourseValue('course_description_title');

  String get courseMainImage => getCourseImage('course_image');

  String get courseDetailsImage => getCourseImage('course_details_image');

  /// Converts Shopify Rich Text JSON into readable paragraphs.
  List<String> get courseDescriptionParagraphs {
    final rawValue = getCourseValue('course_description');

    if (rawValue.trim().isEmpty) return [];

    try {
      final decoded = jsonDecode(rawValue);

      if (decoded is! Map<String, dynamic>) {
        return [rawValue];
      }

      final children = decoded['children'];

      if (children is! List) {
        return [_extractRichText(decoded)].where((e) => e.isNotEmpty).toList();
      }

      final paragraphs = <String>[];

      for (final node in children) {
        if (node is Map) {
          final paragraph = _extractRichText(node);
          if (paragraph.trim().isNotEmpty) {
            paragraphs.add(paragraph.trim());
          }
        }
      }

      return paragraphs;
    } catch (_) {
      // If Shopify returns plain text instead of JSON.
      return [rawValue];
    }
  }

  String _extractRichText(dynamic node) {
    if (node is! Map) return '';

    if (node['type'] == 'text') {
      return node['value']?.toString() ?? '';
    }

    final children = node['children'];

    if (children is List) {
      return children.map(_extractRichText).join();
    }

    return '';
  }

  void toggleWishlist() {
    isWishlisted.value = !isWishlisted.value;
  }

  void toggleExpanded() {
    isExpanded.value = !isExpanded.value;
  }
}