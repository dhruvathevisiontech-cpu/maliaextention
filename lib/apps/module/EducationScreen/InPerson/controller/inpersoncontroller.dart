
import 'dart:developer';

import 'package:get/get.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';

class Inpersoncontroller extends GetxController {
  final RxString collectionTitle = ''.obs;
  final RxString collectionDescription = ''.obs;

  final RxList<Map<String, dynamic>> classes =
      <Map<String, dynamic>>[].obs;

  final RxBool isLoadingEducation = false.obs;
  final RxString educationError = ''.obs;

  // Products tagged "coming-soon" are displayed separately.
  List<Map<String, dynamic>> get upcomingClasses {
    return classes.where((item) {
      return !_isComingSoon(item);
    }).toList();
  }

  List<Map<String, dynamic>> get comingSoonClasses {
    return classes.where((item) {
      return _isComingSoon(item);
    }).toList();
  }

  bool _isComingSoon(Map<String, dynamic> item) {
    final tags = (item['tags'] as List? ?? [])
        .map((tag) => tag.toString().toLowerCase().trim())
        .toList();

    return tags.contains('coming-soon') ||
        tags.contains('coming_soon');
  }

  static const String getInPersonEducationQuery = r'''
    query GetInPersonEducation {
      collection(handle: "in-person-education") {
        title
        description
        products(first: 50) {
          nodes {
            id
            title
            handle
            description
            descriptionHtml
            tags
            featuredImage {
              url
              altText
            }
            priceRange {
              minVariantPrice {
                amount
                currencyCode
              }
            }
          }
        }
      }
    }
  ''';

  Future<void> loadEducation() async {
    if (isLoadingEducation.value) return;

    isLoadingEducation.value = true;
    educationError.value = '';

    log('========== IN-PERSON COLLECTION START ==========');

    try {
      log('[IN-PERSON] Fetching collection from Shopify...');

      final response = await ShopifyCollectionService.query(
        getInPersonEducationQuery,
      );

      final collection = response['collection'];

      if (collection == null) {
        classes.clear();
        educationError.value =
        'In-Person Education collection was not found.';

        log('[IN-PERSON] Collection is null.');
        return;
      }

      collectionTitle.value =
          collection['title']?.toString() ?? '';

      collectionDescription.value =
          collection['description']?.toString() ?? '';

      final productsData = collection['products'];
      final productNodes = productsData?['nodes'] as List? ?? [];

      log('[IN-PERSON] Collection: ${collectionTitle.value}');
      log('[IN-PERSON] Shopify products: ${productNodes.length}');

      final List<Map<String, dynamic>> loadedClasses = [];

      for (final product in productNodes) {
        if (product is! Map) continue;

        final image = product['featuredImage'];
        final imageUrl = image is Map
            ? image['url']?.toString() ?? ''
            : '';

        final priceRange = product['priceRange'];
        final minPrice = priceRange?['minVariantPrice'];

        final handle = product['handle']?.toString() ?? '';

        final classData = <String, dynamic>{
          'id': product['id']?.toString() ?? '',
          'title': product['title']?.toString() ?? '',
          'handle': handle,
          'description': product['description']?.toString() ?? '',
          'descriptionHtml':
          product['descriptionHtml']?.toString() ?? '',
          'tags': product['tags'] as List? ?? [],
          'imageUrl': imageUrl,
          'imageAltText': image is Map
              ? image['altText']?.toString() ?? ''
              : '',
          'price': minPrice?['amount']?.toString() ?? '',
          'currencyCode':
          minPrice?['currencyCode']?.toString() ?? 'USD',
          'productUrl':
          'https://maliaextensions.com/products/$handle',
        };

        loadedClasses.add(classData);

        log(
          '[IN-PERSON] ${classData['title']} | '
              'Image: $imageUrl | '
              'Tags: ${classData['tags']}',
        );
      }

      classes.assignAll(loadedClasses);

      log('[IN-PERSON] Total classes: ${classes.length}');
      log('[IN-PERSON] Upcoming: ${upcomingClasses.length}');
      log('[IN-PERSON] Coming Soon: ${comingSoonClasses.length}');

      if (classes.isEmpty) {
        educationError.value =
        'No classes found in this collection.';
      }
    } catch (e, stackTrace) {
      educationError.value = e.toString();

      log(
        '[IN-PERSON] ERROR: $e',
        stackTrace: stackTrace,
      );
    } finally {
      isLoadingEducation.value = false;
      log('========== IN-PERSON COLLECTION END ==========');
    }
  }

  @override
  void onInit() {
    super.onInit();
    loadEducation();
  }
}
