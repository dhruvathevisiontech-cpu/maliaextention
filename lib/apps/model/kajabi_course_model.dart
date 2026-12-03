
class KajabiCourse {
  final String id;
  final String title;
  final String description;
  final String? thumbnailUrl;
  final List<String> moduleIds;
  final List<String> lessonIds;
  final List<String> offerIds;

  const KajabiCourse({
    required this.id,
    required this.title,
    required this.description,
    this.thumbnailUrl,
    this.moduleIds = const [],
    this.lessonIds = const [],
    this.offerIds = const [],
  });

  int get moduleCount => moduleIds.length;
  int get lessonCount => lessonIds.length;

  factory KajabiCourse.fromJson(Map<String, dynamic> json) {
    final attributes = Map<String, dynamic>.from(
      json['attributes'] ?? {},
    );

    final relationships = Map<String, dynamic>.from(
      json['relationships'] ?? {},
    );

    List<String> getRelationshipIds(String key) {
      final relationship = relationships[key];

      if (relationship is! Map) return [];

      final data = relationship['data'];

      if (data is! List) return [];

      return data
          .whereType<Map>()
          .map((item) => item['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
    }

    return KajabiCourse(
      id: json['id']?.toString() ?? '',
      title: attributes['title']?.toString() ?? 'Untitled Course',
      description: attributes['description']?.toString() ?? '',
      thumbnailUrl: attributes['thumbnail_url']?.toString(),
      moduleIds: getRelationshipIds('modules'),
      lessonIds: getRelationshipIds('lessons'),
      offerIds: getRelationshipIds('offers'),
    );
  }
}
