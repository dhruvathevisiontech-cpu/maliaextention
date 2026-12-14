import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';

class Collectioncontroller extends GetxController {
  final RxInt selectedCollection = (-1).obs;

  final RxList<Map<String, dynamic>> collections = <Map<String, dynamic>>[].obs;

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchCollections();
  }

  Future<void> fetchCollections() async {
    final stopwatch = Stopwatch()..start();

    try {
      isLoading.value = true;
      errorMessage.value = '';

      // IMPORTANT: displayName has been removed.
      const String query = r'''
        query GetCollectionMetaobjects {
          metaobjects(type: "collection", first: 50) {
            nodes {
              id
              handle
              fields {
                key
                value

                reference {
                  ... on Collection {
                    id
                    title
                    handle
                  }

                  ... on Product {
                    id
                    title
                    handle
                  }

                  ... on MediaImage {
                    image {
                      url
                      altText
                      width
                      height
                    }
                  }

                  ... on GenericFile {
                    url
                  }
                }

                references(first: 50) {
                  nodes {
                    ... on Collection {
                      id
                      title
                      handle
                    }
                  }
                }
              }
            }
          }
        }
      ''';

      debugPrint('[COLLECTION] Starting metaobject request.');

      debugPrint(
        '[COLLECTION] Query contains displayName: '
        '${query.contains('displayName')}',
      );

      final data = await ShopifyCollectionService.query(query);

      final metaobjectsData = data['metaobjects'];

      if (metaobjectsData == null) {
        throw Exception(
          'Shopify did not return collection metaobjects. '
          'Check Storefront API access.',
        );
      }

      final List nodes = metaobjectsData['nodes'] as List? ?? [];

      debugPrint('[COLLECTION] Shopify returned ${nodes.length} metaobjects.');

      final List<Map<String, dynamic>> result = [];

      for (final item in nodes) {
        final node = Map<String, dynamic>.from(item as Map);

        final List fields = node['fields'] as List? ?? [];

        Map<String, dynamic> getField(String key) {
          for (final field in fields) {
            final fieldMap = Map<String, dynamic>.from(field as Map);

            if (fieldMap['key']?.toString().toLowerCase() ==
                key.toLowerCase()) {
              return fieldMap;
            }
          }

          return <String, dynamic>{};
        }

        final titleField = getField('title');
        final collectionField = getField('collection');
        final imageField = getField('image');
        final activeField = getField('is_active');
        final sortOrderField = getField('sort_order');
        final productField = getField('product');

        final subcollectionsField = getField('subcollections');

        final String title = titleField['value']?.toString().trim() ?? '';

        final bool isActive =
            activeField['value']?.toString().toLowerCase() == 'true';

        final int sortOrder =
            int.tryParse(sortOrderField['value']?.toString() ?? '') ?? 999999;

        final Map<String, dynamic> collectionReference =
            collectionField['reference'] is Map
            ? Map<String, dynamic>.from(collectionField['reference'] as Map)
            : <String, dynamic>{};

        final Map<String, dynamic> imageReference =
            imageField['reference'] is Map
            ? Map<String, dynamic>.from(imageField['reference'] as Map)
            : <String, dynamic>{};

        final Map<String, dynamic> imageData = imageReference['image'] is Map
            ? Map<String, dynamic>.from(imageReference['image'] as Map)
            : <String, dynamic>{};

        final String imageUrl =
            imageData['url']?.toString() ??
            imageReference['url']?.toString() ??
            '';

        final Map<String, dynamic> productReference =
            productField['reference'] is Map
            ? Map<String, dynamic>.from(productField['reference'] as Map)
            : <String, dynamic>{};

        final List subcollectionNodes =
            subcollectionsField['references']?['nodes'] as List? ?? [];

        final List<Map<String, dynamic>> subcollections = [];

        for (final subcollection in subcollectionNodes) {
          if (subcollection is! Map) continue;

          final subcollectionMap = Map<String, dynamic>.from(subcollection);

          subcollections.add({
            'id': subcollectionMap['id']?.toString() ?? '',
            'title': subcollectionMap['title']?.toString() ?? '',
            'handle': subcollectionMap['handle']?.toString() ?? '',
          });
        }

        final String metaobjectId = node['id']?.toString() ?? '';

        final String collectionId = collectionReference['id']?.toString() ?? '';

        final String collectionHandle =
            collectionReference['handle']?.toString() ?? '';

        if (title.isEmpty || !isActive) {
          continue;
        }

        result.add({
          'id': collectionId.isNotEmpty ? collectionId : metaobjectId,

          'collectionId': collectionId,
          'metaobjectId': metaobjectId,

          'title': title,
          'collectionTitle': title,

          'handle': collectionHandle.isNotEmpty
              ? collectionHandle
              : node['handle']?.toString() ?? '',

          'collectionHandle': collectionHandle,

          'description': '',

          'imageUrl': imageUrl,
          'imageAltText': imageData['altText']?.toString() ?? '',
          'imageWidth': imageData['width'],
          'imageHeight': imageData['height'],

          'isActive': isActive,
          'sortOrder': sortOrder,

          'product': {
            'id': productReference['id']?.toString() ?? '',
            'title': productReference['title']?.toString() ?? '',
            'handle': productReference['handle']?.toString() ?? '',
          },

          'subcollections': subcollections,
        });
      }

      result.sort((a, b) {
        return (a['sortOrder'] as int).compareTo(b['sortOrder'] as int);
      });

      collections.assignAll(result);

      debugPrint('[COLLECTION] Active collections: ${collections.length}');

      for (final collection in collections) {
        debugPrint(
          '[COLLECTION] ${collection['title']} | '
          'ID: ${collection['collectionId']} | '
          'Handle: ${collection['collectionHandle']} | '
          'Sort: ${collection['sortOrder']} | '
          'Image: ${collection['imageUrl']}',
        );
      }
    } catch (e, stackTrace) {
      errorMessage.value = e.toString();

      debugPrint('[COLLECTION] Error: $e');
      debugPrint('[COLLECTION] Stack trace: $stackTrace');
    } finally {
      stopwatch.stop();

      debugPrint(
        '[COLLECTION] Total API + parsing time: '
        '${stopwatch.elapsedMilliseconds}ms',
      );

      isLoading.value = false;
    }
  }
}
