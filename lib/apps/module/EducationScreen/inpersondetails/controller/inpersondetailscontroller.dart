
import 'dart:developer';

import 'package:get/get.dart';
import 'package:html/dom.dart' as html_dom;
import 'package:html/parser.dart' as html_parser;
import 'package:url_launcher/url_launcher.dart';

import 'package:maliaextention/apps/module/shopify_collection_service.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';

class Inpersondetailscontroller extends GetxController {
  // Loading and cart states
  final RxBool isLoading = false.obs;
  final RxBool isAddingToCart = false.obs;
  final RxString errorMessage = ''.obs;
  final RxInt quantity = 1.obs;
  // Shopify product
  final RxMap<String, dynamic> product = <String, dynamic>{}.obs;

  final RxList<Map<String, dynamic>> images =
      <Map<String, dynamic>>[].obs;

  final RxList<Map<String, dynamic>> variants =
      <Map<String, dynamic>>[].obs;

  // Selection
  final RxInt selectedImageIndex = 0.obs;
  final RxInt selectedVariantIndex = 0.obs;

  // Dynamic event information extracted from Shopify description
  final RxString eventDate = ''.obs;
  final RxString eventTime = ''.obs;
  final RxString venueName = ''.obs;
  final RxString venueAddress = ''.obs;
  final RxString aboutClass = ''.obs;

  final RxList<String> includedItems = <String>[].obs;
  final RxList<String> requiredItems = <String>[].obs;

  String currentHandle = '';
  int _requestId = 0;

  // --------------------------------------------------
  // PRODUCT GETTERS
  // --------------------------------------------------

  Map<String, dynamic> get selectedVariant {
    if (variants.isEmpty) return {};

    final index = selectedVariantIndex.value;

    if (index < 0 || index >= variants.length) {
      return variants.first;
    }

    return variants[index];
  }

  String get productTitle =>
      product['title']?.toString() ?? '';

  String get productType =>
      product['productType']?.toString() ?? '';

  String get productDescription =>
      product['description']?.toString() ?? '';

  String get productDescriptionText {
    final html = product['descriptionHtml']?.toString() ?? '';

    if (html.isEmpty) return productDescription;

    final document = html_parser.parse(html);
    return document.body?.text.trim() ?? productDescription;
  }

  String get price {
    final variantPrice = selectedVariant['price'];

    if (variantPrice is Map) {
      return variantPrice['amount']?.toString() ?? '';
    }

    final range = product['priceRange'];

    if (range is Map && range['minVariantPrice'] is Map) {
      return range['minVariantPrice']['amount']?.toString() ?? '';
    }

    return product['price']?.toString() ?? '';
  }

  String get currencyCode {
    final variantPrice = selectedVariant['price'];

    if (variantPrice is Map) {
      return variantPrice['currencyCode']?.toString() ?? 'USD';
    }

    final range = product['priceRange'];

    if (range is Map && range['minVariantPrice'] is Map) {
      return range['minVariantPrice']['currencyCode']?.toString() ??
          'USD';
    }

    return product['currencyCode']?.toString() ?? 'USD';
  }

  String get selectedVariantId =>
      selectedVariant['id']?.toString() ?? '';

  String get selectedVariantTitle =>
      selectedVariant['title']?.toString() ?? '';

  bool get canAddToCart {
    return product.isNotEmpty &&
        selectedVariant.isNotEmpty &&
        selectedVariant['availableForSale'] == true;
  }

  String get selectedImageUrl {
    if (images.isEmpty) return '';

    final index = selectedImageIndex.value;

    if (index < 0 || index >= images.length) {
      return images.first['url']?.toString() ?? '';
    }

    return images[index]['url']?.toString() ?? '';
  }

  bool get hasEventDate => eventDate.value.isNotEmpty;
  bool get hasEventTime => eventTime.value.isNotEmpty;
  bool get hasVenue => venueName.value.isNotEmpty ||
      venueAddress.value.isNotEmpty;

  bool get hasAboutClass => aboutClass.value.isNotEmpty;
  bool get hasIncludedItems => includedItems.isNotEmpty;
  bool get hasRequiredItems => requiredItems.isNotEmpty;

  // Google Maps URL generated from the Shopify address.
  String get mapUrl {
    final address = venueAddress.value.isNotEmpty
        ? venueAddress.value
        : venueName.value;

    if (address.isEmpty) return '';

    return Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': address,
      },
    ).toString();
  }

  // --------------------------------------------------
  // SHOPIFY GRAPHQL QUERY
  // --------------------------------------------------

  static const String _productQuery = r'''
    query GetInPersonProduct($handle: String!) {
      product(handle: $handle) {
        id
        title
        handle
        description
        descriptionHtml
        productType
        vendor
        availableForSale

        featuredImage {
          url
          altText
        }

        images(first: 20) {
          nodes {
            url
            altText
          }
        }

        priceRange {
          minVariantPrice {
            amount
            currencyCode
          }
        }

        variants(first: 50) {
          nodes {
            id
            title
            availableForSale
            price {
              amount
              currencyCode
            }
            selectedOptions {
              name
              value
            }
          }
        }
      }
    }
  ''';

  // --------------------------------------------------
  // EVENT DESCRIPTION PARSING
  // --------------------------------------------------

  void _parseClassDetails(String descriptionHtml) {
    // Reset old event data before parsing a new product.
    eventDate.value = '';
    eventTime.value = '';
    venueName.value = '';
    venueAddress.value = '';
    aboutClass.value = '';
    includedItems.clear();
    requiredItems.clear();

    final document = html_parser.parse(descriptionHtml);
    final body = document.body;

    if (body == null) return;

    final fullText = body.text.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Extract date, e.g. January 11, 2027.
    final dateMatch = RegExp(
      r'\b(?:January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)\s+\d{1,2},?\s+\d{4}\b',
      caseSensitive: false,
    ).firstMatch(fullText);

    if (dateMatch != null) {
      eventDate.value = dateMatch.group(0)!.trim();
    }

    // Extract time, e.g. 10:00 AM – 4:00 PM.
    final timeMatch = RegExp(
      r'\b\d{1,2}(?::\d{2})?\s*(?:AM|PM)\s*(?:-|–|—|to)\s*\d{1,2}(?::\d{2})?\s*(?:AM|PM)\b',
      caseSensitive: false,
    ).firstMatch(fullText);

    if (timeMatch != null) {
      eventTime.value = timeMatch.group(0)!.trim();
    }

    // Extract venue and address from a paragraph containing Location:.
    for (final paragraph in body.querySelectorAll('p')) {
      final text = paragraph.text.replaceAll(RegExp(r'\s+'), ' ').trim();

      final locationMatch = RegExp(
        r'Location\s*:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(text);

      if (locationMatch != null) {
        final location = locationMatch.group(1)?.trim() ?? '';

        if (location.isNotEmpty) {
          final parts = location.split(',');

          venueName.value = parts.first.trim();

          if (parts.length > 1) {
            venueAddress.value = parts.skip(1).join(',').trim();
          } else {
            venueAddress.value = location;
          }
        }

        break;
      }
    }

    // Extract the class introduction.
    for (final paragraph in body.querySelectorAll('p')) {
      final text = paragraph.text.replaceAll(RegExp(r'\s+'), ' ').trim();

      if (text.isEmpty) continue;

      final lower = text.toLowerCase();

      if (lower.startsWith('location:')) continue;
      if (lower.contains('what') && lower.contains('included')) continue;
      if (lower.contains('students must bring')) continue;

      if (RegExp(
        r'\b(?:January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)\s+\d{1,2},?\s+\d{4}\b',
        caseSensitive: false,
      ).hasMatch(text)) {
        continue;
      }

      if (RegExp(
        r'\b\d{1,2}(?::\d{2})?\s*(?:AM|PM)\b',
        caseSensitive: false,
      ).hasMatch(text)) {
        continue;
      }

      aboutClass.value = text;
      break;
    }

    // Extract the lists under their respective headings.
    includedItems.assignAll(
      _extractListAfterHeading(
        body,
        ["what's included", "what’s included", 'included with your ticket'],
      ),
    );

    requiredItems.assignAll(
      _extractListAfterHeading(
        body,
        ['what students must bring', 'students must bring'],
      ),
    );

    log('========== EVENT DETAILS PARSED ==========');
    log('[EVENT] Date: ${eventDate.value}');
    log('[EVENT] Time: ${eventTime.value}');
    log('[EVENT] Venue: ${venueName.value}');
    log('[EVENT] Address: ${venueAddress.value}');
    log('[EVENT] About: ${aboutClass.value}');
    log('[EVENT] Included items: ${includedItems.length}');
    log('[EVENT] Required items: ${requiredItems.length}');
    log('[EVENT] Map URL: $mapUrl');
    log('========== END EVENT DETAILS ==========');
  }

  List<String> _extractListAfterHeading(
      html_dom.Element body,
      List<String> headingMatches,
      ) {
    final children = body.children;
    final items = <String>[];
    bool headingFound = false;

    for (final element in children) {
      final text = element.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      final lower = text.toLowerCase();

      if (!headingFound) {
        if (headingMatches.any((heading) => lower.contains(heading))) {
          headingFound = true;
        }
        continue;
      }

      if (element.localName == 'ul' || element.localName == 'ol') {
        for (final li in element.querySelectorAll('li')) {
          final item = li.text.replaceAll(RegExp(r'\s+'), ' ').trim();

          if (item.isNotEmpty) {
            items.add(item);
          }
        }

        break;
      }

      // Stop if another section heading appears before a list.
      if (element.localName == 'h2' ||
          element.localName == 'h3' ||
          (element.localName == 'p' && text.isNotEmpty)) {
        break;
      }
    }

    return items;
  }

  // --------------------------------------------------
  // LOAD PRODUCT
  // --------------------------------------------------

  Future<void> loadProduct(String handle) async {
    final requestedHandle = handle.trim();

    if (requestedHandle.isEmpty) {
      errorMessage.value = 'Product handle is missing.';
      return;
    }

    currentHandle = requestedHandle;

    final requestId = ++_requestId;

    isLoading.value = true;
    errorMessage.value = '';

    product.clear();
    images.clear();
    variants.clear();

    selectedImageIndex.value = 0;
    selectedVariantIndex.value = 0;
    quantity.value = 1;

    eventDate.value = '';
    eventTime.value = '';
    venueName.value = '';
    venueAddress.value = '';
    aboutClass.value = '';
    includedItems.clear();
    requiredItems.clear();

    log('========== IN-PERSON DETAILS START ==========');
    log('[INPERSON DETAILS] Handle: $requestedHandle');

    try {
      final response = await ShopifyCollectionService.query(
        _productQuery,
        variables: {'handle': requestedHandle},
      );

      if (requestId != _requestId) return;

      final productData = response['product'];

      if (productData == null) {
        errorMessage.value = 'This class could not be found.';
        log('[INPERSON DETAILS] Product not found.');
        return;
      }

      final productMap = Map<String, dynamic>.from(productData);

      log('========== SHOPIFY CLASS DATA ==========');
      log('[CLASS] Title: ${productMap['title']}');
      log('[CLASS] Description HTML: ${productMap['descriptionHtml']}');
      log('[CLASS] Product Type: ${productMap['productType']}');
      log('[CLASS] Price Range: ${productMap['priceRange']}');
      log('[CLASS] Variants: ${productMap['variants']}');
      log('========== END SHOPIFY CLASS DATA ==========');

      product.assignAll(productMap);

      // Parse event information from Shopify description HTML.
      final descriptionHtml =
          productMap['descriptionHtml']?.toString() ?? '';

      if (descriptionHtml.isNotEmpty) {
        _parseClassDetails(descriptionHtml);
      }

      // Images
      final imageData = productMap['images'];
      final imageNodes = imageData is Map
          ? imageData['nodes'] as List? ?? []
          : [];

      images.assignAll(
        imageNodes
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(),
      );

      if (images.isEmpty && productMap['featuredImage'] is Map) {
        images.add(
          Map<String, dynamic>.from(productMap['featuredImage']),
        );
      }

      // Variants
      final variantData = productMap['variants'];
      final variantNodes = variantData is Map
          ? variantData['nodes'] as List? ?? []
          : [];

      variants.assignAll(
        variantNodes
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(),
      );

      // Select first available ticket.
      final availableIndex = variants.indexWhere(
            (variant) => variant['availableForSale'] == true,
      );

      selectedVariantIndex.value =
      availableIndex >= 0 ? availableIndex : 0;

      selectedImageIndex.value = 0;
      quantity.value = 1;

      log('[INPERSON DETAILS] Title: $productTitle');
      log('[INPERSON DETAILS] Images: ${images.length}');
      log('[INPERSON DETAILS] Variants: ${variants.length}');
      log('[INPERSON DETAILS] Selected variant: $selectedVariantTitle');
      log('[INPERSON DETAILS] Price: $price $currencyCode');
      log('[INPERSON DETAILS] Available: $canAddToCart');

      log('========== IN-PERSON DETAILS SUCCESS ==========');
    } catch (e, stackTrace) {
      if (requestId == _requestId) {
        product.clear();
        images.clear();
        variants.clear();

        errorMessage.value =
        'Unable to load class details. Please try again.';
      }

      log(
        '[INPERSON DETAILS] ERROR: $e',
        stackTrace: stackTrace,
      );
    } finally {
      if (requestId == _requestId) {
        isLoading.value = false;
      }

      log('========== IN-PERSON DETAILS END ==========');
    }
  }

  // --------------------------------------------------
  // MAP
  // --------------------------------------------------

  Future<void> openMap() async {
    if (mapUrl.isEmpty) {
      log('[INPERSON MAP] No venue address available.');
      return;
    }

    try {
      final uri = Uri.parse(mapUrl);

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        log('[INPERSON MAP] Unable to open map URL.');
      }
    } catch (e, stackTrace) {
      log(
        '[INPERSON MAP] ERROR: $e',
        stackTrace: stackTrace,
      );
    }
  }

  // --------------------------------------------------
  // RETRY AND SELECTION
  // --------------------------------------------------

  Future<void> retryLoadProduct() async {
    if (currentHandle.isNotEmpty) {
      await loadProduct(currentHandle);
    }
  }

  void selectImage(int index) {
    if (index >= 0 && index < images.length) {
      selectedImageIndex.value = index;
    }
  }

  void selectVariant(int index) {
    if (index >= 0 && index < variants.length) {
      selectedVariantIndex.value = index;
      quantity.value = 1;

      log('[INPERSON DETAILS] Variant selected: ${selectedVariant['title']}');
      log('[INPERSON DETAILS] New price: $price $currencyCode');
    }
  }

  // --------------------------------------------------
  // ADD TO CART
  // --------------------------------------------------

  Future<void> addToCart() async {
    if (!canAddToCart || isAddingToCart.value) {
      log('[INPERSON CART] Cannot add selected variant.');
      return;
    }

    if (selectedVariantId.isEmpty) {
      log('[INPERSON CART] Variant ID is missing.');
      return;
    }

    if (!Get.isRegistered<Cartcontroller>()) {
      log('[INPERSON CART] Cartcontroller is not registered.');
      return;
    }

    isAddingToCart.value = true;

    log('========== IN-PERSON ADD TO CART START ==========');
    log('[INPERSON CART] Product: $productTitle');
    log('[INPERSON CART] Variant: $selectedVariantTitle');
    log('[INPERSON CART] Variant ID: $selectedVariantId');
    log('[INPERSON CART] Price: $price $currencyCode');

    try {
      final cartController = Get.find<Cartcontroller>();

      await cartController.addToCart(
        product: Map<String, dynamic>.from(product),
        shade: '',
        length: '',
        hairType: '',
        quantity: 1,
        variantId: selectedVariantId,
        variantPrice: price,
        currencyCode: currencyCode,
      );

      log('[INPERSON CART] Add-to-cart request completed.');
    } catch (e, stackTrace) {
      log(
        '[INPERSON CART] ERROR: $e',
        stackTrace: stackTrace,
      );
    } finally {
      isAddingToCart.value = false;
      log('========== IN-PERSON ADD TO CART END ==========');
    }
  }
}
