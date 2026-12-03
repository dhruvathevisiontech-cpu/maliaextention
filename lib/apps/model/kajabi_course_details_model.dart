
class KajabiCourseDetails {
  final String id;
  final String title;
  final String description;
  final String? thumbnailUrl;
  final List<KajabiModule> modules;
  final List<KajabiLesson> unassignedLessons;

  const KajabiCourseDetails({
    required this.id,
    required this.title,
    required this.description,
    this.thumbnailUrl,
    this.modules = const [],
    this.unassignedLessons = const [],
  });

  int get moduleCount => modules.length;

  int get lessonCount => modules.fold<int>(
    unassignedLessons.length,
        (total, module) => total + module.lessons.length,
  );

  factory KajabiCourseDetails.fromResponse(
      Map<String, dynamic> response,
      ) {
    final course = Map<String, dynamic>.from(
      response['course'] as Map? ?? {},
    );

    final attributes = Map<String, dynamic>.from(
      course['attributes'] as Map? ?? {},
    );

    final included = (response['included'] as List? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final includedByKey = <String, Map<String, dynamic>>{};

    for (final item in included) {
      final id = item['id']?.toString() ?? '';
      final type = item['type']?.toString() ?? '';

      if (id.isNotEmpty && type.isNotEmpty) {
        includedByKey['$type:$id'] = item;
      }
    }

    final resolvedLessonById = <String, Map<String, dynamic>>{};

    for (final item in (response['resolvedLessons'] as List? ?? [])) {
      if (item is! Map) continue;

      final lesson = Map<String, dynamic>.from(item);
      final id = lesson['id']?.toString() ?? '';

      if (id.isNotEmpty) {
        resolvedLessonById[id] = lesson;
      }
    }

    List<String> relationshipIds(
        Map<String, dynamic> resource,
        String key,
        ) {
      final relationships = Map<String, dynamic>.from(
        resource['relationships'] as Map? ?? {},
      );

      final relationship = relationships[key];

      if (relationship is! Map) return [];

      final data = relationship['data'];

      if (data is List) {
        return data
            .whereType<Map>()
            .map((item) => item['id']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toList();
      }

      if (data is Map) {
        final id = data['id']?.toString() ?? '';
        return id.isEmpty ? [] : [id];
      }

      return [];
    }

    Map<String, dynamic>? findResource(
        String id,
        List<String> possibleTypes,
        ) {
      for (final type in possibleTypes) {
        final item = includedByKey['$type:$id'];
        if (item != null) return item;
      }

      return null;
    }

    KajabiLesson parseLesson(Map<String, dynamic> resource) {
      final lessonId = resource['id']?.toString() ?? '';
      final mediaIds = relationshipIds(resource, 'media');

      Map<String, dynamic>? mediaResource;

      if (mediaIds.isNotEmpty) {
        mediaResource = findResource(mediaIds.first, ['media']);
      }

      return KajabiLesson.fromJson(
        resource,
        mediaResource: mediaResource,
        resolvedLesson: resolvedLessonById[lessonId],
      );
    }

    // Get course modules.
    final courseModuleIds = relationshipIds(course, 'modules');

    final moduleResources = <Map<String, dynamic>>[];

    for (final id in courseModuleIds) {
      final module = findResource(id, ['modules', 'module']);

      if (module != null) {
        moduleResources.add(module);
      }
    }

    // Fallback if course relationship does not list modules.
    if (moduleResources.isEmpty) {
      moduleResources.addAll(
        included.where(
              (item) =>
          item['type'] == 'modules' ||
              item['type'] == 'module',
        ),
      );
    }

    // Collect lesson resources.
    final allLessonResources = <String, Map<String, dynamic>>{};

    for (final item in included) {
      final type = item['type']?.toString() ?? '';
      final id = item['id']?.toString() ?? '';

      if ((type == 'lessons' || type == 'lesson') &&
          id.isNotEmpty) {
        allLessonResources[id] = item;
      }
    }

    // Fallback: use resolved lessons if missing from included.
    for (final entry in resolvedLessonById.entries) {
      allLessonResources.putIfAbsent(
        entry.key,
            () => entry.value,
      );
    }

    final modules = <KajabiModule>[];
    final assignedLessonIds = <String>{};

    for (final module in moduleResources) {
      final moduleId = module['id']?.toString() ?? '';

      final moduleAttributes = Map<String, dynamic>.from(
        module['attributes'] as Map? ?? {},
      );

      final moduleLessonIds = relationshipIds(
        module,
        'lessons',
      );

      final lessons = <KajabiLesson>[];

      for (final lessonId in moduleLessonIds) {
        final lesson = allLessonResources[lessonId];

        if (lesson != null) {
          lessons.add(parseLesson(lesson));
          assignedLessonIds.add(lessonId);
        }
      }

      // Fallback: use each lesson's module relationship.
      if (lessons.isEmpty && moduleId.isNotEmpty) {
        for (final entry in allLessonResources.entries) {
          final lessonModuleIds = relationshipIds(
            entry.value,
            'module',
          );

          if (lessonModuleIds.contains(moduleId)) {
            lessons.add(parseLesson(entry.value));
            assignedLessonIds.add(entry.key);
          }
        }
      }

      lessons.sort(
            (a, b) => a.position.compareTo(b.position),
      );

      modules.add(
        KajabiModule(
          id: moduleId,
          title: moduleAttributes['title']?.toString() ??
              'Untitled Module',
          description:
          moduleAttributes['description']?.toString() ?? '',
          position: _toInt(moduleAttributes['position']),
          posterImageUrl:
          moduleAttributes['poster_image_url']?.toString(),
          lessons: lessons,
        ),
      );
    }

    modules.sort(
          (a, b) => a.position.compareTo(b.position),
    );

    final unassignedLessons = allLessonResources.entries
        .where((entry) => !assignedLessonIds.contains(entry.key))
        .map((entry) => parseLesson(entry.value))
        .toList()
      ..sort(
            (a, b) => a.position.compareTo(b.position),
      );

    return KajabiCourseDetails(
      id: course['id']?.toString() ?? '',
      title: attributes['title']?.toString() ?? 'Untitled Course',
      description: attributes['description']?.toString() ?? '',
      thumbnailUrl: attributes['thumbnail_url']?.toString(),
      modules: modules,
      unassignedLessons: unassignedLessons,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class KajabiModule {
  final String id;
  final String title;
  final String description;
  final int position;
  final String? posterImageUrl;
  final List<KajabiLesson> lessons;

  const KajabiModule({
    required this.id,
    required this.title,
    required this.description,
    required this.position,
    this.posterImageUrl,
    this.lessons = const [],
  });
}

class KajabiLesson {
  final String id;
  final String title;
  final String description;
  final int position;
  final String status;
  final String publishingOption;
  final String? duration;
  final String? mediaUrl;
  final String? mediaId;
  final String? mediaType;

  // Original API data, preserved for displaying additional fields.
  final Map<String, dynamic> lessonAttributes;
  final Map<String, dynamic> lessonRelationships;
  final Map<String, dynamic> mediaAttributes;
  final Map<String, dynamic> rawData;

  const KajabiLesson({
    required this.id,
    required this.title,
    required this.description,
    required this.position,
    required this.status,
    this.publishingOption = '',
    this.duration,
    this.mediaUrl,
    this.mediaId,
    this.mediaType,
    this.lessonAttributes = const {},
    this.lessonRelationships = const {},
    this.mediaAttributes = const {},
    this.rawData = const {},
  });

  factory KajabiLesson.fromJson(
      Map<String, dynamic> json, {
        Map<String, dynamic>? mediaResource,
        Map<String, dynamic>? resolvedLesson,
      }) {
    final attributes = Map<String, dynamic>.from(
      json['attributes'] as Map? ?? {},
    );

    final relationships = Map<String, dynamic>.from(
      json['relationships'] as Map? ?? {},
    );

    final mediaAttributes = Map<String, dynamic>.from(
      mediaResource?['attributes'] as Map? ?? {},
    );

    final resolvedAttributes = Map<String, dynamic>.from(
      resolvedLesson?['attributes'] as Map? ?? {},
    );

    final mediaRelationship = relationships['media'];
    final mediaRelationshipData =
    mediaRelationship is Map ? mediaRelationship['data'] : null;

    final mediaId = mediaRelationshipData is Map
        ? mediaRelationshipData['id']?.toString()
        : null;

    final durationValue =
        json['durationInMinutes'] ??
            resolvedLesson?['durationInMinutes'] ??
            mediaAttributes['duration_in_minutes'] ??
            attributes['duration_in_minutes'] ??
            resolvedAttributes['duration_in_minutes'];

    final mediaUrlValue =
        mediaAttributes['media_url'] ??
            mediaAttributes['video_url'] ??
            mediaAttributes['url'] ??
            attributes['media_url'] ??
            attributes['video_url'];

    return KajabiLesson(
      id: json['id']?.toString() ?? '',
      title: attributes['title']?.toString() ??
          'Untitled Lesson',
      description:
      attributes['description']?.toString() ?? '',
      position: _toInt(attributes['position']),
      status: attributes['status']?.toString() ?? '',
      publishingOption:
      attributes['publishing_option']?.toString() ?? '',
      duration: durationValue?.toString(),
      mediaUrl: mediaUrlValue?.toString(),
      mediaId: mediaId,
      mediaType: mediaResource?['type']?.toString(),
      lessonAttributes: attributes,
      lessonRelationships: relationships,
      mediaAttributes: mediaAttributes,
      rawData: Map<String, dynamic>.from(json),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
