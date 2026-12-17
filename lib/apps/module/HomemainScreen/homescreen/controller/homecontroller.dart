import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';

class Homecontroller extends GetxController {
  final ScrollController homeScrollController = ScrollController();

  final RxMap<String, dynamic> homeContent = <String, dynamic>{}.obs;

  final RxList<Map<String, dynamic>> categories = <Map<String, dynamic>>[].obs;

  final RxList<Map<String, dynamic>> featuredProducts =
      <Map<String, dynamic>>[].obs;

  final RxList<String> lengthOptions = <String>[].obs;

  final RxBool isHomeLoading = false.obs;
  final RxBool isFeaturedProductsLoading = false.obs;
  final RxString homeErrorMessage = ''.obs;

  final RxString selectedLength = '14'.obs;
  final RxInt selectedEducation = 0.obs;

  final RxSet<int> wishlistItems = <int>{}.obs;

  late VideoPlayerController butterflyVideoController;

  final RxBool isButterflyVideoInitialized = false.obs;

  // --------------------------------------------------
  // HOME PAGE SHOPIFY QUERY
  // --------------------------------------------------

  static const String _homePageQuery = r'''
    query GetHomePage {
      metaobjects(type: "home_page", first: 10) {
        nodes {
          id
          handle
          fields {
            key
            value

            reference {
              ... on MediaImage {
                __typename
                image {
                  url
                  altText
                  width
                  height
                }
              }

              ... on Collection {
                __typename
                id
                title
                handle
              }
            }

            references(first: 50) {
              nodes {
                ... on MediaImage {
                  __typename
                  image {
                    url
                    altText
                    width
                    height
                  }
                }

                ... on Collection {
                  __typename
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

  // --------------------------------------------------
  // CONTROLLER METHODS
  // --------------------------------------------------

  void selectLength(String length) {
    selectedLength.value = length;
  }

  void selectEducation(int index) {
    selectedEducation.value = index;
  }

  void toggleWishlist(int index) {
    if (wishlistItems.contains(index)) {
      wishlistItems.remove(index);
    } else {
      wishlistItems.add(index);
    }
  }

  bool isWishlisted(int index) {
    return wishlistItems.contains(index);
  }

  @override
  void onInit() {
    super.onInit();

    butterflyVideoController = VideoPlayerController.asset(
      'asset/video/video1_optimized.mp4',
    );

    butterflyVideoController
        .initialize()
        .then((_) {
          isButterflyVideoInitialized.value = true;
        })
        .catchError((error) {
          debugPrint('[HOME] Butterfly video initialization error: $error');
        });

    fetchHomePage();
  }

  // --------------------------------------------------
  // FIELD HELPERS
  // --------------------------------------------------

  dynamic _fieldValue(Map<String, dynamic> fields, String key) {
    return fields[key]?['value'];
  }

  Map<String, dynamic>? _fieldReference(
    Map<String, dynamic> fields,
    String key,
  ) {
    final reference = fields[key]?['reference'];

    if (reference is Map) {
      return Map<String, dynamic>.from(reference);
    }

    return null;
  }

  List<dynamic> _fieldReferences(Map<String, dynamic> fields, String key) {
    final references = fields[key]?['references'];

    if (references is! Map) {
      return [];
    }

    final nodes = references['nodes'];

    if (nodes is! List) {
      return [];
    }

    return nodes;
  }

  // Handles comma-separated text and Shopify JSON list values.

  List<String> _textList(Map<String, dynamic> fields, String key) {
    final rawValue = _fieldValue(fields, key);

    debugPrint('[HOME FIELD] $key raw value: $rawValue');

    if (rawValue == null) return [];

    final value = rawValue.toString().trim();

    if (value.isEmpty) return [];

    List<String> values = [];

    try {
      final decoded = jsonDecode(value);

      if (decoded is List) {
        values = decoded
            .expand((item) => item.toString().split(','))
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList();
      } else {
        values = value.split(',');
      }
    } catch (_) {
      values = value.split(',');
    }

    return values
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  String _imageUrlFromReference(dynamic reference) {
    if (reference is! Map) {
      return '';
    }

    final image = reference['image'];

    if (image is Map) {
      return image['url']?.toString() ?? '';
    }

    return '';
  }

  String _imageUrl(Map<String, dynamic> fields, String key) {
    return _imageUrlFromReference(_fieldReference(fields, key));
  }

  // --------------------------------------------------
  // FETCH HOME PAGE
  // --------------------------------------------------

  Future<void> fetchHomePage() async {
    if (isHomeLoading.value) {
      debugPrint('[HOME] Fetch already running.');
      return;
    }

    isHomeLoading.value = true;
    homeErrorMessage.value = '';

    try {
      debugPrint('======================================');
      debugPrint('[HOME] Fetching home_page metaobject.');
      debugPrint('======================================');

      final data = await ShopifyCollectionService.query(_homePageQuery);

      final entries = data['metaobjects']?['nodes'] as List? ?? [];

      debugPrint('[HOME] Total home_page entries: ${entries.length}');

      Map<String, dynamic>? activeEntry;

      for (final entry in entries) {
        final entryFields = entry['fields'] as List? ?? [];

        final fieldMap = <String, dynamic>{};

        for (final field in entryFields) {
          fieldMap[field['key'].toString()] = field;
        }

        final isActive =
            fieldMap['is_active']?['value']?.toString().toLowerCase() == 'true';

        debugPrint('[HOME] Entry ${entry['handle']} active: $isActive');

        if (isActive) {
          activeEntry = {
            'id': entry['id'],
            'handle': entry['handle'],
            'fields': fieldMap,
          };

          break;
        }
      }

      if (activeEntry == null) {
        throw Exception(
          'No active home_page entry found. '
          'Please check is_active in Shopify.',
        );
      }

      final fields = activeEntry['fields'] as Map<String, dynamic>;

      debugPrint('[HOME] Active entry: ${activeEntry['handle']}');

      // --------------------------------------------------
      // 1. HOME PAGE CONTENT
      // --------------------------------------------------

      final featuredCollection = _fieldReference(fields, 'featured_collection');

      homeContent.assignAll({
        'id': activeEntry['id'],
        'handle': activeEntry['handle'],

        // HERO
        'hero_image': _imageUrl(fields, 'hero_image'),
        'hero_eyebrow': _fieldValue(fields, 'hero_eyebrow') ?? '',
        'hero_title': _fieldValue(fields, 'hero_title') ?? '',
        'hero_description': _fieldValue(fields, 'hero_description') ?? '',
        'hero_button_label': _fieldValue(fields, 'hero_button_label') ?? '',
        'hero_button_link': _fieldValue(fields, 'hero_button_link') ?? '',

        // CATEGORY
        'shop_by_category_title':
            _fieldValue(fields, 'shop_by_category_title') ?? '',

        // BEST SELLERS
        'best_seller_title': _fieldValue(fields, 'best_seller_title') ?? '',
        'featured_collection': featuredCollection,

        // EDUCATION
        'education_image': _imageUrl(fields, 'education_image'),
        'education_title': _fieldValue(fields, 'education_title') ?? '',
        'education_description':
            _fieldValue(fields, 'education_description') ?? '',
        'in_person_button_label':
            _fieldValue(fields, 'in_person_button_label') ?? '',
        'in_person_button_link':
            _fieldValue(fields, 'in_person_button_link') ?? '',
        'online_button_label': _fieldValue(fields, 'online_button_label') ?? '',
        'online_button_link': _fieldValue(fields, 'online_button_link') ?? '',

        // LENGTH
        'shop_by_length_title':
            _fieldValue(fields, 'shop_by_length_title') ?? '',
      });

      debugPrint('[HOME] Home page text and images loaded.');

      // --------------------------------------------------
      // 2. CATEGORY DATA
      // --------------------------------------------------

      await fetchCategoriesFromHomePage(fields);

      // --------------------------------------------------
      // 3. LENGTH OPTIONS
      // --------------------------------------------------

      final lengths = _textList(fields, 'length_options');

      lengthOptions.assignAll(lengths);

      if (lengthOptions.isNotEmpty &&
          !lengthOptions.contains(selectedLength.value)) {
        selectedLength.value = lengthOptions.first;
      }

      debugPrint('[HOME] Length options: ${lengthOptions.toList()}');

      // --------------------------------------------------
      // 4. FEATURED PRODUCTS
      // --------------------------------------------------

      await fetchFeaturedProducts();

      debugPrint('[HOME] Featured products: ${featuredProducts.length}');

      debugPrint('[HOME] Home page content loaded successfully.');
      debugPrint('======================================');
    } catch (error, stackTrace) {
      homeErrorMessage.value = error.toString();

      debugPrint('[HOME ERROR] $error');
      debugPrint('[HOME STACK TRACE] $stackTrace');
    } finally {
      isHomeLoading.value = false;
    }
  }

  // --------------------------------------------------
  // FETCH CATEGORIES FROM HOME_PAGE
  // --------------------------------------------------

  Future<void> fetchCategoriesFromHomePage(Map<String, dynamic> fields) async {
    try {
      debugPrint('--------------------------------------');
      debugPrint('[HOME CATEGORY] Reading category fields.');

      final categoryTitles = _textList(fields, 'category_titles');

      final categoryImages = _fieldReferences(fields, 'category_images');

      final categoryCollections = _fieldReferences(
        fields,
        'category_collections',
      );

      debugPrint('[HOME CATEGORY] Titles count: ${categoryTitles.length}');

      debugPrint('[HOME CATEGORY] Images count: ${categoryImages.length}');

      debugPrint(
        '[HOME CATEGORY] Collections count: ${categoryCollections.length}',
      );

      debugPrint('[HOME CATEGORY] Titles: $categoryTitles');

      final List<Map<String, dynamic>> result = [];

      for (int i = 0; i < categoryTitles.length; i++) {
        final title = categoryTitles[i];

        // IMAGE REFERENCE
        final imageReference = i < categoryImages.length
            ? categoryImages[i]
            : null;

        final image = _imageUrlFromReference(imageReference);

        String imageAltText = '';

        if (imageReference is Map) {
          final imageData = imageReference['image'];

          if (imageData is Map) {
            imageAltText = imageData['altText']?.toString() ?? '';
          }
        }

        // COLLECTION REFERENCE
        final collectionReference = i < categoryCollections.length
            ? categoryCollections[i]
            : null;

        final collection = collectionReference is Map
            ? Map<String, dynamic>.from(collectionReference)
            : <String, dynamic>{};

        final category = <String, dynamic>{
          'title': title,
          'image': image,
          'imageAltText': imageAltText,
          'collectionId': collection['id']?.toString() ?? '',
          'collectionTitle': collection['title']?.toString() ?? '',
          'handle': collection['handle']?.toString() ?? '',
        };

        result.add(category);

        debugPrint(
          '[HOME CATEGORY $i] '
          'Title: ${category['title']} | '
          'Image available: ${image.isNotEmpty} | '
          'Collection: ${category['collectionTitle']} | '
          'Handle: ${category['handle']}',
        );
      }

      categories.assignAll(result);

      debugPrint('[HOME CATEGORY] Final category count: ${categories.length}');

      debugPrint('[HOME CATEGORY] Final data: ${categories.toList()}');

      debugPrint('--------------------------------------');
    } catch (error, stackTrace) {
      debugPrint('[HOME CATEGORY ERROR] $error');
      debugPrint('[HOME CATEGORY STACK TRACE] $stackTrace');

      categories.clear();

      rethrow;
    }
  }

  // --------------------------------------------------
  // FETCH FEATURED PRODUCTS
  // --------------------------------------------------

  Future<void> fetchFeaturedProducts() async {
    isFeaturedProductsLoading.value = true;

    try {
      final collection = homeContent['featured_collection'];

      if (collection is! Map ||
          collection['handle'] == null ||
          collection['handle'].toString().isEmpty) {
        featuredProducts.clear();

        debugPrint('[HOME] No featured collection configured.');
        return;
      }

      const productsQuery = r'''
      query GetFeaturedProducts($handle: String!) {
        collection(handle: $handle) {
          id
          title

          products(first: 4) {
            nodes {
              id
              title
              handle

              featuredImage {
                url
              }

              variants(first: 1) {
                nodes {
                  price {
                    amount
                    currencyCode
                  }
                }
              }
            }
          }
        }
      }
    ''';

      debugPrint('[HOME] Fetching products from ${collection['handle']}');

      final result = await ShopifyCollectionService.query(
        productsQuery,
        variables: {'handle': collection['handle']},
      );

      final collectionData = result['collection'];

      if (collectionData == null) {
        featuredProducts.clear();

        debugPrint('[HOME] Featured collection was not returned by Shopify.');
        return;
      }

      final nodes = collectionData['products']?['nodes'] as List? ?? [];

      featuredProducts.assignAll(
        nodes.map((node) {
          final image = node['featuredImage'];

          final variants = node['variants']?['nodes'] as List? ?? [];

          final price = variants.isNotEmpty ? variants.first['price'] : null;

          return <String, dynamic>{
            'id': node['id']?.toString() ?? '',
            'name': node['title']?.toString() ?? '',
            'handle': node['handle']?.toString() ?? '',
            'image': image is Map ? image['url']?.toString() ?? '' : '',
            'price': price?['amount']?.toString() ?? '',
            'currencyCode': price?['currencyCode']?.toString() ?? '',
            'rating': '',
          };
        }).toList(),
      );

      debugPrint('[HOME] Featured products loaded: ${featuredProducts.length}');
    } catch (error, stackTrace) {
      debugPrint('[HOME PRODUCTS ERROR] $error');
      debugPrint('[HOME PRODUCTS STACK TRACE] $stackTrace');
    } finally {
      isFeaturedProductsLoading.value = false;
    }
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  @override
  void onClose() {
    homeScrollController.dispose();
    butterflyVideoController.dispose();

    super.onClose();
  }
}
