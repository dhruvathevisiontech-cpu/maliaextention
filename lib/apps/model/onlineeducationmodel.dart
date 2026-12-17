
class OnlineEducationCourse {
  final String id;
  final String title;
  final String handle;
  final String description;
  final String descriptionHtml;
  final String productType;
  final List<String> tags;
  final String? imageUrl;
  final String? imageAltText;
  final String price;
  final String currencyCode;
  final String? productUrl;

  // Linked Online Training Courses metaobject
  final String? courseMetaobjectId;
  final String? courseMetaobjectHandle;
  final String? courseMetaobjectType;
  final Map<String, dynamic> courseFields;

  OnlineEducationCourse({
    required this.id,
    required this.title,
    required this.handle,
    required this.description,
    required this.descriptionHtml,
    required this.productType,
    required this.tags,
    this.imageUrl,
    this.imageAltText,
    required this.price,
    required this.currencyCode,
    this.productUrl,
    this.courseMetaobjectId,
    this.courseMetaobjectHandle,
    this.courseMetaobjectType,
    this.courseFields = const {},
  });

  factory OnlineEducationCourse.fromJson(
      Map<String, dynamic> json,
      ) {
    final image = json['featuredImage'];
    final priceData = json['priceRange']?['minVariantPrice'];

    final metaobject =
    json['onlineTrainingCourse']?['reference'];

    final Map<String, dynamic> fields = {};

    if (metaobject is Map<String, dynamic>) {
      final fieldList = metaobject['fields'];

      if (fieldList is List) {
        for (final field in fieldList) {
          if (field is! Map<String, dynamic>) continue;

          final key = field['key']?.toString();

          if (key == null || key.isEmpty) continue;

          fields[key] = {
            'value': field['value'],
            'imageUrl': field['reference']?['image']?['url'],
            'imageAltText':
            field['reference']?['image']?['altText'],
          };
        }
      }
    }

    return OnlineEducationCourse(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      handle: json['handle']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      descriptionHtml: json['descriptionHtml']?.toString() ?? '',
      productType: json['productType']?.toString() ?? '',
      tags: (json['tags'] as List<dynamic>?)
          ?.map((tag) => tag.toString())
          .toList() ??
          [],
      imageUrl: image?['url']?.toString(),
      imageAltText: image?['altText']?.toString(),
      price: priceData?['amount']?.toString() ?? '0',
      currencyCode:
      priceData?['currencyCode']?.toString() ?? 'USD',
      productUrl: json['onlineStoreUrl']?.toString(),
      courseMetaobjectId: metaobject?['id']?.toString(),
      courseMetaobjectHandle:
      metaobject?['handle']?.toString(),
      courseMetaobjectType: metaobject?['type']?.toString(),
      courseFields: fields,
    );
  }
}
