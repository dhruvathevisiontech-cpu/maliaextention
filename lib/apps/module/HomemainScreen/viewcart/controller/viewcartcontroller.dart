import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:maliaextention/apps/module/cartcontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';

class Viewcartcontroller extends GetxController {
  late Cartcontroller cartController;

  final TextEditingController promoCodeController =
  TextEditingController();

  final RxBool isAddressSelected = false.obs;
  final RxBool isCheckoutLoading = false.obs;
  final RxString animatingLineId = ''.obs;
  final RxBool isApplyingPromoCode = false.obs;
  final RxString appliedPromoCode = ''.obs;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFunctions _functions =
  FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );

  final RxBool isLoggedIn = false.obs;

  final RxBool isLoadingAddresses = false.obs;

  final RxBool isUpdatingShippingAddress = false.obs;

  final RxList<Map<String, dynamic>> shippingAddresses =
      <Map<String, dynamic>>[].obs;

  final Rxn<Map<String, dynamic>> selectedShippingAddress =
  Rxn<Map<String, dynamic>>();

  final RxString selectedShippingAddressId = ''.obs;

  final RxString addressError = ''.obs;

  StreamSubscription<User?>? _authSubscription;

  int _addressRequestId = 0;

  String? _addressCustomerUid;
  void _log(String message) {
    debugPrint('🛒 [VIEW CART] $message');
  }
  void _addressLog(String message) {
    debugPrint('[CART ADDRESS QA] $message');
  }
  void syncShippingAddressConfirmation() {
    if (isClosed || isUpdatingShippingAddress.value) {
      return;
    }

    final user = _auth.currentUser;

    if (user == null ||
        user.isAnonymous ||
        user.uid != _addressCustomerUid ||
        !isLoggedIn.value ||
        isLoadingAddresses.value) {
      isAddressSelected.value = false;
      return;
    }

    if (!cartController.isCartRefreshSuccessful.value ||
        cartController.cartError.value.isNotEmpty) {
      isAddressSelected.value = false;
      return;
    }
// A newly created address requires explicit confirmation.
    if (_requiresNewAddressConfirmation) {
      isAddressSelected.value = false;

      _addressLog(
        'New address requires manual delivery confirmation.',
      );

      _addressLog(
        'Delivery confirmation checkbox: UNCHECKED',
      );

      return;
    }
    _addressLog(
      '========== RESTORE ADDRESS CONFIRMATION ==========',
    );

    // Restore the Shopify-confirmed address on initial loading.
    if (_shouldRestoreShippingAddress &&
        shippingAddresses.isNotEmpty) {
      _shouldRestoreShippingAddress = false;

      final matchedIndex = shippingAddresses.indexWhere(
            (address) =>
            cartController.matchesConfirmedDeliveryAddress(
              address,
            ),
      );

      _addressLog(
        'Shopify matching saved address index: $matchedIndex',
      );

      if (matchedIndex != -1) {
        final matchedAddress = shippingAddresses[matchedIndex];

        selectedShippingAddress.value = matchedAddress;

        selectedShippingAddressId.value =
            matchedAddress['id']?.toString() ?? '';

        _addressLog(
          'Previously confirmed shipping address restored.',
        );

        _addressLog(
          'Restored shipping address index: $matchedIndex',
        );

        _addressLog(
          'Restored address is customer default: '
              '${matchedAddress['isDefault'] == true}',
        );
      } else {
        _addressLog(
          'No matching Shopify delivery address found.',
        );

        _addressLog(
          'Keeping current saved address selection.',
        );
      }
    }

    final selectedAddress = selectedShippingAddress.value;

    if (selectedAddress == null) {
      isAddressSelected.value = false;
      return;
    }

    final isConfirmed =
    cartController.matchesConfirmedDeliveryAddress(
      selectedAddress,
    );

    isAddressSelected.value = isConfirmed;

    _addressLog(
      'Shopify cart refresh successful: '
          '${cartController.isCartRefreshSuccessful.value}',
    );

    _addressLog(
      'Shopify delivery address available: '
          '${cartController.hasDeliveryAddress.value}',
    );

    _addressLog(
      'Selected address matches Shopify: $isConfirmed',
    );

    _addressLog(
      'Delivery confirmation checkbox: '
          '${isConfirmed ? "CHECKED" : "UNCHECKED"}',
    );

    _addressLog(
      'Shopify cart address confirmation: '
          '${isConfirmed ? "RESTORED" : "PENDING"}',
    );

    _addressLog(
      '========== ADDRESS SYNCHRONIZATION COMPLETE ==========',
    );
  }
  Future<void> loadShippingAddresses() async {
    final user = _auth.currentUser;

    final authenticated =
        user != null && !user.isAnonymous;

    isLoggedIn.value = authenticated;

    final requestId = ++_addressRequestId;

    _addressLog(
      '========== LOAD SHIPPING ADDRESSES START ==========',
    );

    if (user == null || user.isAnonymous) {
      _addressCustomerUid = null;
      _shouldRestoreShippingAddress = true;
      _requiresNewAddressConfirmation = false;

      Get.find<Bottomnavigationcontroller>()
          .pendingCartShippingAddressId.value = '';
      shippingAddresses.clear();
      selectedShippingAddress.value = null;
      selectedShippingAddressId.value = '';
      isAddressSelected.value = false;
      isLoadingAddresses.value = false;
      addressError.value = '';

      _addressLog('Customer type: GUEST');
      _addressLog('Saved address request skipped.');
      _addressLog('Address will be entered at checkout.');

      return;
    }

    final customerUid = user.uid;

    if (_addressCustomerUid != customerUid) {
      // Discard a pending selection when switching customers.
      if (_addressCustomerUid != null) {
        Get.find<Bottomnavigationcontroller>()
            .pendingCartShippingAddressId.value = '';
      }

      shippingAddresses.clear();
      selectedShippingAddress.value = null;
      selectedShippingAddressId.value = '';
      isAddressSelected.value = false;

      _shouldRestoreShippingAddress = true;
      _requiresNewAddressConfirmation = false;
    }

    _addressCustomerUid = customerUid;

    final previousSelectedId =
        selectedShippingAddressId.value;

    final bottomNav =
    Get.find<Bottomnavigationcontroller>();

    final pendingAddressId =
    bottomNav.pendingCartShippingAddressId.value.trim();

    final hasPendingAddress = pendingAddressId.isNotEmpty;

    if (hasPendingAddress) {
      _shouldRestoreShippingAddress = false;
      _requiresNewAddressConfirmation = true;
      isAddressSelected.value = false;

      _addressLog(
        'Newly created address pending: true',
      );

      _addressLog(
        'Automatic address restoration disabled.',
      );
    }

    final stopwatch = Stopwatch()..start();

    bool isCurrentRequest() {
      return !isClosed &&
          requestId == _addressRequestId &&
          _auth.currentUser?.uid == customerUid &&
          _auth.currentUser?.isAnonymous == false;
    }

    try {
      isLoadingAddresses.value = true;
      isAddressSelected.value = false;
      addressError.value = '';

      _addressLog('Customer type: AUTHENTICATED');
      _addressLog('Firebase authentication: VALID');
      _addressLog('Loading state: true');

      _addressLog(
        'Calling Cloud Function: getCustomerAddresses',
      );

      final callable = _functions.httpsCallable(
        'getCustomerAddresses',
      );

      final result = await callable.call();

      if (!isCurrentRequest()) {
        _addressLog('Outdated address response ignored.');
        return;
      }

      final response = Map<String, dynamic>.from(
        result.data as Map,
      );

      if (response['success'] != true) {
        throw Exception(
          'Unable to retrieve saved addresses.',
        );
      }

      final rawAddresses =
          response['addresses'] as List? ?? [];

      final formattedAddresses =
      <Map<String, dynamic>>[];

      final uniqueIds = <String>{};

      for (final rawAddress in rawAddresses) {
        if (rawAddress is! Map) continue;

        final address =
        Map<String, dynamic>.from(rawAddress);

        String read(String key) {
          return address[key]?.toString().trim() ?? '';
        }

        final id = read('id');

        if (id.isEmpty || !uniqueIds.add(id)) {
          continue;
        }

        final firstName = read('firstName');
        final lastName = read('lastName');

        final countryCode =
        read('countryCodeV2').isNotEmpty
            ? read('countryCodeV2').toUpperCase()
            : read('countryCode').toUpperCase();

        final formatted = <String, dynamic>{
          ...address,
          'id': id,
          'firstName': firstName,
          'lastName': lastName,
          'name': '$firstName $lastName'.trim(),
          'company': read('company'),
          'address1': read('address1'),
          'address2': read('address2'),
          'city': read('city'),
          'province': read('province'),
          'provinceCode': read('provinceCode'),
          'zip': read('zip'),
          'country': read('country'),
          'countryCode': countryCode,
          'countryCodeV2': countryCode,
          'phone': read('phone'),
          'isDefault': address['isDefault'] == true,
        };

        formattedAddresses.add(formatted);
      }

      shippingAddresses.assignAll(formattedAddresses);

      _addressLog(
        'Shopify addresses received: ${rawAddresses.length}',
      );

      _addressLog(
        'Available shipping addresses: '
            '${shippingAddresses.length}',
      );

      _addressLog(
        'Unique address count: ${uniqueIds.length}',
      );

      if (shippingAddresses.isEmpty) {
        if (hasPendingAddress) {
          throw Exception(
            'Newly created address is not available yet.',
          );
        }
        selectedShippingAddress.value = null;
        selectedShippingAddressId.value = '';
        isAddressSelected.value = false;

        _addressLog('No saved shipping addresses.');
        _addressLog('Add New Address option required.');

        return;
      }

      final defaultIndex = shippingAddresses.indexWhere(
            (address) => address['isDefault'] == true,
      );

      final previousIndex = shippingAddresses.indexWhere(
            (address) =>
        address['id']?.toString() == previousSelectedId,
      );

      // Find the exact address returned by Shopify after creation.
      final newAddressIndex = hasPendingAddress
          ? shippingAddresses.indexWhere(
            (address) =>
        address['id']?.toString() == pendingAddressId,
      )
          : -1;

      if (hasPendingAddress) {
        _addressLog(
          'Newly created address found: ${newAddressIndex != -1}',
        );

        if (newAddressIndex == -1) {
          _addressLog(
            'New address not available in Shopify address list.',
          );

          throw Exception(
            'Newly created address could not be retrieved.',
          );
        }
      }

// Selection priority:
// 1. Newly created address
// 2. Previously selected address
// 3. Customer default address
// 4. First available address
      final selectedIndex = newAddressIndex != -1
          ? newAddressIndex
          : previousIndex != -1
          ? previousIndex
          : defaultIndex != -1
          ? defaultIndex
          : 0;

      final selected = Map<String, dynamic>.from(
        shippingAddresses[selectedIndex],
      );

      selectedShippingAddress.value = selected;

      selectedShippingAddressId.value =
          selected['id']?.toString() ?? '';
      if (newAddressIndex != -1) {
        _shouldRestoreShippingAddress = false;
        _requiresNewAddressConfirmation = true;

        // Clear only the pending ID that was successfully selected.
        if (bottomNav.pendingCartShippingAddressId.value ==
            pendingAddressId) {
          bottomNav.pendingCartShippingAddressId.value = '';
        }

        _addressLog(
          'Newly created shipping address selected successfully.',
        );

        _addressLog(
          'Selected address matches newly created ID: '
              '${selectedShippingAddressId.value == pendingAddressId}',
        );

        _addressLog(
          'Pending address ID consumed.',
        );

        _addressLog(
          'Manual delivery confirmation required.',
        );
      }
      isAddressSelected.value = false;
      // The address is selected locally, but has not yet
      // been confirmed by the Shopify cart API.
      isAddressSelected.value = false;

      _addressLog(
        'Default address index: $defaultIndex',
      );

      _addressLog(
        'Selected shipping address index: $selectedIndex',
      );

      _addressLog(
        'Selected address is customer default: '
            '${selected['isDefault'] == true}',
      );

      _addressLog(
        'Selected shipping address available: true',
      );

      _addressLog(
        'Shopify cart address confirmation: PENDING',
      );

      _addressLog(
        'Total execution time: '
            '${stopwatch.elapsedMilliseconds}ms',
      );

      _addressLog(
        '========== LOAD SHIPPING ADDRESSES SUCCESS ==========',
      );
    } on FirebaseFunctionsException catch (e) {
      if (!isCurrentRequest()) return;

      shippingAddresses.clear();
      selectedShippingAddress.value = null;
      selectedShippingAddressId.value = '';
      isAddressSelected.value = false;

      addressError.value =
      'Unable to load your saved addresses. Please retry.';

      _addressLog('Cloud Function error code: ${e.code}');
      _addressLog('LOAD SHIPPING ADDRESSES FAILED');
    } catch (e) {
      if (!isCurrentRequest()) return;

      shippingAddresses.clear();
      selectedShippingAddress.value = null;
      selectedShippingAddressId.value = '';
      isAddressSelected.value = false;

      addressError.value =
      'Unable to load your saved addresses. Please retry.';

      _addressLog('Address loading error: ${e.runtimeType}');
      _addressLog('LOAD SHIPPING ADDRESSES FAILED');
    } finally {
      if (isCurrentRequest()) {
        isLoadingAddresses.value = false;

        _addressLog('Loading state: false');

        syncShippingAddressConfirmation();
      }
    }
  }
  void selectShippingAddress(String addressId) {
    _addressLog(
      '========== SELECT SHIPPING ADDRESS START ==========',
    );

    if (!isLoggedIn.value ||
        isLoadingAddresses.value ||
        isUpdatingShippingAddress.value ||
        isCheckoutLoading.value) {
      _addressLog(
        'Address selection blocked: Operation unavailable.',
      );
      return;
    }

    final index = shippingAddresses.indexWhere(
          (address) =>
      address['id']?.toString() == addressId,
    );

    if (index == -1) {
      _addressLog('Address selection failed: Invalid address.');

      AppSnackbar.error(
        'The selected address is unavailable.',
      );

      return;
    }

    if (selectedShippingAddressId.value == addressId) {
      _addressLog('Address is already selected.');
      return;
    }

    // NEW: Prevent automatic restoration after manual selection.
    _shouldRestoreShippingAddress = false;

    _addressLog(
      'Manual address selection: Automatic restoration disabled.',
    );

    selectedShippingAddress.value =
    Map<String, dynamic>.from(
      shippingAddresses[index],
    );

    selectedShippingAddressId.value = addressId;

    // The newly selected address must be confirmed
    // with Shopify before checkout.
    isAddressSelected.value = false;

    _addressLog('Selected shipping address index: $index');

    _addressLog(
      'Selected address is customer default: '
          '${shippingAddresses[index]['isDefault'] == true}',
    );

    _addressLog('Customer default address unchanged.');

    _addressLog(
      'Shopify cart address confirmation: PENDING',
    );

    _addressLog(
      '========== SELECT SHIPPING ADDRESS SUCCESS ==========',
    );
  }
  Future<bool> confirmShippingAddress() async {
    _addressLog(
      '========== CONFIRM SHIPPING ADDRESS START ==========',
    );

    if (isUpdatingShippingAddress.value ||
        isLoadingAddresses.value ||
        cartController.isUpdating.value ||
        cartController.isLoading.value ||
        cartController.isApplyingPromoCode.value) {
      _addressLog(
        'Confirmation blocked: Another operation is running.',
      );

      return false;
    }

    final user = _auth.currentUser;

    if (user == null ||
        user.isAnonymous ||
        user.uid != _addressCustomerUid) {
      _addressLog('Confirmation blocked: Invalid customer.');

      AppSnackbar.error(
        'Please sign in to use your saved address.',
      );

      return false;
    }

    final selected = selectedShippingAddress.value;

    if (selected == null ||
        selectedShippingAddressId.value.isEmpty) {
      _addressLog('Confirmation blocked: No selected address.');

      AppSnackbar.error(
        'Please select a shipping address.',
      );

      return false;
    }

    final customerUid = user.uid;
    final addressId = selectedShippingAddressId.value;
    final requestId = _addressRequestId;

    final addressSnapshot =
    Map<String, dynamic>.from(selected);

    final stopwatch = Stopwatch()..start();

    try {
      isUpdatingShippingAddress.value = true;
      isAddressSelected.value = false;

      _addressLog('Firebase authentication: VALID');

      _addressLog(
        'Selected address available: true',
      );

      _addressLog('Loading state: true');

      _addressLog(
        'Sending selected delivery address to Shopify.',
      );

      final success =
      await cartController.applySavedDeliveryAddress(
        addressSnapshot,
      );

      if (isClosed ||
          _auth.currentUser?.uid != customerUid ||
          _auth.currentUser?.isAnonymous != false ||
          requestId != _addressRequestId ||
          selectedShippingAddressId.value != addressId) {
        _addressLog(
          'Confirmation ignored: Customer or address changed.',
        );

        return false;
      }

      if (!success ||
          !cartController.hasDeliveryAddress.value) {
        _addressLog(
          'Shopify delivery address confirmation failed.',
        );

        return false;
      }

      _requiresNewAddressConfirmation = false;

      isAddressSelected.value = true;

      _addressLog(
        'Manual delivery confirmation completed.',
      );

      _addressLog(
        'Shopify cart address confirmation: SUCCESS',
      );

      _addressLog(
        'Delivery groups: '
            '${cartController.deliveryGroups.length}',
      );

      _addressLog(
        'Cart quantity: ${cartController.totalQuantity}',
      );

      _addressLog(
        'Updated subtotal: ${cartController.subtotal}',
      );

      _addressLog(
        'Updated total: ${cartController.total}',
      );

      _addressLog(
        'Total execution time: '
            '${stopwatch.elapsedMilliseconds}ms',
      );

      _addressLog(
        '========== CONFIRM SHIPPING ADDRESS SUCCESS ==========',
      );

      return true;
    } catch (e) {
      if (!isClosed) {
        isAddressSelected.value = false;
      }

      _addressLog(
        'Confirmation failed: ${e.runtimeType}',
      );

      AppSnackbar.error(
        'Unable to confirm your shipping address.',
      );

      return false;
    } finally {
      stopwatch.stop();

      if (!isClosed) {
        isUpdatingShippingAddress.value = false;
      }

      _addressLog('Loading state: false');
    }
  }
  Worker? _cartAddressSyncWorker;
  Worker? _pendingCartAddressWorker;

  bool _shouldRestoreShippingAddress = true;

// Requires explicit confirmation after creating a new address.
  bool _requiresNewAddressConfirmation = false;
  @override
  void onInit() {
    super.onInit();

    _log('========== VIEW CART INITIALIZATION ==========');

    if (Get.isRegistered<Cartcontroller>()) {
      cartController = Get.find<Cartcontroller>();
      _log('Existing Cartcontroller found.');
    } else {
      cartController = Get.put<Cartcontroller>(
        Cartcontroller(),
        permanent: true,
      );
      _log('New Cartcontroller registered.');
    }
    _cartAddressSyncWorker = ever<bool>(
      cartController.isCartRefreshSuccessful,
          (success) {
        if (isClosed) return;

        if (!success) {
          isAddressSelected.value = false;
          return;
        }

        syncShippingAddressConfirmation();
      },
    );

    _addressLog(
      'Shopify cart address synchronization worker registered.',
    );
    final bottomNav =
    Get.find<Bottomnavigationcontroller>();

    _pendingCartAddressWorker = ever<String>(
      bottomNav.pendingCartShippingAddressId,
          (addressId) {
        if (isClosed || addressId.trim().isEmpty) {
          return;
        }

        _addressLog(
          '========== NEW ADDRESS DETECTED ==========',
        );

        _shouldRestoreShippingAddress = false;
        _requiresNewAddressConfirmation = true;
        isAddressSelected.value = false;

        _addressLog(
          'Refreshing Shopify saved addresses.',
        );

        loadShippingAddresses();
      },
    );

    _addressLog(
      'Pending cart address worker registered.',
    );
    _log('Cart ID available: ${cartController.cartItems.isNotEmpty}');
    _log('Current cart item count: ${cartController.cartItems.length}');
    _authSubscription = _auth.authStateChanges().listen(
          (user) {
        if (isClosed) return;

        _addressLog('Authentication state received.');

        loadShippingAddresses();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _log('View cart first frame rendered.');
      _log('Loading Shopify cart...');

      await cartController.loadCart();

      _log('Initial cart loading completed.');
      _log('Items: ${cartController.cartItems.length}');
      _log('Quantity: ${cartController.totalQuantity}');
      _log('Subtotal: ${cartController.subtotal}');
      _log('Total: ${cartController.total}');

    });
  }

  Future<void> refreshCart() async {
    _log('========== MANUAL CART REFRESH ==========');

    await cartController.loadCart();

    await loadShippingAddresses();

    _log('Refresh completed.');
    _log('Items: ${cartController.cartItems.length}');
    _log('Total quantity: ${cartController.totalQuantity}');

    _addressLog(
      'Shipping addresses: ${shippingAddresses.length}',
    );
  }

  Future<void> _runQuantityAnimation(
      String lineId,
      Future<void> Function() action,
      ) async {
    _log('Starting quantity animation for line: $lineId');

    animatingLineId.value = lineId;

    try {
      await action();
    } catch (e, stackTrace) {
      _log('Quantity animation action failed: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } finally {
      if (animatingLineId.value == lineId) {
        animatingLineId.value = '';
      }

      _log('Quantity animation completed for line: $lineId');
    }
  }

  Future<void> incrementQuantity(int index) async {
    _log('========== INCREMENT QUANTITY ==========');
    _log('Requested index: $index');

    if (index < 0 || index >= cartController.cartItems.length) {
      _log('FAILED: Invalid cart item index.');
      return;
    }

    final item = cartController.cartItems[index];
    final lineId = item['lineId']?.toString() ?? '';
    final name = item['name']?.toString() ?? 'Unknown';
    final currentQuantity =
        (item['quantity'] as num?)?.toInt() ?? 1;

    _log('Product: $name');
    _log('Line ID: $lineId');
    _log('Current quantity: $currentQuantity');
    _log('Expected quantity: ${currentQuantity + 1}');

    await _runQuantityAnimation(
      lineId,
          () => cartController.increaseQuantity(index),
    );

    _log('Increment operation finished.');
    _log('Cart quantity now: ${cartController.totalQuantity}');
  }

  Future<void> decrementQuantity(int index) async {
    _log('========== DECREMENT QUANTITY ==========');
    _log('Requested index: $index');

    if (index < 0 || index >= cartController.cartItems.length) {
      _log('FAILED: Invalid cart item index.');
      return;
    }

    final item = cartController.cartItems[index];
    final productName = item['name']?.toString() ?? '';
    final lineId = item['lineId']?.toString() ?? '';

    final quantity =
        int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;

    _log('Product: $productName');
    _log('Line ID: $lineId');
    _log('Current quantity: $quantity');

    if (quantity <= 1) {
      _log('Quantity is 1. Removing product instead of decrementing.');

      await _runQuantityAnimation(
        lineId,
            () => removeItem(index),
      );
    } else {
      _log('Reducing quantity to ${quantity - 1}.');

      await _runQuantityAnimation(
        lineId,
            () => cartController.decreaseQuantity(index),
      );
    }

    _log('Decrement operation finished.');
    _log('Remaining cart items: ${cartController.cartItems.length}');
    _log('Remaining quantity: ${cartController.totalQuantity}');
  }

  Future<void> removeItem(int index) async {
    _log('========== REMOVE ITEM FROM VIEW CART ==========');
    _log('Requested index: $index');

    if (index < 0 || index >= cartController.cartItems.length) {
      _log('FAILED: Invalid cart item index.');
      return;
    }

    final item = cartController.cartItems[index];

    _log('Product: ${item['name']}');
    _log('Line ID: ${item['lineId']}');

    await cartController.removeFromCart(index);

    _log('Remove action completed.');
    _log('Remaining items: ${cartController.cartItems.length}');
    _log('Remaining subtotal: ${cartController.subtotal}');
  }

  Future<void> applyPromoCode() async {
    _log('========== APPLY PROMO CODE ==========');

    final code = promoCodeController.text.trim().toUpperCase();

    _log('Promo code entered: ${code.isEmpty ? 'EMPTY' : code}');

    if (code.isEmpty) {
      _log('FAILED: Promo code is empty.');
      AppSnackbar.error('Please enter a promo code.');
      return;
    }

    if (isApplyingPromoCode.value) {
      _log('Ignored: Promo code operation already running.');
      return;
    }

    try {
      isApplyingPromoCode.value = true;

      _log('Sending promo code to Shopify.');

      final success = await cartController.applyPromoCode(code);

      if (success) {
        appliedPromoCode.value = code;
        promoCodeController.clear();

        _log('PROMO CODE APPLIED SUCCESSFULLY: $code');
        _log('Updated subtotal: ${cartController.subtotal}');
        _log('Updated total: ${cartController.total}');

        Get.snackbar(
          'Success',
          'Promo code applied successfully.',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        final errorMessage = cartController.cartError.value.trim().isNotEmpty
            ? cartController.cartError.value.trim()
            : 'Invalid or unavailable promo code.';

        _log('PROMO CODE FAILED: $errorMessage');

        AppSnackbar.error(errorMessage);
      }
    } catch (e, stackTrace) {
      _log('PROMO CODE ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      isApplyingPromoCode.value = false;
    }
  }

  Future<void> removePromoCode() async {
    _log('========== REMOVE PROMO CODE ==========');

    if (appliedPromoCode.value.isEmpty) {
      _log('No applied promo code found.');
      return;
    }

    if (cartController.isApplyingPromoCode.value) {
      _log('Ignored: Another promo operation is running.');
      return;
    }

    try {
      cartController.isApplyingPromoCode.value = true;

      _log('Removing promo code: ${appliedPromoCode.value}');

      final success = await cartController.removePromoCode();

      if (success) {
        _log('PROMO CODE REMOVED SUCCESSFULLY.');

        appliedPromoCode.value = '';

        Get.snackbar(
          'Removed',
          'Promo code removed successfully.',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        _log('PROMO CODE REMOVAL FAILED.');

        AppSnackbar.error(
          cartController.cartError.value.isNotEmpty
              ? cartController.cartError.value
              : 'Unable to remove promo code.',
        );
      }
    } catch (e, stackTrace) {
      _log('REMOVE PROMO ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      cartController.isApplyingPromoCode.value = false;
    }
  }

  Future<void> proceedToCheckout() async {
    _log('========== PROCEED TO CHECKOUT ==========');

    if (cartController.isUpdating.value) {
      _log('Checkout blocked: Cart update is in progress.');
      return;
    }

    isCheckoutLoading.value = true;

    try {
      _log('Refreshing cart before checkout.');

      await cartController.loadCart();

      if (cartController.cartError.value.isNotEmpty) {
        _log('Checkout failed: ${cartController.cartError.value}');
        AppSnackbar.error(cartController.cartError.value);
        return;
      }

      if (cartController.cartItems.isEmpty) {
        _log('Checkout blocked: Cart is empty.');
        AppSnackbar.error(
          'Please add a product before checking out.',
        );
        return;
      }

      _log('Cart item count: ${cartController.cartItems.length}');
      _log('Total quantity: ${cartController.totalQuantity}');
      _log('Subtotal: ${cartController.subtotal}');
      _log('Total: ${cartController.total}');

      final checkout = cartController.checkoutUrl.value;

      if (checkout.isEmpty) {
        _log('Checkout failed: Shopify checkout URL is empty.');

        AppSnackbar.error(
          'Shopify did not return a checkout URL. Please try again.',
        );
        return;
      }

      final uri = Uri.tryParse(checkout);

      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        _log('Checkout failed: Invalid checkout URL.');

        AppSnackbar.error(
          'The Shopify checkout URL is invalid.',
        );
        return;
      }

      _log('Valid Shopify checkout URL received.');
      _log('Opening Shopify checkout externally.');

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        _log('FAILED: Could not open Shopify checkout.');
        AppSnackbar.error('Unable to open Shopify checkout.');
      } else {
        _log('SHOPIFY CHECKOUT OPENED SUCCESSFULLY.');
      }
    } catch (e, stackTrace) {
      _log('CHECKOUT ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      AppSnackbar.error(
        'Unable to open checkout. Please try again.',
      );
    } finally {
      isCheckoutLoading.value = false;
      _log('Checkout operation finished.');
    }
  }

  @override
  void onClose() {
    _log('Viewcartcontroller closing.');

    _addressRequestId++;

    _authSubscription?.cancel();

    promoCodeController.dispose();

    _addressLog('Authentication listener disposed.');
    _cartAddressSyncWorker?.dispose();
    _pendingCartAddressWorker?.dispose();

    _addressLog(
      'Cart address synchronization workers disposed.',
    );

    super.onClose();
    super.onClose();
  }
}
