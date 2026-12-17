import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:developer';
import 'package:get_storage/get_storage.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';

class Cartcontroller extends GetxController {
  final GetStorage _storage = GetStorage();
  final RxList<Map<String, dynamic>> cartItems = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> recommendedProducts = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingRecommendations = false.obs;
  final RxBool isLoading = false.obs;
  final RxBool isUpdating = false.obs;
  final RxString cartError = ''.obs;
  final RxString checkoutUrl = ''.obs;
  final GlobalKey<FormState> addressFormKey = GlobalKey<FormState>();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final addressController = TextEditingController();
  final apartmentController = TextEditingController();
  final cityController = TextEditingController();
  final provinceController = TextEditingController();
  final postalCodeController = TextEditingController();
  final phoneController = TextEditingController();
  final RxString selectedCountryCode = 'US'.obs;
  final RxBool isAddressFormOpen = false.obs;
  final RxBool isCalculatingShipping = false.obs;
  final RxBool hasDeliveryAddress = false.obs;
  final RxString shippingError = ''.obs;
  final RxMap<String, dynamic> confirmedDeliveryAddress =
      <String, dynamic>{}.obs;

  final RxBool isCartRefreshSuccessful = false.obs;
  void _cartLog(String message, {Object? error, StackTrace? stackTrace}) {
    log(
      '[CART QA] $message',
      name: 'MaliaCart',
      error: error,
      stackTrace: stackTrace,
    );
  }
  final RxList<Map<String, dynamic>> deliveryGroups = <Map<String, dynamic>>[].obs;
  static const String _replaceDeliveryAddressMutation = r'''
  mutation ReplaceDeliveryAddress(
    $cartId: ID!,
    $addresses: [CartSelectableAddressInput!]!
  ) {
    cartDeliveryAddressesReplace(
      cartId: $cartId,
      addresses: $addresses
    ) {
      cart {
        id
      }
      userErrors {
        field
        message
      }
      warnings {
        code
        message
      }
    }
  }
''';
  double _subtotal = 0;
  double _total = 0;
  String _currencyCode = 'USD';
  final RxInt _cartSummaryVersion = 0.obs;
  double get subtotal {
    _cartSummaryVersion.value;
    return _subtotal;
  }
  double get total {
    _cartSummaryVersion.value;
    return _total;
  }
  String get currencyCode {
    _cartSummaryVersion.value;
    return _currencyCode;
  }
  int get totalQuantity {
    _cartSummaryVersion.value;
    return cartItems.fold<int>(
      0,
      (sum, item) => sum + ((item['quantity'] as num?)?.toInt() ?? 0),
    );
  }
  void _notifyCartSummaryChanged() {
    _cartSummaryVersion.value++;
  }
  String get _cartId => _storage.read<String>('malia_shopify_cart_id') ?? '';
  static const String _createCartMutation = r'''
      mutation CreateCart($input: CartInput!) {
        cartCreate(input: $input) {
          cart {
            id
            checkoutUrl
          }
          userErrors {
            field
            message
          }
        }
      }
    ''';
  static const String _addLinesMutation = r'''
      mutation AddCartLines(
        $cartId: ID!,
        $lines: [CartLineInput!]!
      ) {
        cartLinesAdd(cartId: $cartId, lines: $lines) {
          cart {
            id
          }
          userErrors {
            field
            message
          }
        }
      }
    ''';
  static const String _updateLinesMutation = r'''
      mutation UpdateCartLines(
        $cartId: ID!,
        $lines: [CartLineUpdateInput!]!
      ) {
        cartLinesUpdate(cartId: $cartId, lines: $lines) {
          cart {
            id
          }
          userErrors {
            field
            message
          }
        }
      }
    ''';
  static const String _removeLinesMutation = r'''
      mutation RemoveCartLines(
        $cartId: ID!,
        $lineIds: [ID!]!
      ) {
        cartLinesRemove(cartId: $cartId, lineIds: $lineIds) {
          cart {
            id
          }
          userErrors {
            field
            message
          }
        }
      }
    ''';
  static const String _applyDiscountMutation = r'''
mutation CartDiscountCodesUpdate(
  $cartId: ID!,
  $discountCodes: [String!]!
) {
  cartDiscountCodesUpdate(
    cartId: $cartId,
    discountCodes: $discountCodes
  ) {
    cart {
      id
      discountCodes {
        code
        applicable
      }
      cost {
        subtotalAmount {
          amount
          currencyCode
        }
        totalAmount {
          amount
          currencyCode
        }
      }
    }
    userErrors {
      field
      message
    }
    warnings {
      code
      message
    }
  }
}
''';
  final RxBool isApplyingPromoCode = false.obs;
  Future<bool> applyPromoCode(String code) async {
    final promoCode = code.trim();
    if (promoCode.isEmpty) {
      cartError.value = 'Please enter a promo code';
      return false;
    }
    if (_cartId.isEmpty) {
      cartError.value = 'Your cart is empty';
      return false;
    }
    try {
      isApplyingPromoCode.value = true;
      cartError.value = '';
      final response = await ShopifyCollectionService.queryTokenless(
        _applyDiscountMutation,
        variables: {
          'cartId': _cartId,
          'discountCodes': [promoCode],
        },
      );
      final result = response['cartDiscountCodesUpdate'];
      if (result == null) {
        throw Exception('Unable to apply promo code');
      }
      _checkUserErrors(result, 'Apply promo code');
      final cart = result['cart'];
      if (cart == null) {
        throw Exception('Shopify did not return the updated cart');
      }
      final codes = (cart['discountCodes'] as List<dynamic>? ?? []);
      final appliedCode = codes.cast<Map<String, dynamic>?>().firstWhere(
        (item) =>
            item?['code']?.toString().toLowerCase() == promoCode.toLowerCase(),
        orElse: () => null,
      );
      if (appliedCode == null || appliedCode['applicable'] != true) {
        cartError.value = 'This promo code is not applicable to your cart';
        await loadCart();
        return false;
      }
      await loadCart();
      return true;
    } catch (e) {
      cartError.value = _errorMessage(e);
      return false;
    } finally {
      isApplyingPromoCode.value = false;
    }
  }
  Future<bool> removePromoCode() async {
    try {
      cartError.value = '';
      const mutation = r'''
      mutation RemovePromoCode($cartId: ID!, $discountCodes: [String!]!) {
        cartDiscountCodesUpdate(
          cartId: $cartId,
          discountCodes: $discountCodes
        ) {
          cart {
            id
            discountCodes {
              code
              applicable
            }
          }
          userErrors {
            field
            message
          }
        }
      }
    ''';
      final response = await ShopifyCollectionService.queryTokenless(
        mutation,
        variables: {'cartId': _cartId, 'discountCodes': <String>[]},
      );
      final result = response['cartDiscountCodesUpdate'];
      if (result == null) {
        throw Exception('Shopify did not return a discount update.');
      }
      _checkUserErrors(result, 'Remove promo code');
      await loadCart();
      return true;
    } catch (e) {
      cartError.value = _errorMessage(e);
      return false;
    }
  }
  static const String _cartQuery = r'''
      query GetCart($cartId: ID!) {
        cart(id: $cartId) {
          id
          checkoutUrl
          totalQuantity
          discountCodes {
            code
            applicable
          }
          cost {
            subtotalAmount {
              amount
              currencyCode
            }
            totalAmount {
              amount
              currencyCode
            }
          }
          delivery {
            addresses(selected: true) {
              id
              selected
              address {
                ... on CartDeliveryAddress {
                  firstName
                  lastName
                  company
                  address1
                  address2
                  city
                  provinceCode
                  zip
                  countryCode
                  phone
                }
              }
            }
          }
          deliveryGroups(first: 10) {
            nodes {
              id
              deliveryOptions {
                handle
                title
                code
                description
                deliveryMethodType
                estimatedCost {
                  amount
                  currencyCode
                } 
              }
              selectedDeliveryOption {
                handle
                title
                estimatedCost {
                  amount
                  currencyCode
                }
              }
            }
          }
          lines(first: 100) {
            nodes {
              id
              quantity
              attributes {
                key
                value
              }
              merchandise {
                ... on ProductVariant {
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
                  product {
                    id
                    title
                    handle
                    featuredImage {
                      url
                      altText
                    }
                  }
                  image {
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
  Future<void> calculateShipping() async {
    if (isCalculatingShipping.value) return;
    if (!(addressFormKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_cartId.isEmpty) {
      AppSnackbar.error('Your cart is unavailable.');
      return;
    }
    isCalculatingShipping.value = true;
    shippingError.value = '';
    try {
      final response = await ShopifyCollectionService.query(
        _replaceDeliveryAddressMutation,
        variables: {
          'cartId': _cartId,
          'addresses': [
            {
              'selected': true,
              'oneTimeUse': true,
              'address': {
                'deliveryAddress': {
                  'firstName': firstNameController.text.trim(),
                  'lastName': lastNameController.text.trim(),
                  'address1': addressController.text.trim(),
                  'address2': apartmentController.text.trim(),
                  'city': cityController.text.trim(),
                  'provinceCode': provinceController.text.trim(),
                  'zip': postalCodeController.text.trim(),
                  'countryCode': selectedCountryCode.value,
                  'phone': phoneController.text.trim(),
                },
              },
            },
          ],
        },
      );
      final result = response['cartDeliveryAddressesReplace'];
      _checkUserErrors(result, 'Add delivery address');
      hasDeliveryAddress.value = true;
      await loadCart(showLoader: false);
      if (deliveryGroups.isEmpty) {
        shippingError.value = 'No shipping options are available for this address.';
      }
    } catch (e) {
      shippingError.value = _errorMessage(e);
      AppSnackbar.error(shippingError.value);
    } finally {
      isCalculatingShipping.value = false;
    }
  }
  bool matchesConfirmedDeliveryAddress(
      Map<String, dynamic> savedAddress,
      ) {
    if (!isCartRefreshSuccessful.value ||
        !hasDeliveryAddress.value ||
        confirmedDeliveryAddress.isEmpty ||
        cartError.value.isNotEmpty ||
        cartItems.isEmpty) {
      return false;
    }

    String normalize(dynamic value) {
      return (value ?? '').toString().trim().toLowerCase();
    }

    String normalizePhone(dynamic value) {
      return (value ?? '')
          .toString()
          .replaceAll(RegExp(r'\D'), '');
    }

    final countryCodeV2 =
    normalize(savedAddress['countryCodeV2']);

    final countryCode = countryCodeV2.isNotEmpty
        ? countryCodeV2
        : normalize(savedAddress['countryCode']);

    final expectedAddress = <String, dynamic>{
      ...savedAddress,
      'countryCode': countryCode,
    };

    const requiredFields = [
      'firstName',
      'lastName',
      'address1',
      'city',
      'zip',
      'countryCode',
      'phone',
    ];

    if (!requiredFields.every(
          (key) => normalize(expectedAddress[key]).isNotEmpty,
    )) {
      return false;
    }

    const verificationFields = [
      'firstName',
      'lastName',
      'company',
      'address1',
      'address2',
      'city',
      'provinceCode',
      'zip',
      'countryCode',
    ];

    final addressMatches = verificationFields.every(
          (key) =>
      normalize(confirmedDeliveryAddress[key]) ==
          normalize(expectedAddress[key]),
    );

    final expectedPhone =
    normalizePhone(expectedAddress['phone']);

    final phoneMatches = expectedPhone.isNotEmpty &&
        normalizePhone(confirmedDeliveryAddress['phone']) ==
            expectedPhone;

    return addressMatches && phoneMatches;
  }
  Future<bool> applySavedDeliveryAddress(
      Map<String, dynamic> savedAddress,
      ) async {
    _cartLog(
      '[CART ADDRESS QA] ========== APPLY ADDRESS START ==========',
    );

    if (isCalculatingShipping.value ||
        isUpdating.value ||
        isLoading.value ||
        isApplyingPromoCode.value) {
      _cartLog(
        '[CART ADDRESS QA] Blocked: Another cart operation is running.',
      );
      return false;
    }

    if (_cartId.isEmpty || cartItems.isEmpty) {
      _cartLog('[CART ADDRESS QA] Blocked: Cart is empty.');

      AppSnackbar.error('Your cart is empty.');
      return false;
    }

    String read(String key) {
      return savedAddress[key]?.toString().trim() ?? '';
    }

    final addressId = read('id');

    final countryCode = read('countryCodeV2').isNotEmpty
        ? read('countryCodeV2').toUpperCase()
        : read('countryCode').toUpperCase();

    final provinceCode = read('provinceCode');

    final deliveryAddress = <String, dynamic>{
      'firstName': read('firstName'),
      'lastName': read('lastName'),
      'company': read('company'),
      'address1': read('address1'),
      'address2': read('address2'),
      'city': read('city'),
      'provinceCode': provinceCode,
      'zip': read('zip'),
      'countryCode': countryCode,
      'phone': read('phone'),
    };

    _cartLog(
      '[CART ADDRESS QA] Saved address ID available: '
          '${addressId.isNotEmpty}',
    );

    _cartLog('[CART ADDRESS QA] Country code: $countryCode');

    _cartLog(
      '[CART ADDRESS QA] Province code available: '
          '${provinceCode.isNotEmpty}',
    );

    final requiredFields = [
      'firstName',
      'lastName',
      'address1',
      'city',
      'zip',
      'countryCode',
      'phone',
    ];

    final isValid = addressId.isNotEmpty &&
        requiredFields.every(
              (key) => deliveryAddress[key].toString().isNotEmpty,
        ) &&
        RegExp(r'^[A-Z]{2}$').hasMatch(countryCode) &&
        (countryCode != 'US' || provinceCode.isNotEmpty);

    if (!isValid) {
      _cartLog('[CART ADDRESS QA] Address validation failed.');

      AppSnackbar.error(
        'Please update your incomplete delivery address.',
      );

      return false;
    }

    deliveryAddress.removeWhere(
          (key, value) => value.toString().trim().isEmpty,
    );

    final stopwatch = Stopwatch()..start();

    final currentCartId = _cartId;
    final previousItemCount = cartItems.length;
    final previousQuantity = totalQuantity;

    try {
      isCalculatingShipping.value = true;
      isUpdating.value = true;

      shippingError.value = '';
      hasDeliveryAddress.value = false;
      confirmedDeliveryAddress.clear();

      _cartLog('[CART ADDRESS QA] Address validation: PASSED');
      _cartLog('[CART ADDRESS QA] Loading state: true');
      _cartLog(
        '[CART ADDRESS QA] Calling cartDeliveryAddressesReplace',
      );

      final response =
      await ShopifyCollectionService.queryTokenless(
        _replaceDeliveryAddressMutation,
        variables: {
          'cartId': currentCartId,
          'addresses': [
            {
              'selected': true,
              'oneTimeUse': true,
              'address': {
                'deliveryAddress': deliveryAddress,
              },
            },
          ],
        },
      );

      final result = response['cartDeliveryAddressesReplace'];

      _checkUserErrors(result, 'Apply delivery address');

      if (result['cart'] is! Map ||
          result['cart']['id']?.toString() != currentCartId) {
        throw Exception(
          'Shopify did not confirm the updated cart.',
        );
      }

      final warnings = result['warnings'] as List? ?? [];

      _cartLog(
        '[CART ADDRESS QA] Shopify warnings: ${warnings.length}',
      );

      _cartLog(
        '[CART ADDRESS QA] Shopify address mutation completed.',
      );

      _cartLog('[CART ADDRESS QA] Refreshing Shopify cart.');

      await loadCart(showLoader: false);

      if (!isCartRefreshSuccessful.value ||
          cartError.value.isNotEmpty ||
          _cartId != currentCartId) {
        throw Exception(
          'Unable to verify the updated Shopify cart.',
        );
      }

      final correctAddress =
      matchesConfirmedDeliveryAddress(deliveryAddress);
      final availableShippingOptions = deliveryGroups.fold<int>(
        0,
            (sum, group) {
          final options = group['deliveryOptions'] as List? ?? [];
          return sum + options.length;
        },
      );

      _cartLog(
        '[CART ADDRESS QA] ========== ADDRESS VALIDATION ==========',
      );

      _cartLog(
        '[CART ADDRESS QA] Correct delivery address: $correctAddress',
      );

      _cartLog(
        '[CART ADDRESS QA] Cart items before: $previousItemCount',
      );

      _cartLog(
        '[CART ADDRESS QA] Cart items after: ${cartItems.length}',
      );

      _cartLog(
        '[CART ADDRESS QA] Item count unchanged: '
            '${previousItemCount == cartItems.length}',
      );

      _cartLog(
        '[CART ADDRESS QA] Quantity unchanged: '
            '${previousQuantity == totalQuantity}',
      );

      _cartLog(
        '[CART ADDRESS QA] Delivery groups: ${deliveryGroups.length}',
      );

      _cartLog(
        '[CART ADDRESS QA] Available shipping options: '
            '$availableShippingOptions',
      );

      _cartLog(
        '[CART ADDRESS QA] Checkout URL available: '
            '${checkoutUrl.value.isNotEmpty}',
      );

      _cartLog('[CART ADDRESS QA] Subtotal: $subtotal');
      _cartLog('[CART ADDRESS QA] Total: $total');

      if (!correctAddress) {
        throw Exception(
          'Shopify delivery address verification failed.',
        );
      }

      if (previousItemCount != cartItems.length ||
          previousQuantity != totalQuantity) {
        throw Exception(
          'Cart contents changed. Please review your cart.',
        );
      }

      if (availableShippingOptions == 0) {
        _cartLog(
          '[CART ADDRESS QA] WARNING: No shipping options returned.',
        );

        shippingError.value =
        'Shipping options will need to be confirmed at checkout.';
      }

      _cartLog(
        '[CART ADDRESS QA] Total execution time: '
            '${stopwatch.elapsedMilliseconds}ms',
      );

      _cartLog(
        '[CART ADDRESS QA] ========== APPLY ADDRESS SUCCESS ==========',
      );

      return true;
    } catch (e) {
      hasDeliveryAddress.value = false;
      confirmedDeliveryAddress.clear();

      shippingError.value =
      'Unable to confirm your delivery address. Please try again.';

      _cartLog(
        '[CART ADDRESS QA] Failed: ${e.runtimeType}',
      );

      _cartLog(
        '[CART ADDRESS QA] ========== APPLY ADDRESS FAILED ==========',
      );

      AppSnackbar.error(shippingError.value);

      return false;
    } finally {
      stopwatch.stop();

      isCalculatingShipping.value = false;
      isUpdating.value = false;

      _cartLog('[CART ADDRESS QA] Loading state: false');
    }
  }
  static const String _cartRecommendationsQuery = r'''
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
        variants(first: 10) {
          nodes {
            id
            availableForSale
            price {
              amount
              currencyCode
            }
          }
        }
      }
    }
  ''';
  Future<void> fetchCartRecommendations() async {
    isLoadingRecommendations.value = true;
    try {
      if (cartItems.isEmpty) {
        await fetchFallbackRecommendations();
        return;
      }
      final cartProductIds = cartItems.map((item) => item['id']?.toString() ?? '').where((id) => id.isNotEmpty).toSet();
      final results = <Map<String, dynamic>>[];
      final seenIds = <String>{...cartProductIds};
      for (final cartItem in cartItems.toList()) {
        final productId = cartItem['id']?.toString() ?? '';
        if (productId.isEmpty) continue;
        try {
          final response = await ShopifyCollectionService.query(
            _cartRecommendationsQuery,
            variables: {'productId': productId},
          );
          final rawProducts = response['productRecommendations'] as List? ?? [];
          for (final rawProduct in rawProducts) {
            if (rawProduct is! Map) continue;
            final product = Map<String, dynamic>.from(rawProduct);
            final id = product['id']?.toString() ?? '';
            if (id.isEmpty || seenIds.contains(id)) continue;
            if (product['availableForSale'] != true) continue;
            final variantsData = product['variants'] as Map? ?? {};
            final variants = variantsData['nodes'] as List? ?? [];
            Map<String, dynamic>? availableVariant;
            for (final rawVariant in variants) {
              if (rawVariant is! Map) continue;
              final variant = Map<String, dynamic>.from(rawVariant);
              if (variant['availableForSale'] == true) {
                availableVariant = variant;
                break;
              }
            }
            if (availableVariant == null) continue;
            final variantPrice = availableVariant['price'] as Map? ?? {};
            final priceRange = product['priceRange'] as Map? ?? {};
            final minimumPrice = priceRange['minVariantPrice'] as Map? ?? {};
            final image = product['featuredImage'] as Map? ?? {};
            results.add({
              'id': id,
              'name': product['title']?.toString() ?? '',
              'title': product['title']?.toString() ?? '',
              'handle': product['handle']?.toString() ?? '',
              'image': image['url']?.toString() ?? '',
              'variantId': availableVariant['id']?.toString() ?? '',
              'price': variantPrice['amount']?.toString() ?? minimumPrice['amount']?.toString() ?? '0.00',
              'currencyCode': variantPrice['currencyCode']?.toString() ?? minimumPrice['currencyCode']?.toString() ?? _currencyCode,
            });
            seenIds.add(id);
            if (results.length >= 10) break;
          }
        } catch (e, stackTrace) {}
        if (results.length >= 10) break;
      }
      if (results.isNotEmpty) {
        recommendedProducts.assignAll(results.take(10).toList());
      } else {
        await fetchFallbackRecommendations();
      }
    } catch (e, stackTrace) {
      await fetchFallbackRecommendations();
    } finally {
      isLoadingRecommendations.value = false;
    }
  }
  @override
  void onInit() {
    super.onInit();
    loadCart();
  }
  String _errorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
  void _checkUserErrors(dynamic result, String operation) {
    if (result is! Map) {
      throw Exception('$operation returned an invalid Shopify response.');
    }
    final errors = result['userErrors'] as List? ?? [];
    if (errors.isNotEmpty) {
      for (final error in errors) {
        if (error is Map) {}
      }
      final messages = errors.whereType<Map>().map((e) => e['message']?.toString() ?? '').where((e) => e.isNotEmpty).join(', ');
      throw Exception(messages.isEmpty ? '$operation failed.' : messages);
    }
  }
  Future<void> _saveCartId(String id) async {
    await _storage.write('malia_shopify_cart_id', id);
  }
  Future<void> _clearCartId() async {
    await _storage.remove('malia_shopify_cart_id');
  }
  List<Map<String, String>> _buildAttributes({required String shade, required String length, required String hairType, String texture = '',}) {
    final attributes = <Map<String, String>>[];
    if (shade.isNotEmpty) {
      attributes.add({'key': 'Shade', 'value': shade});
    }
    if (length.isNotEmpty) {
      attributes.add({'key': 'Length', 'value': length});
    }
    if (texture.isNotEmpty) {
      attributes.add({'key': 'Texture', 'value': texture});
    } else if (hairType.isNotEmpty) {
      attributes.add({'key': 'Hair Type', 'value': hairType});
    }
    return attributes;
  }
  Future<void> _createCart({required String variantId, required int quantity, required List<Map<String, String>> attributes,}) async {
    _cartLog('Creating new cart | Variant: $variantId | Quantity: $quantity | Attributes: $attributes',);
    _cartLog('Creating cart using TOKENLESS Storefront API');

    try {
      final response = await ShopifyCollectionService.queryTokenless(
        _createCartMutation,
        variables: {
          'input': {
            'lines': [
              {
                'merchandiseId': variantId,
                'quantity': quantity,
                'attributes': attributes,
              },
            ],
          },
        },
      );
      final result = response['cartCreate'];
      _checkUserErrors(result, 'Create cart');
      final cart = result['cart'];
      if (cart is! Map || cart['id'] == null) {
        throw Exception('Shopify did not return a cart ID.');
      }
      final newCartId = cart['id'].toString();
      await _saveCartId(newCartId);
      _cartLog('Cart created successfully | Cart ID saved');
    } catch (e, stackTrace) {
      _cartLog(
        'Cart creation failed',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
  Future<void> addToCart({required Map<String, dynamic> product, required String shade, required String length, String texture = '', required String hairType, required int quantity, required String variantId, required String variantPrice, required String currencyCode,}) async {
    _cartLog(
      'Add to cart started | Product: ${product['name'] ?? product['title']} | Variant: $variantId | Quantity: $quantity',
    );

    if (variantId.isEmpty) {
      _cartLog('Add to cart stopped: Variant ID is missing');
      AppSnackbar.error('Shopify variant ID is missing.');
      return;
    }

    if (quantity < 1) {
      _cartLog('Add to cart stopped: Invalid quantity $quantity');
      AppSnackbar.error('Select a valid quantity.');
      return;
    }

    if (isUpdating.value) {
      _cartLog('Add to cart skipped: Another cart operation is running');
      return;
    }

    isUpdating.value = true;
    cartError.value = '';
    try {
      final attributes = _buildAttributes(
        shade: shade,
        length: length,
        hairType: hairType,
        texture: texture,
      );
      _cartLog('Product attributes: $attributes');

      if (_cartId.isEmpty) {
        _cartLog('No existing cart found. Creating a new cart.');

        await _createCart(
          variantId: variantId,
          quantity: quantity,
          attributes: attributes,
        );
      } else {
        _cartLog('Existing cart found. Adding product to existing cart.');

        _cartLog('Adding product using TOKENLESS Storefront API');

        final response = await ShopifyCollectionService.queryTokenless(
          _addLinesMutation,
          variables: {
            'cartId': _cartId,
            'lines': [
              {
                'merchandiseId': variantId,
                'quantity': quantity,
                'attributes': attributes,
              },
            ],
          },
        );

        final result = response['cartLinesAdd'];
        _checkUserErrors(result, 'Add product to cart');

        _cartLog('Shopify cartLinesAdd completed successfully');
      }

      await loadCart(showLoader: false);

      _cartLog(
        'Add to cart completed | Cart items: ${cartItems.length} | Quantity: $totalQuantity | Subtotal: $_subtotal $_currencyCode',
      );

      AppSnackbar.success(
        'Added to Cart ${product['name'] ?? product['title'] ?? 'Product'} added successfully.',
      );
    } catch (e, stackTrace) {
      cartError.value = _errorMessage(e);

      _cartLog(
        'Add to cart failed',
        error: e,
        stackTrace: stackTrace,
      );

      AppSnackbar.error('Unable to Add Item ${cartError.value}');
    } finally {
      isUpdating.value = false;
      _cartLog('Add to cart operation finished');
    }
  }
  void _clearDeliveryAddressState() {
    confirmedDeliveryAddress.clear();

    hasDeliveryAddress.value = false;

    deliveryGroups.clear();

    shippingError.value = '';

    firstNameController.clear();
    lastNameController.clear();
    addressController.clear();
    apartmentController.clear();
    cityController.clear();
    provinceController.clear();
    postalCodeController.clear();
    phoneController.clear();

    selectedCountryCode.value = 'US';

    _cartLog(
      '[CART ADDRESS QA] Previous delivery address state cleared.',
    );
  }
  Future<void> loadCart({bool showLoader = true}) async {
    isCartRefreshSuccessful.value = false;
    _cartLog('Loading cart | Cart ID exists: ${_cartId.isNotEmpty} | Show loader: $showLoader');
    final cartId = _cartId;
    if (cartId.isEmpty) {
      _clearDeliveryAddressState();
      cartItems.clear();
      recommendedProducts.clear();
      isLoadingRecommendations.value = false;
      checkoutUrl.value = '';
      _subtotal = 0;
      _total = 0;
      _currencyCode = 'USD';
      _notifyCartSummaryChanged();
      return;
    }
    if (showLoader) isLoading.value = true;
    cartError.value = '';
    try {
      final response = await ShopifyCollectionService.queryTokenless(_cartQuery, variables: {'cartId': cartId},);
      final rawCart = response['cart'];
      _cartLog('Shopify cart response received | Cart exists: ${rawCart is Map}');
      if (rawCart is! Map) {
        _clearDeliveryAddressState();
        await _clearCartId();
        cartItems.clear();
        checkoutUrl.value = '';
        _subtotal = 0;
        _total = 0;
        _currencyCode = 'USD';
        _notifyCartSummaryChanged();
        return;
      }
      final cart = Map<String, dynamic>.from(rawCart);
      final deliveryData = cart['delivery'] as Map? ?? {};

      final addresses = deliveryData['addresses'] as List? ?? [];

      confirmedDeliveryAddress.clear();

      final selectedAddresses = addresses
          .whereType<Map>()
          .where((item) => item['selected'] == true)
          .toList();

      if (selectedAddresses.length == 1) {
        final address = selectedAddresses.first['address'];

        if (address is Map && address.isNotEmpty) {
          confirmedDeliveryAddress.assignAll(
            Map<String, dynamic>.from(address),
          );
        }
      }

      hasDeliveryAddress.value =
          confirmedDeliveryAddress.isNotEmpty;

      _cartLog(
        '[CART ADDRESS QA] Shopify selected address count: '
            '${selectedAddresses.length}',
      );

      _cartLog(
        '[CART ADDRESS QA] Confirmed delivery address available: '
            '${hasDeliveryAddress.value}',
      );
      if (hasDeliveryAddress.value) {
        final address = confirmedDeliveryAddress;
        firstNameController.text = address['firstName']?.toString() ?? '';
        lastNameController.text = address['lastName']?.toString() ?? '';
        addressController.text = address['address1']?.toString() ?? '';
        apartmentController.text = address['address2']?.toString() ?? '';
        cityController.text = address['city']?.toString() ?? '';
        provinceController.text = address['provinceCode']?.toString() ?? '';
        postalCodeController.text = address['zip']?.toString() ?? '';
        phoneController.text = address['phone']?.toString() ?? '';
        selectedCountryCode.value = address['countryCode']?.toString() ?? 'US';
      }
      final groupsData = cart['deliveryGroups'] as Map? ?? {};
      final rawGroups = groupsData['nodes'] as List? ?? [];
      deliveryGroups.assignAll(rawGroups.whereType<Map>().map((group) => Map<String, dynamic>.from(group)).toList(),);
      checkoutUrl.value = cart['checkoutUrl']?.toString() ?? '';
      final cost = cart['cost'] as Map? ?? {};
      final subtotalData = cost['subtotalAmount'] as Map? ?? {};
      final totalData = cost['totalAmount'] as Map? ?? {};
      _subtotal = double.tryParse(subtotalData['amount']?.toString() ?? '') ?? 0;
      _total = double.tryParse(totalData['amount']?.toString() ?? '') ?? 0;
      _currencyCode = totalData['currencyCode']?.toString() ?? 'USD';
      final lines = cart['lines'] as Map? ?? {};
      final nodes = lines['nodes'] as List? ?? [];
      final parsedItems = <Map<String, dynamic>>[];
      for (final rawLine in nodes) {
        if (rawLine is! Map) {continue;}
        final line = Map<String, dynamic>.from(rawLine);
        final rawMerchandise = line['merchandise'];
        if (rawMerchandise is! Map) {continue;}
        final variant = Map<String, dynamic>.from(rawMerchandise);
        final rawProduct = variant['product'];
        final product = rawProduct is Map ? Map<String, dynamic>.from(rawProduct) : <String, dynamic>{};
        final variantImage = variant['image'] as Map? ?? {};
        final featuredImage = product['featuredImage'] as Map? ?? {};
        final variantImageUrl = variantImage['url']?.toString().trim() ?? '';
        final featuredImageUrl = featuredImage['url']?.toString().trim() ?? '';
        final imageUrl = variantImageUrl.isNotEmpty ? variantImageUrl : featuredImageUrl;
        final attributes = <String, String>{};
        final rawAttributes = line['attributes'] as List? ?? [];
        for (final attribute in rawAttributes) {
          if (attribute is! Map) continue;
          final key = attribute['key']?.toString() ?? '';
          final value = attribute['value']?.toString() ?? '';
          if (key.isNotEmpty) attributes[key] = value;
        }
        final price = variant['price'] as Map? ?? {};
        final item = <String, dynamic>{
          'lineId': line['id']?.toString() ?? '',
          'id': product['id']?.toString() ?? '',
          'name': product['title']?.toString() ?? '',
          'title': product['title']?.toString() ?? '',
          'handle': product['handle']?.toString() ?? '',
          'image': imageUrl,
          'variantId': variant['id']?.toString() ?? '',
          'variantTitle': variant['title']?.toString() ?? '',
          'price': price['amount']?.toString() ?? '0',
          'currencyCode': price['currencyCode']?.toString() ?? _currencyCode,
          'quantity': (line['quantity'] as num?)?.toInt() ?? 1,
          'availableForSale': variant['availableForSale'] == true,
          'selectedOptions': variant['selectedOptions'] ?? [],
          'shade': attributes['Shade'] ?? '',
          'length': attributes['Length'] ?? '',
          'hairType': attributes['Hair Type'] ?? '',
          'attributes': attributes,
        };
        parsedItems.add(item);
      }
      cartItems.assignAll(parsedItems);
      _notifyCartSummaryChanged();

      isCartRefreshSuccessful.value = true;

      _cartLog(
        '[CART ADDRESS QA] Cart refresh successful: true',
      );
      _cartLog('Cart loaded successfully | Items: ${cartItems.length} | Total quantity: $totalQuantity | Subtotal: $_subtotal | Total: $_total | Currency: $_currencyCode',);
      for (final item in cartItems) {
        _cartLog('Cart item | Name: ${item['name']} | Variant: ${item['variantId']} | Line ID: ${item['lineId']} | Quantity: ${item['quantity']} | Price: ${item['price']}',);
      }
      await fetchCartRecommendations();
    } catch (e, stackTrace) {
      isCartRefreshSuccessful.value = false;
      cartError.value = _errorMessage(e);
      _cartLog('Cart loading failed', error: e, stackTrace: stackTrace,);
    } finally {
      if (showLoader) isLoading.value = false;
    }
  }
  Future<void> addRecommendedProduct(Map<String, dynamic> item) async {
    final variantId = item['variantId']?.toString() ?? '';
    if (variantId.isEmpty) {
      AppSnackbar.error('No available Shopify variant was found.');
      return;
    }
    await addToCart(
      product: item,
      shade: '',
      length: '',
      hairType: '',
      quantity: 1,
      variantId: variantId,
      variantPrice: item['price']?.toString() ?? '0',
      currencyCode: item['currencyCode']?.toString() ?? _currencyCode,
    );
  }
  @override
  void onClose() {
    firstNameController.dispose();
    lastNameController.dispose();
    addressController.dispose();
    apartmentController.dispose();
    cityController.dispose();
    provinceController.dispose();
    postalCodeController.dispose();
    phoneController.dispose();
    super.onClose();
  }
  Future<void> _updateQuantity(int index, int newQuantity) async {
    if (index < 0 || index >= cartItems.length) {
      return;
    }
    if (isUpdating.value) {
      return;
    }
    final lineId = cartItems[index]['lineId']?.toString() ?? '';
    final itemName = cartItems[index]['name']?.toString() ?? 'Unknown';
    if (lineId.isEmpty) {
      AppSnackbar.error('Shopify cart line ID is missing.');
      return;
    }
    isUpdating.value = true;
    try {
      if (newQuantity < 1) {
        await _removeLine(lineId);
        return;
      }
      final response = await ShopifyCollectionService.queryTokenless(
        _updateLinesMutation,
        variables: {
          'cartId': _cartId,
          'lines': [
            {'id': lineId, 'quantity': newQuantity},
          ],
        },
      );
      _checkUserErrors(response['cartLinesUpdate'], 'Update cart quantity');
      await loadCart(showLoader: false);
    } catch (e, stackTrace) {
      AppSnackbar.error(_errorMessage(e));
    } finally {
      isUpdating.value = false;
    }
  }
  Future<void> increaseQuantity(int index) async {
    if (index < 0 || index >= cartItems.length) {
      return;
    }
    final current = (cartItems[index]['quantity'] as num?)?.toInt() ?? 1;
    await _updateQuantity(index, current + 1);
  }
  Future<void> decreaseQuantity(int index) async {
    if (index < 0 || index >= cartItems.length) {
      return;
    }
    final current = (cartItems[index]['quantity'] as num?)?.toInt() ?? 1;
    if (current > 1) {
      await _updateQuantity(index, current - 1);
    } else {}
  }
  Future<void> _removeLine(String lineId) async {
    if (_cartId.isEmpty) {
      throw Exception('Cannot remove item: Shopify cart ID is missing.');
    }
    final response = await ShopifyCollectionService.queryTokenless(
      _removeLinesMutation,
      variables: {
        'cartId': _cartId,
        'lineIds': [lineId],
      },
    );
    _checkUserErrors(response['cartLinesRemove'], 'Remove cart item');
    await loadCart(showLoader: false);
  }
  Future<void> removeFromCart(int index) async {
    if (index < 0 || index >= cartItems.length) return;
    if (isUpdating.value) return;
    final removedItem = Map<String, dynamic>.from(cartItems[index]);
    final lineId = removedItem['lineId']?.toString() ?? '';
    final itemName = removedItem['name']?.toString() ?? 'Item';
    if (lineId.isEmpty || _cartId.isEmpty) {
      AppSnackbar.error('Unable to remove this item.');
      return;
    }
    isUpdating.value = true;
    try {
      final response = await ShopifyCollectionService.queryTokenless(
        _removeLinesMutation,
        variables: {
          'cartId': _cartId,
          'lineIds': [lineId],
        },
      );
      final removeResult = response['cartLinesRemove'];
      if (removeResult == null) {
        throw Exception('Shopify returned an empty remove response.');
      }
      _checkUserErrors(removeResult, 'Remove cart item');
      await loadCart(showLoader: false);
      final itemStillExists = cartItems.any(
        (item) => item['lineId']?.toString() == lineId,
      );
    } catch (e, stackTrace) {
      AppSnackbar.error(_errorMessage(e));
    } finally {
      isUpdating.value = false;
    }
  }
  static const String _fallbackRecommendationsQuery = r'''
    query GetFallbackRecommendations {
      products(first: 10) {
        nodes {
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
          variants(first: 10) {
            nodes {
              id
              availableForSale
              price {
                amount
                currencyCode
              }
            }
          }
        }
      }
    }
  ''';
  Future<void> _debugVariantAccess(String variantId) async {
    const variantQuery = r'''
    query VerifyVariant($id: ID!) {
      node(id: $id) {
        ... on ProductVariant {
          id
          title
          availableForSale
          price {
            amount
            currencyCode
          }
          product {
            id
            title
            handle
          }
          selectedOptions {
            name
            value
          }
        }
      }
    }
  ''';

    _cartLog('========== VARIANT ACCESS TEST ==========');
    _cartLog('Testing variant: $variantId');

    try {
      final response = await ShopifyCollectionService.query(
        variantQuery,
        variables: {'id': variantId},
      );

      final variant = response['node'];

      _cartLog(
        '[TOKEN API] Variant found: ${variant != null}',
      );

      _cartLog('[TOKEN API] Response: $variant');
    } catch (e, stackTrace) {
      _cartLog(
        '[TOKEN API] Verification failed',
        error: e,
        stackTrace: stackTrace,
      );
    }

    try {
      final response =
      await ShopifyCollectionService.queryTokenless(
        variantQuery,
        variables: {'id': variantId},
      );

      final variant = response['node'];

      _cartLog(
        '[TOKENLESS API] Variant found: ${variant != null}',
      );

      _cartLog('[TOKENLESS API] Response: $variant');
    } catch (e, stackTrace) {
      _cartLog(
        '[TOKENLESS API] Verification failed',
        error: e,
        stackTrace: stackTrace,
      );
    }

    _cartLog('========== VARIANT ACCESS TEST END ==========');
  }
  Future<void> fetchFallbackRecommendations() async {
    isLoadingRecommendations.value = true;
    try {
      final response = await ShopifyCollectionService.query(
        _fallbackRecommendationsQuery,
        variables: {},
      );
      final productsData = response['products'] as Map? ?? {};
      final nodes = productsData['nodes'] as List? ?? [];
      final cartProductIds = cartItems.map((item) => item['id']?.toString() ?? '').where((id) => id.isNotEmpty).toSet();
      final results = <Map<String, dynamic>>[];
      final seenIds = <String>{...cartProductIds};
      for (final item in nodes) {
        if (item is! Map) continue;
        final product = Map<String, dynamic>.from(item);
        final id = product['id']?.toString() ?? '';
        if (id.isEmpty || seenIds.contains(id)) continue;
        if (product['availableForSale'] != true) continue;
        final variantsData = product['variants'] as Map? ?? {};
        final variants = variantsData['nodes'] as List? ?? [];
        Map<String, dynamic>? availableVariant;
        for (final rawVariant in variants) {
          if (rawVariant is! Map) continue;
          final variant = Map<String, dynamic>.from(rawVariant);
          if (variant['availableForSale'] == true) {
            availableVariant = variant;
            break;
          }
        }
        if (availableVariant == null) continue;
        final imageData = product['featuredImage'] as Map? ?? {};
        final priceRange = product['priceRange'] as Map? ?? {};
        final minimumPrice = priceRange['minVariantPrice'] as Map? ?? {};
        final variantPrice = availableVariant['price'] as Map? ?? {};
        results.add({
          'id': id,
          'name': product['title']?.toString() ?? '',
          'title': product['title']?.toString() ?? '',
          'handle': product['handle']?.toString() ?? '',
          'image': imageData['url']?.toString() ?? '',
          'variantId': availableVariant['id']?.toString() ?? '',
          'price':
              variantPrice['amount']?.toString() ??
              minimumPrice['amount']?.toString() ??
              '0.00',
          'currencyCode':
              variantPrice['currencyCode']?.toString() ??
              minimumPrice['currencyCode']?.toString() ??
              _currencyCode,
        });
        seenIds.add(id);
        if (results.length >= 10) break;
      }
      recommendedProducts.assignAll(results);
      if (results.isEmpty) {}
    } catch (e, stackTrace) {
      recommendedProducts.clear();
    } finally {
      isLoadingRecommendations.value = false;
    }
  }
}