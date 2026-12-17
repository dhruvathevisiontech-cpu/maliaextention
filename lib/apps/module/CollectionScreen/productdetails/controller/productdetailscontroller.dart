import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:maliaextention/apps/model/product_review_model.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';
import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';
import 'package:maliaextention/apps/module/WishlistScreen/wishlist/controller/wishlistcontroller.dart';

class Productdetailscontroller extends GetxController {
  final CarouselSliderController carouselController =
      CarouselSliderController();
  late Wishlistcontroller wishlistController;
  late Map<String, dynamic> product;
  final RxInt currentIndex = 0.obs;
  final RxInt quantity = 1.obs;
  final RxBool isWishlisted = false.obs;
  final RxBool isLoadingProduct = false.obs;
  final RxBool isLoadingRecommendations = false.obs;
  final RxBool isExpanded = false.obs;
  final RxBool isLoggedIn = false.obs;
  final RxString productError = ''.obs;
  final RxMap<String, dynamic> productDetails = <String, dynamic>{}.obs;
  final RxList<String> productImages = <String>[].obs;
  final RxList<Map<String, dynamic>> variants = <Map<String, dynamic>>[].obs;
  final Rxn<Map<String, dynamic>> selectedVariant = Rxn<Map<String, dynamic>>();
  final RxMap<String, String> selectedOptions = <String, String>{}.obs;
  final RxList<Map<String, dynamic>> recommendedProducts =
      <Map<String, dynamic>>[].obs;
  bool _isAddingToCart = false;
  final RxList<ProductReviewModel> customerReviews = <ProductReviewModel>[].obs;
  final RxDouble productRating = 0.0.obs;
  final RxInt productReviewCount = 0.obs;
  final RxBool isLoadingRating = false.obs;
  final RxBool isLoadingReviews = false.obs;
  final RxString productReviewsHtml = ''.obs;
  final RxString reviewsError = ''.obs;
  static const String _judgeMeShopDomain = '7b4ae8-00.myshopify.com';
  static const String _judgeMePublicToken = '3L9Yqs1PNygPqhFA3P-d_Sf2TyU';
  String get formattedRating => productRating.value.toStringAsFixed(1);
  static const String shippingPolicyQuery = '''
{
  shop {
    shippingPolicy {
      title
      body
      url
    }
  }
}
''';

  final RxString shippingTitle = ''.obs;
  final RxString shippingDescription = ''.obs;
  final RxString shippingUrl = ''.obs;
  final RxBool isLoadingShipping = false.obs;
  Future<void> fetchShippingInfo() async {
    try {
      isLoadingShipping.value = true;
      final response = await ShopifyCollectionService.query(
        shippingPolicyQuery,
      );
      final shop = response['shop'] ?? response['data']?['shop'];
      final policy = shop?['shippingPolicy'];
      if (policy != null) {
        shippingTitle.value = policy['title']?.toString() ?? '';
        shippingDescription.value = policy['body']?.toString() ?? '';
        shippingUrl.value = policy['url']?.toString() ?? '';
      } else {
        shippingTitle.value = '';
        shippingDescription.value = '';
        shippingUrl.value = '';
      }
    } catch (e, stackTrace) {
      debugPrint('Shipping policy error: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      isLoadingShipping.value = false;
    }
  }

  String formatProductDescription(String description) {
    String text = description.trim();
    if (text.isEmpty) return '';
    text = text.replaceAll('Each pack contains', '\n\nEach pack contains');
    text = text.replaceAll('18” is', '\n18” is');
    text = text.replaceAll('22” is', '\n22” is');
    return text;
  }

  static const String _productDetailsQuery = r'''
  query GetProductDetails($handle: String!) {
    product(handle: $handle) {
      id
      title
      handle
      description
      descriptionHtml
      availableForSale
      featuredImage {
        url
        altText
      }
      images(first: 100) {
        nodes {
          url
          altText
        }
      }
      variants(first: 250) {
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
          image {
            url
            altText
          }
        }
      }
      options {
        name
        optionValues {
          id
          name
          swatch {
            color
            image {
              previewImage {
                url
                altText
              }
            }
          }
        }
      }
    }
  }
''';
  static const String _recommendationsQuery = r'''
    query GetProductRecommendations($productId: ID!) {
      productRecommendations(productId: $productId) {
        id
        title
        handle
        availableForSale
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
  ''';
  String _extractJudgeMeHtml(dynamic data) {
    if (data is String) {
      return data.contains('<') ? data : '';
    }
    if (data is Map) {
      for (final value in data.values) {
        final html = _extractJudgeMeHtml(value);
        if (html.isNotEmpty) {
          return html;
        }
      }
    }
    if (data is List) {
      for (final value in data) {
        final html = _extractJudgeMeHtml(value);
        if (html.isNotEmpty) {
          return html;
        }
      }
    }
    return '';
  }

  List<ProductReviewModel> _parseJudgeMeReviews(String html) {
    if (html.trim().isEmpty) return [];
    final document = html_parser.parse(html);
    final reviewElements = document.querySelectorAll('.jdgm-rev');
    final List<ProductReviewModel> parsedReviews = [];
    for (final review in reviewElements) {
      String getText(String selector) {
        return review.querySelector(selector)?.text.trim() ?? '';
      }

      final author = getText('.jdgm-rev__author');
      final ratingElement = review.querySelector('.jdgm-rev__rating');
      final ratingValue =
          ratingElement?.attributes['data-score'] ??
          ratingElement?.attributes['aria-label'] ??
          '';
      final ratingMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(ratingValue);
      final rating = double.tryParse(ratingMatch?.group(1) ?? '') ?? 0.0;
      final reviewImages = <String>[];
      final pictureContainer = review.querySelector('.jdgm-rev__pics');
      if (pictureContainer != null) {
        for (final image in pictureContainer.querySelectorAll('img')) {
          final url =
              image.attributes['data-src'] ?? image.attributes['src'] ?? '';
          if (url.startsWith('http') && !reviewImages.contains(url)) {
            reviewImages.add(url);
          }
        }
      }
      final initials = author
          .trim()
          .split(RegExp(r'\s+'))
          .where((part) => part.isNotEmpty)
          .take(2)
          .map((part) => part[0].toUpperCase())
          .join();
      final authorImage =
          review.querySelector('.jdgm-rev__author-avatar img') ??
          review.querySelector('.jdgm-rev__avatar img');
      final verified = review.querySelector('.jdgm-rev__buyer-badge') != null;
      final title = getText('.jdgm-rev__title');
      final body = getText('.jdgm-rev__body');
      if (title.isEmpty && body.isEmpty) {
        continue;
      }
      parsedReviews.add(
        ProductReviewModel(
          reviewerName: author.isEmpty ? 'Customer' : author,
          reviewerInitials: initials.isEmpty ? 'C' : initials,
          profileImage: authorImage?.attributes['src'] ?? '',
          rating: rating,
          title: title,
          body: body,
          date: getText('.jdgm-rev__timestamp'),
          verifiedBuyer: verified,
          reviewImages: reviewImages,
        ),
      );
    }
    final Map<String, ProductReviewModel> uniqueReviews = {};
    for (final review in parsedReviews) {
      final key = [
        review.reviewerName,
        review.title,
        review.body,
        review.date,
      ].join('|').toLowerCase();
      uniqueReviews[key] = review;
    }
    return uniqueReviews.values.toList();
  }

  Map<String, String> get _judgeMeHeaders => {
    'X-Api-Token': _judgeMePublicToken,
    'Accept': 'application/json',
  };
  Future<void> fetchProductRating() async {
    final handle = productDetails['handle']?.toString() ?? '';
    if (handle.isEmpty) return;
    customerReviews.clear();
    productRating.value = 0.0;
    productReviewCount.value = 0;
    productReviewsHtml.value = '';
    reviewsError.value = '';
    isLoadingRating.value = true;
    isLoadingReviews.value = true;
    try {
      final ratingUri = Uri.https(
        'api.judge.me',
        '/api/v1/widgets/preview_badge',
        {'shop_domain': _judgeMeShopDomain, 'handle': handle},
      );
      final ratingResponse = await http.get(
        ratingUri,
        headers: _judgeMeHeaders,
      );
      if (productDetails['handle']?.toString() != handle) {
        return;
      }
      if (ratingResponse.statusCode == 200) {
        final dynamic ratingData = jsonDecode(ratingResponse.body);
        final badgeHtml = _extractJudgeMeHtml(ratingData);
        final ratingMatch = RegExp(
          r'''data-average-rating=["']([^"']+)["']''',
        ).firstMatch(badgeHtml);
        final countMatch = RegExp(
          r'''data-number-of-reviews=["']([^"']+)["']''',
        ).firstMatch(badgeHtml);
        productRating.value =
            double.tryParse(ratingMatch?.group(1) ?? '') ?? 0.0;
        productReviewCount.value =
            int.tryParse(countMatch?.group(1) ?? '') ?? 0;
        debugPrint('Judge.me rating: ${productRating.value}');
        debugPrint('Judge.me total reported: ${productReviewCount.value}');
      } else {
        debugPrint('Judge.me rating status: ${ratingResponse.statusCode}');
      }
      isLoadingRating.value = false;
      final totalReviews = productReviewCount.value;
      if (totalReviews <= 0) {
        reviewsError.value = 'No customer reviews available.';
        return;
      }
      final reviewsUri =
          Uri.https('api.judge.me', '/api/v1/widgets/product_review', {
            'shop_domain': _judgeMeShopDomain,
            'handle': handle,
            'page': '1',
            'per_page': totalReviews.toString(),
          });
      final reviewsResponse = await http.get(
        reviewsUri,
        headers: _judgeMeHeaders,
      );
      if (productDetails['handle']?.toString() != handle) {
        return;
      }
      if (reviewsResponse.statusCode != 200) {
        reviewsError.value = 'Unable to load customer reviews.';
        debugPrint('Judge.me reviews status: ${reviewsResponse.statusCode}');
        debugPrint('Judge.me reviews response: ${reviewsResponse.body}');
        return;
      }
      debugPrint('JUDGE.ME REVIEWS RESPONSE:\n${reviewsResponse.body}');
      final dynamic reviewsData = jsonDecode(reviewsResponse.body);
      final html = _extractJudgeMeHtml(reviewsData);
      productReviewsHtml.value = html;
      final parsedReviews = _parseJudgeMeReviews(html);
      if (productDetails['handle']?.toString() != handle) {
        return;
      }
      customerReviews.assignAll(parsedReviews);
      debugPrint('Judge.me reviews fetched: ${customerReviews.length}');
      debugPrint('Judge.me total reported: $totalReviews');
      if (customerReviews.isEmpty) {
        reviewsError.value = 'No customer reviews available.';
      }
    } catch (e, stackTrace) {
      reviewsError.value = 'Unable to load customer reviews.';
      debugPrint('Judge.me error: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      isLoadingRating.value = false;
      isLoadingReviews.value = false;
    }
  }

  void selectVariant(Map<String, dynamic> variant) {
    _applySelectedVariant(variant);
  }

  List<Map<String, dynamic>> get shadeOptionValues {
    final productOptions = productDetails['options'] as List? ?? [];
    final shadeOption = productOptions.firstWhereOrNull((option) {
      if (option is! Map) return false;
      final name = option['name']?.toString().trim().toLowerCase() ?? '';
      return name.contains('shade');
    });
    if (shadeOption == null) return [];
    final values = shadeOption['optionValues'] as List? ?? [];
    return values
        .whereType<Map>()
        .map((value) => Map<String, dynamic>.from(value))
        .toList();
  }

  List<String> get shadeNames {
    return shadeOptionValues
        .map((shade) => shade['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }

  List<String> get shades => shadeNames;

  String? getShadeImage(String shadeName) {
    final requestedShade = shadeName.trim().toLowerCase();

    for (final variant in variants) {
      final selectedOptions = variant['selectedOptions'];

      if (selectedOptions is! List) continue;

      for (final option in selectedOptions) {
        if (option is! Map) continue;

        final optionName = (option['name'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

        final optionValue = (option['value'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

        if (optionName.contains('shade') &&
            optionValue == requestedShade) {
          final image = variant['image'];

          if (image is Map) {
            final imageUrl = image['url']?.toString();

            if (imageUrl != null &&
                imageUrl.trim().isNotEmpty) {
              debugPrint(
                '[SHADE IMAGE] SUCCESS | '
                    'Shade: $shadeName | Image: $imageUrl',
              );

              return imageUrl;
            }
          }
        }
      }
    }

    debugPrint(
      '[SHADE IMAGE] NOT FOUND | Shade: $shadeName',
    );

    return null;
  }

  String? shadeImageUrl(String optionName, String optionValue) {
    for (final variant in variants) {
      final options = variant['selectedOptions'] as List? ?? [];
      final matches = options.any((option) {
        if (option is! Map) return false;
        return option['name']?.toString().trim().toLowerCase() ==
                optionName.trim().toLowerCase() &&
            option['value']?.toString().trim().toLowerCase() ==
                optionValue.trim().toLowerCase();
      });
      if (!matches) continue;
      final imageUrl = variant['image']?['url']?.toString() ?? '';
      if (imageUrl.isNotEmpty) {
        return imageUrl;
      }
    }
    return null;
  }

  String _getSelectedOption(String optionName) {
    for (final entry in selectedOptions.entries) {
      if (entry.key.trim().toLowerCase() == optionName.trim().toLowerCase()) {
        return entry.value;
      }
    }
    return '';
  }

  List<Map<String, dynamic>> get optionDefinitions {
    final Map<String, Set<String>> options = {};
    for (final variant in variants) {
      final rawOptions = variant['selectedOptions'] as List? ?? [];
      for (final rawOption in rawOptions) {
        if (rawOption is! Map) continue;
        final name = rawOption['name']?.toString() ?? '';
        final value = rawOption['value']?.toString() ?? '';
        if (name.isEmpty || value.isEmpty) continue;
        options.putIfAbsent(name, () => <String>{});
        options[name]!.add(value);
      }
    }
    return options.entries.map((entry) {
      return <String, dynamic>{
        'name': entry.key,
        'values': entry.value.toList(),
      };
    }).toList();
  }

  List<String> optionValues(String optionName) {
    for (final option in optionDefinitions) {
      if (option['name'].toString().toLowerCase() == optionName.toLowerCase()) {
        return List<String>.from(option['values'] as List);
      }
    }
    return [];
  }

  String selectedOptionValue(String optionName) {
    return selectedOptions[optionName] ?? '';
  }

  void selectOption(String optionName, String value) {
    if (!optionValues(optionName).contains(value)) return;
    final updatedOptions = Map<String, String>.from(selectedOptions);
    updatedOptions[optionName] = value;
    Map<String, dynamic>? matchingVariant;
    for (final variant in variants) {
      if (_variantMatches(variant, updatedOptions)) {
        matchingVariant = variant;
        break;
      }
    }
    if (matchingVariant == null) {
      int bestScore = -1;
      for (final variant in variants) {
        if (variant['availableForSale'] != true) continue;
        final variantOptions = _variantOptionsMap(variant);
        if (variantOptions[optionName] != value) {
          continue;
        }
        int score = 0;
        for (final entry in updatedOptions.entries) {
          if (variantOptions[entry.key] == entry.value) {
            score++;
          }
        }
        if (score > bestScore) {
          bestScore = score;
          matchingVariant = variant;
        }
      }
    }
    if (matchingVariant != null) {
      _applySelectedVariant(matchingVariant);
    }
  }

  bool _variantMatches(
    Map<String, dynamic> variant,
    Map<String, String> requestedOptions,
  ) {
    final variantOptions = _variantOptionsMap(variant);
    for (final entry in requestedOptions.entries) {
      if (variantOptions[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }

  Map<String, String> _variantOptionsMap(Map<String, dynamic> variant) {
    final result = <String, String>{};
    final rawOptions = variant['selectedOptions'] as List? ?? [];
    for (final option in rawOptions) {
      if (option is! Map) continue;
      final name = option['name']?.toString() ?? '';
      final value = option['value']?.toString() ?? '';
      if (name.isNotEmpty) {
        result[name] = value;
      }
    }
    return result;
  }

  void _applySelectedVariant(Map<String, dynamic> variant) {
    selectedVariant.value = variant;
    selectedOptions.assignAll(_variantOptionsMap(variant));
    final variantImage = variant['image']?['url']?.toString() ?? '';
    if (variantImage.isNotEmpty) {
      final index = productImages.indexOf(variantImage);
      if (index >= 0) {
        currentIndex.value = index;
      } else {
        productImages.insert(0, variantImage);
        currentIndex.value = 0;
      }
    }
  }

  String get productName =>
      productDetails['title']?.toString() ??
      product['name']?.toString() ??
      'Product';
  String get description => productDetails['description']?.toString() ?? '';
  String get descriptionHtml =>
      productDetails['descriptionHtml']?.toString() ?? '';
  String get currencyCode =>
      selectedVariant.value?['price']?['currencyCode']?.toString() ?? 'USD';
  String get price {
    final variantPrice = selectedVariant.value?['price']?['amount']?.toString();
    if (variantPrice != null && variantPrice.isNotEmpty) {
      return variantPrice;
    }
    return product['price']?.toString() ?? '0.00';
  }

  String get currentProductId =>
      productDetails['id']?.toString() ?? product['id']?.toString() ?? '';
  String get currentProductImage {
    if (productImages.isNotEmpty) {
      final index = currentIndex.value;
      if (index >= 0 && index < productImages.length) {
        return productImages[index];
      }
    }
    return productDetails['featuredImage']?['url']?.toString() ??
        product['image']?.toString() ??
        '';
  }

  bool get isAvailable {
    if (selectedVariant.value != null) {
      return selectedVariant.value!['availableForSale'] == true;
    }
    return productDetails['availableForSale'] == true;
  }

  Map<String, dynamic> get wishlistProductData {
    return <String, dynamic>{
      ...product,
      'id': currentProductId,
      'name': productName,
      'title': productName,
      'handle':
          productDetails['handle']?.toString() ??
          product['handle']?.toString() ??
          '',
      'image': currentProductImage,
      'price': price,
      'currencyCode': currencyCode,
    };
  }

  @override
  void onInit() {
    super.onInit();
    fetchShippingInfo();
    checkLoginStatus();
    wishlistController = Get.find<Wishlistcontroller>();
    if (!Get.isRegistered<Cartcontroller>()) {
      Get.put(Cartcontroller(), permanent: true);
    }
  }

  void checkLoginStatus() {
    isLoggedIn.value = AuthSessionHelper.isLoggedIn();
  }

  void setProduct(Map<String, String> newProduct) {
    product = Map<String, dynamic>.from(newProduct);
    productRating.value = 0.0;
    productReviewCount.value = 0;
    customerReviews.clear();
    productReviewsHtml.value = '';
    reviewsError.value = '';
    isLoadingRating.value = false;
    isLoadingReviews.value = false;
    final productId = product['id']?.toString() ?? '';
    isWishlisted.value =
        productId.isNotEmpty &&
        wishlistController.isProductInAnyWishlist(productId);
    currentIndex.value = 0;
    quantity.value = 1;
    isExpanded.value = false;
    productDetails.clear();
    productImages.clear();
    variants.clear();
    selectedOptions.clear();
    recommendedProducts.clear();
    selectedVariant.value = null;
    productError.value = '';
    fetchProductDetails();
  }

  Future<void> fetchProductDetails() async {
    final handle = product['handle']?.toString() ?? '';
    if (handle.isEmpty) {
      productError.value = 'This product has no Shopify handle.';
      return;
    }
    isLoadingProduct.value = true;
    productError.value = '';
    try {
      final response = await ShopifyCollectionService.queryTokenless(
        _productDetailsQuery,
        variables: {'handle': handle},
      );
      if (product['handle']?.toString() != handle) {
        return;
      }
      final rawProduct = response['product'];
      if (rawProduct is! Map) {
        productError.value = 'Product not found in Shopify.';
        return;
      }
      final productData = Map<String, dynamic>.from(rawProduct);
      productDetails.assignAll(productData);
      final loadedImages = <String>[];
      final imageNodes = productData['images']?['nodes'] as List? ?? [];
      for (final rawImage in imageNodes) {
        if (rawImage is! Map) continue;
        final url = rawImage['url']?.toString() ?? '';
        if (url.isNotEmpty && !loadedImages.contains(url)) {
          loadedImages.add(url);
        }
      }
      final featuredImage =
          productData['featuredImage']?['url']?.toString() ?? '';
      if (featuredImage.isNotEmpty && !loadedImages.contains(featuredImage)) {
        loadedImages.insert(0, featuredImage);
      }
      productImages.assignAll(loadedImages);

      final rawVariants = productData['variants']?['nodes'] as List? ?? [];

      debugPrint('========== VARIANT IMAGE DEBUG ==========');
      debugPrint('Total variants received: ${rawVariants.length}');

      for (final rawVariant in rawVariants) {
        if (rawVariant is! Map) continue;

        final variant = Map<String, dynamic>.from(rawVariant);
        final selectedOptions = variant['selectedOptions'] as List? ?? [];
        final image = variant['image'];

        final shade = selectedOptions.firstWhere(
              (option) =>
          option is Map &&
              (option['name']?.toString().toLowerCase().contains('shade') ??
                  false),
          orElse: () => <String, dynamic>{},
        );

        debugPrint(
          '[VARIANT IMAGE] '
              'Title: ${variant['title']} | '
              'Shade: ${shade is Map ? shade['value'] : null} | '
              'Image: ${image is Map ? image['url'] : null}',
        );
      }
      debugPrint('=========================================');

      variants.assignAll(
        rawVariants
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(),
      );

      final firstAvailable = variants.firstWhereOrNull(
        (variant) => variant['availableForSale'] == true,
      );
      final initialVariant =
          firstAvailable ?? (variants.isNotEmpty ? variants.first : null);
      if (initialVariant != null) {
        _applySelectedVariant(initialVariant);
      }
      isWishlisted.value = wishlistController.isProductInAnyWishlist(
        currentProductId,
      );
      fetchProductRating();
      currentIndex.value = 0;
      await fetchRecommendations();
    } catch (e, stackTrace) {
      productError.value = 'Unable to load product details.';
      debugPrint('Product details error: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      isLoadingProduct.value = false;
    }
  }

  void selectImage(int index) {
    if (index >= 0 && index < productImages.length) {
      currentIndex.value = index;
    }
  }

  Future<void> fetchRecommendations() async {
    final productId = productDetails['id']?.toString() ?? '';
    if (productId.isEmpty) return;
    isLoadingRecommendations.value = true;
    try {
      final response = await ShopifyCollectionService.queryTokenless(
        _recommendationsQuery,
        variables: {'productId': productId},
      );
      final rawProducts = response['productRecommendations'] as List? ?? [];
      recommendedProducts.assignAll(
        rawProducts
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(),
      );
    } catch (e, stackTrace) {
      recommendedProducts.clear();
      debugPrint('Recommendations error: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      isLoadingRecommendations.value = false;
    }
  }

  Future<void> addCurrentProductToCart() async {
    if (_isAddingToCart) return;
    _isAddingToCart = true;
    try {
      final variant = selectedVariant.value;
      if (variant == null) {
        AppSnackbar.error('Please select a product variant.');
        return;
      }
      if (variant['availableForSale'] != true) {
        AppSnackbar.error('This variant is currently unavailable.');
        return;
      }
      final variantId = variant['id']?.toString() ?? '';
      if (variantId.isEmpty) {
        AppSnackbar.error('Shopify variant ID is missing.');
        return;
      }
      final priceData = variant['price'] as Map? ?? {};
      final shade = _getSelectedOption('Shade');
      final length = _getSelectedOption('Length');
      final texture = _getSelectedOption('Texture');
      final hairType = _getSelectedOption('Hair Type');
      final cartController = Get.find<Cartcontroller>();
      await cartController.addToCart(
        product: wishlistProductData,
        shade: shade,
        length: length,
        hairType: hairType,
        texture: texture,
        quantity: quantity.value,
        variantId: variantId,
        variantPrice: priceData['amount']?.toString() ?? '0.00',
        currencyCode: priceData['currencyCode']?.toString() ?? 'USD',
      );
    } catch (e, stackTrace) {
      debugPrint('Add to cart error: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isAddingToCart = false;
    }
  }

  void addCurrentProductToWishlist(String wishlistId) {
    if (currentProductId.isEmpty) {
      AppSnackbar.error('Product details are not available yet.');
      return;
    }
    wishlistController.addProductToWishlist(wishlistId, wishlistProductData);
    isWishlisted.value = wishlistController.isProductInAnyWishlist(
      currentProductId,
    );
  }

  void toggleWishlist() {
    if (currentProductId.isEmpty) return;
    wishlistController.toggleWishlist(wishlistProductData);
    isWishlisted.value = wishlistController.isProductInAnyWishlist(
      currentProductId,
    );
  }

  void increaseQty() {
    quantity.value++;
  }

  void decreaseQty() {
    if (quantity.value > 1) {
      quantity.value--;
    }
  }

  void toggleExpanded() {
    isExpanded.value = !isExpanded.value;
  }
}
