import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'package:maliaextention/color/colorstheam.dart';

class Addresslistcontroller extends GetxController {
  final GetStorage storage = GetStorage();

  final FirebaseFunctions functions = FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );

  static const String _logTag = '[ADDRESS]';

  void _log(String message) {
    debugPrint('$_logTag $message');
  }

  void _logError(String message, Object error, StackTrace stackTrace) {
    debugPrint('$_logTag ERROR: $message');
    debugPrint('$_logTag Exception: $error');
    debugPrint('$_logTag StackTrace: $stackTrace');
  }

  String get addressStorageKey {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('No authenticated Firebase user found.');
    }
    return 'addresses_$uid';
  }

  final RxInt selectedAddress = (-1).obs;
  final RxList<Map<String, dynamic>> addresses = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isUpdatingDefault = false.obs;
  final RxBool isDeletingAddress = false.obs;
  final RxString deletingAddressId = ''.obs;
  final RxBool isAddressRefreshSuccessful = false.obs;
  @override
  void onInit() {
    super.onInit();
    _log('Controller initialized.');
    loadAddresses();
  }

  Future<void> loadAddresses() async {
    if (isLoading.value) {
      _log('loadAddresses skipped: request already in progress.');
      return;
    }
    try {
      isLoading.value = true;
      isAddressRefreshSuccessful.value = false;
      errorMessage.value = '';
      _log('========== LOAD ADDRESSES START ==========');
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null || user.isAnonymous) {
        _log('Firebase user is NOT authenticated.');
        addresses.clear();
        selectedAddress.value = -1;
        errorMessage.value = 'Please sign in to view your saved addresses.';
        return;
      }
      _log('Firebase authentication: VALID');
      _log('Firebase UID: ${user.uid}');
      _log('Firebase email: ${user.email ?? "Not available"}');

      _log('Calling Cloud Function: getCustomerAddresses');
      _log('Region: us-central1');

      final HttpsCallable callable = functions.httpsCallable(
        'getCustomerAddresses',
      );

      final HttpsCallableResult result = await callable.call();

      _log('Cloud Function request completed.');

      final Map<String, dynamic> response = Map<String, dynamic>.from(
        result.data as Map,
      );

      _log('Response success: ${response['success']}');

      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Shopify address request failed.',
        );
      }

      final List<dynamic> shopifyAddresses =
          response['addresses'] as List<dynamic>? ?? [];

      _log('Shopify addresses received: ${shopifyAddresses.length}');

      final List<Map<String, dynamic>> formattedAddresses = [];

      for (int i = 0; i < shopifyAddresses.length; i++) {
        final Map<String, dynamic> address =
        Map<String, dynamic>.from(
          shopifyAddresses[i] as Map,
        );
        final String firstName =
        (address['firstName'] ?? '').toString().trim();

        final String lastName =
        (address['lastName'] ?? '').toString().trim();

        final String fullName = '$firstName $lastName'.trim();

        final String address1 =
        (address['address1'] ?? '').toString().trim();

        final String address2 =
        (address['address2'] ?? '').toString().trim();

        final String city =
        (address['city'] ?? '').toString().trim();

        final String provinceCode =
        (address['provinceCode'] ?? '').toString().trim();

        final String province =
        (address['province'] ?? '').toString().trim();

        final String state =
        province.isNotEmpty ? province : provinceCode;

        final String zip =
        (address['zip'] ?? '').toString().trim();

        final String country =
        (address['country'] ?? '').toString().trim();

        final String countryCodeV2 =
        (address['countryCodeV2'] ?? '')
            .toString()
            .trim()
            .toUpperCase();

        final String countryCode = countryCodeV2.isNotEmpty
            ? countryCodeV2
            : (address['countryCode'] ?? '')
            .toString()
            .trim()
            .toUpperCase();

        final String phone =
        (address['phone'] ?? '').toString().trim();

        final String company =
        (address['company'] ?? '').toString().trim();

        final Map<String, dynamic> formatted = {
          // Preserve original Shopify fields.
          ...address,

          // Address identity.
          'id': address['id'] ?? '',
          'type': 'Home',

          // Customer information.
          'firstName': firstName,
          'lastName': lastName,
          'name': fullName,
          'company': company,

          // Street address.
          'address1': address1,
          'address': address1,
          'address2': address2,

          // Location information.
          'city': city,
          'province': state,
          'provinceCode': provinceCode,
          'state': state,

          // ZIP / Postal code compatibility.
          'zip': zip,
          'pincode': zip,
          'postalCode': zip,

          // Country information.
          'country': country,
          'countryCodeV2': countryCode,
          'countryCode': countryCode,

          // Phone information.
          'phone': phone,
          'dialCode': '',

          // Default address status.
          'isDefault': address['isDefault'] == true,
        };

        formattedAddresses.add(formatted);

        // ==========================================
        // ADDRESS MAPPING QA LOGS
        // ==========================================

        _log(
          '========== ADDRESS ${i + 1} MAPPING ==========',
        );

        _log(
          'Address ID available: '
              '${formatted['id'].toString().isNotEmpty}',
        );

        _log('First name available: ${firstName.isNotEmpty}');
        _log('Last name available: ${lastName.isNotEmpty}');
        _log('Street available: ${address1.isNotEmpty}');
        _log('City available: ${city.isNotEmpty}');
        _log('State available: ${state.isNotEmpty}');
        _log('ZIP available: ${zip.isNotEmpty}');
        _log('Country code: $countryCode');
        _log('Phone available: ${phone.isNotEmpty}');
        _log('Default address: ${formatted['isDefault']}');

        final bool isLocationComplete =
            address1.isNotEmpty &&
                city.isNotEmpty &&
                state.isNotEmpty &&
                zip.isNotEmpty &&
                countryCode.isNotEmpty;

        _log('Complete location available: $isLocationComplete');

        _log(
          '========== ADDRESS ${i + 1} MAPPING END ==========',
        );
      }
      addresses.assignAll(formattedAddresses);
      _log('========== ADDRESS COUNT VALIDATION ==========');

      _log('Shopify address count: ${shopifyAddresses.length}');

      _log('Formatted address count: ${formattedAddresses.length}');

      final int uniqueAddressCount = formattedAddresses
          .map((address) => address['id'].toString())
          .toSet()
          .length;

      _log('Unique address count: $uniqueAddressCount');

      _log(
        'Duplicate addresses detected: '
            '${formattedAddresses.length != uniqueAddressCount}',
      );

      _log(
        'Address count matches Shopify: '
            '${formattedAddresses.length == shopifyAddresses.length}',
      );

      _log('========== ADDRESS COUNT VALIDATION END ==========');
      _log('Observable address list updated.');
      _log('Total displayed addresses: ${addresses.length}');
      await storage.write(addressStorageKey, formattedAddresses);

      _log('Address cache saved successfully.');
      _log('Cache key: $addressStorageKey');

      _updateSelectedAddress();

      _log('Selected address index: ${selectedAddress.value}');
      _log('========== LOAD ADDRESSES SUCCESS ==========');
      isAddressRefreshSuccessful.value = true;
    } catch (e, stackTrace) {
      _logError('Failed to load Shopify addresses.', e, stackTrace);

      _log('Trying local address cache.');

      _loadCachedAddresses();

      if (addresses.isEmpty) {
        errorMessage.value =
            'Unable to load saved addresses. Please try again.';
      }

      _log('Cached addresses available: ${addresses.length}');
      _log('========== LOAD ADDRESSES FAILED ==========');
    } finally {
      isLoading.value = false;
      _log('Loading state: false');
    }
  }

  void _loadCachedAddresses() {
    try {
      _log('Reading addresses from local cache.');
      final List<dynamic> savedData =
          storage.read<List<dynamic>>(addressStorageKey) ?? [];
      final List<Map<String, dynamic>> savedAddresses = savedData.map((item) {
        return Map<String, dynamic>.from(item as Map);
      }).toList();
      addresses.assignAll(savedAddresses);
      _log('Local cache addresses found: ${addresses.length}');
      _updateSelectedAddress();
    } catch (e, stackTrace) {
      _logError('Failed to read local address cache.', e, stackTrace);
      addresses.clear();
      selectedAddress.value = -1;
    }
  }

  void _updateSelectedAddress() {
    final int defaultIndex = addresses.indexWhere(
      (address) => address['isDefault'] == true,
    );
    selectedAddress.value = defaultIndex != -1
        ? defaultIndex
        : (addresses.isNotEmpty ? 0 : -1);
    _log('Default address index: $defaultIndex');
    _log('Selected address index: ${selectedAddress.value}');
  }

  Future<void> setDefaultAddress(int index) async {
    const String qaTag = '[DEFAULT ADDRESS QA]';

    // Prevent duplicate requests and conflicting operations.
    if (isUpdatingDefault.value) {
      _log('$qaTag Duplicate default address request blocked.');
      return;
    }

    if (isDeletingAddress.value || isLoading.value) {
      _log('$qaTag Request blocked: Address operation in progress.');
      return;
    }

    _log('$qaTag ========== SET DEFAULT START ==========');

    // Validate Firebase authentication.
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.isAnonymous) {
      _log('$qaTag Authentication: INVALID');

      Get.snackbar(
        'Error',
        'Please sign in to update your default address.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

      return;
    }

    _log('$qaTag Authentication: VALID');

    // Validate address index.
    if (index < 0 || index >= addresses.length) {
      _log('$qaTag Invalid address index: $index');
      return;
    }

    final Map<String, dynamic> targetAddress =
    Map<String, dynamic>.from(addresses[index]);

    final String addressId =
    (targetAddress['id'] ?? '').toString().trim();

    if (addressId.isEmpty) {
      _log('$qaTag Shopify address ID is missing.');

      Get.snackbar(
        'Error',
        'Unable to identify the selected address.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

      return;
    }

    if (targetAddress['isDefault'] == true) {
      _log('$qaTag Address is already the default.');
      _log('$qaTag No API request executed.');
      return;
    }

    final int previousAddressCount = addresses.length;

    final int previousDefaultIndex = addresses.indexWhere(
          (address) => address['isDefault'] == true,
    );

    final String previousDefaultId = previousDefaultIndex >= 0
        ? (addresses[previousDefaultIndex]['id'] ?? '').toString()
        : '';

    final Stopwatch stopwatch = Stopwatch()..start();

    bool updateConfirmed = false;

    try {
      isUpdatingDefault.value = true;

      _log('$qaTag Address ID available: true');
      _log('$qaTag Requested address index: $index');
      _log('$qaTag Address count before update: $previousAddressCount');
      _log('$qaTag Previous default index: $previousDefaultIndex');
      _log('$qaTag Previous default available: ${previousDefaultId.isNotEmpty}');
      _log('$qaTag Loading state: true');

      _log('$qaTag Calling Cloud Function: setCustomerDefaultAddress');
      _log('$qaTag Region: us-central1');

      final callable = functions.httpsCallable(
        'setCustomerDefaultAddress',
      );

      final result = await callable.call({
        'addressId': addressId,
      });

      _log('$qaTag Cloud Function request completed.');

      final response = Map<String, dynamic>.from(
        result.data as Map,
      );

      _log('$qaTag Response success: ${response['success'] == true}');

      if (response['success'] != true) {
        throw Exception('Shopify default address update failed.');
      }

      updateConfirmed = true;

      _log('$qaTag Shopify default address update confirmed.');

      // Ensure the authenticated customer has not changed.
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw StateError('Authenticated customer changed.');
      }

      // Refresh authoritative address data from Shopify.
      _log('$qaTag Refreshing addresses from Shopify.');

      isAddressRefreshSuccessful.value = false;

      await loadAddresses();

      if (!isAddressRefreshSuccessful.value) {
        throw Exception(
          'Default address updated, but address refresh failed.',
        );
      }

      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw StateError('Authenticated customer changed.');
      }

      _log('$qaTag Shopify address refresh successful.');

      // Validate the updated default address using its Shopify ID.
      final int newDefaultIndex = addresses.indexWhere(
            (address) => address['isDefault'] == true,
      );

      final int requestedAddressIndex = addresses.indexWhere(
            (address) => address['id'].toString() == addressId,
      );

      final int defaultAddressCount = addresses.where(
            (address) => address['isDefault'] == true,
      ).length;

      final String newDefaultId = newDefaultIndex >= 0
          ? (addresses[newDefaultIndex]['id'] ?? '').toString()
          : '';

      final bool correctDefaultAssigned =
          newDefaultId == addressId;

      final bool previousDefaultRemoved =
          previousDefaultId.isEmpty ||
              addresses.any(
                    (address) =>
                address['id'].toString() == previousDefaultId &&
                    address['isDefault'] != true,
              );

      final bool addressCountUnchanged =
          addresses.length == previousAddressCount;

      final int uniqueAddressCount = addresses
          .map((address) => address['id'].toString())
          .toSet()
          .length;

      final bool hasDuplicates =
          uniqueAddressCount != addresses.length;

      final bool selectionMatchesDefault =
          newDefaultIndex >= 0 &&
              selectedAddress.value == newDefaultIndex;

      _log('$qaTag ========== DEFAULT VALIDATION ==========');

      _log('$qaTag Address count before: $previousAddressCount');
      _log('$qaTag Address count after: ${addresses.length}');
      _log('$qaTag Address count unchanged: $addressCountUnchanged');

      _log('$qaTag Previous default index: $previousDefaultIndex');
      _log('$qaTag New default index: $newDefaultIndex');
      _log('$qaTag Requested address current index: $requestedAddressIndex');

      _log('$qaTag Default address count: $defaultAddressCount');
      _log('$qaTag Correct default assigned: $correctDefaultAssigned');
      _log('$qaTag Previous default status removed: $previousDefaultRemoved');

      _log('$qaTag Unique address count: $uniqueAddressCount');
      _log('$qaTag Duplicate addresses detected: $hasDuplicates');

      _log('$qaTag Selected address index: ${selectedAddress.value}');
      _log('$qaTag Selected address matches default: $selectionMatchesDefault');

      _log('$qaTag ========== DEFAULT VALIDATION END ==========');

      // Do not report success if Shopify data fails validation.
      if (requestedAddressIndex < 0 ||
          defaultAddressCount != 1 ||
          !correctDefaultAssigned ||
          !previousDefaultRemoved ||
          !addressCountUnchanged ||
          hasDuplicates ||
          !selectionMatchesDefault) {
        throw Exception('Default address verification failed.');
      }

      Get.snackbar(
        'Success',
        'Your default address has been updated.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

      _log('$qaTag Total execution time: ${stopwatch.elapsedMilliseconds}ms');
      _log('$qaTag ========== SET DEFAULT SUCCESS ==========');

    } on FirebaseFunctionsException catch (e) {
      _log('$qaTag Firebase Functions error code: ${e.code}');
      _log('$qaTag ========== SET DEFAULT FAILED ==========');

      Get.snackbar(
        'Error',
        updateConfirmed
            ? 'Default address updated. Please refresh your address list.'
            : 'Unable to confirm the update. Please refresh and try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

    } catch (e) {
      _log('$qaTag Error type: ${e.runtimeType}');
      _log('$qaTag ========== SET DEFAULT FAILED ==========');

      Get.snackbar(
        'Error',
        updateConfirmed
            ? 'Default address updated, but verification failed. Please refresh.'
            : 'Unable to confirm the update. Please refresh and try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

    } finally {
      stopwatch.stop();

      isUpdatingDefault.value = false;

      _log('$qaTag Loading state: false');
    }
  }


  Future<void> deleteAddress(int index) async {
    // Prevent duplicate deletion requests.
    if (isDeletingAddress.value) {
      _log('[DELETE QA] Delete blocked: Already deleting an address.');
      return;
    }

    // Prevent conflicting address operations.
    if (isLoading.value || isUpdatingDefault.value) {
      _log('[DELETE QA] Delete blocked: Address operation in progress.');
      return;
    }
    _log('[DELETE QA] ========== DELETE ADDRESS START ==========');

    // Validate Firebase authentication.
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null || user.isAnonymous) {
      _log('[DELETE QA] Authentication failed.');

      Get.snackbar(
        'Error',
        'Please sign in to delete an address.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

      return;
    }

    _log('[DELETE QA] Authentication: VALID');

    // Validate selected address index.
    if (index < 0 || index >= addresses.length) {
      _log('[DELETE QA] Invalid address index: $index');
      return;
    }

    final Map<String, dynamic> selectedAddressData =
    Map<String, dynamic>.from(addresses[index]);

    final String addressId =
    (selectedAddressData['id'] ?? '').toString().trim();

    if (addressId.isEmpty) {
      _log('[DELETE QA] Delete blocked: Shopify address ID missing.');

      Get.snackbar(
        'Error',
        'Unable to identify the selected address.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

      return;
    }

    final int previousAddressCount = addresses.length;

    final bool wasDefaultAddress =
        selectedAddressData['isDefault'] == true;

    final int previousDefaultIndex = addresses.indexWhere(
          (address) => address['isDefault'] == true,
    );

    final String previousDefaultId = previousDefaultIndex >= 0
        ? (addresses[previousDefaultIndex]['id'] ?? '').toString()
        : '';

    final Stopwatch stopwatch = Stopwatch()..start();

    bool deletionConfirmed = false;

    try {
      isDeletingAddress.value = true;
      deletingAddressId.value = addressId;

      _log('[DELETE QA] Address ID available: true');
      _log('[DELETE QA] Selected address index: $index');
      _log('[DELETE QA] Address count before deletion: $previousAddressCount');
      _log('[DELETE QA] Deleting default address: $wasDefaultAddress');
      _log('[DELETE QA] Loading state: true');

      final HttpsCallable callable = functions.httpsCallable(
        'deleteCustomerAddress',
      );

      _log('[DELETE QA] Calling Cloud Function: deleteCustomerAddress');
      _log('[DELETE QA] Region: us-central1');

      final HttpsCallableResult result = await callable.call({
        'addressId': addressId,
      });

      _log('[DELETE QA] Cloud Function request completed.');

      final Map<String, dynamic> response =
      Map<String, dynamic>.from(result.data as Map);

      _log('[DELETE QA] Response success: ${response['success']}');

      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Unable to delete address.',
        );
      }

      deletionConfirmed = true;

      _log('[DELETE QA] Shopify address deletion confirmed.');

      final String deletedAddressId =
      (response['deletedAddressId'] ?? '').toString();

      _log(
        '[DELETE QA] Deleted address ID available: '
            '${deletedAddressId.isNotEmpty}',
      );

      if (deletedAddressId.isNotEmpty &&
          deletedAddressId != addressId) {
        throw StateError('Deleted address ID does not match.');
      }

      _log('[DELETE QA] Refreshing addresses from Shopify.');

      isAddressRefreshSuccessful.value = false;

      await loadAddresses();

      if (!isAddressRefreshSuccessful.value) {
        throw StateError(
          'Address deleted, but Shopify address refresh failed.',
        );
      }

      _log('[DELETE QA] Shopify address refresh successful.');

      final int currentAddressCount = addresses.length;

      final bool deletedAddressStillExists = addresses.any(
            (address) => address['id']?.toString() == addressId,
      );

      final int uniqueAddressCount = addresses
          .map((address) => address['id'].toString())
          .toSet()
          .length;

      final bool countMatches =
          currentAddressCount == previousAddressCount - 1;

      final bool hasDuplicates =
          uniqueAddressCount != currentAddressCount;

      final int currentDefaultIndex = addresses.indexWhere(
            (address) => address['isDefault'] == true,
      );

      final String currentDefaultId = currentDefaultIndex >= 0
          ? (addresses[currentDefaultIndex]['id'] ?? '').toString()
          : '';

      final bool defaultPreserved =
          previousDefaultId == currentDefaultId;

      _log('[DELETE QA] ========== DELETE VALIDATION ==========');

      _log('[DELETE QA] Address count before: $previousAddressCount');
      _log('[DELETE QA] Address count after: $currentAddressCount');
      _log('[DELETE QA] Address count decreased by one: $countMatches');
      _log('[DELETE QA] Deleted address still exists: $deletedAddressStillExists');
      _log('[DELETE QA] Unique address count: $uniqueAddressCount');
      _log('[DELETE QA] Duplicate addresses detected: $hasDuplicates');

      if (!wasDefaultAddress) {
        _log('[DELETE QA] Existing default preserved: $defaultPreserved');
      } else {
        _log('[DELETE QA] Default address deleted.');
        _log('[DELETE QA] New default available: ${currentDefaultId.isNotEmpty}');
      }

      _log('[DELETE QA] Selected address index: ${selectedAddress.value}');

      _log('[DELETE QA] ========== DELETE VALIDATION END ==========');

      if (deletedAddressStillExists) {
        throw StateError('Deleted address is still present.');
      }

      if (!countMatches || hasDuplicates) {
        _log('[DELETE QA] WARNING: Unexpected address list count.');
      }

      if (!wasDefaultAddress && !defaultPreserved) {
        _log('[DELETE QA] WARNING: Existing default address changed.');
      }

      Get.snackbar(
        'Success',
        'Address deleted successfully.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

      _log('[DELETE QA] Total execution time: ${stopwatch.elapsedMilliseconds}ms');
      _log('[DELETE QA] ========== DELETE ADDRESS SUCCESS ==========');

    } on FirebaseFunctionsException catch (e) {
      _log('[DELETE QA] Firebase error code: ${e.code}');
      _log('[DELETE QA] ========== DELETE ADDRESS FAILED ==========');

      Get.snackbar(
        'Error',
        deletionConfirmed
            ? 'Address deleted, but unable to refresh your addresses.'
            : 'Unable to confirm deletion. Refresh your addresses and try again if needed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

    } catch (e) {
      _log('[DELETE QA] Error type: ${e.runtimeType}');
      _log('[DELETE QA] ========== DELETE ADDRESS FAILED ==========');

      Get.snackbar(
        'Error',
        deletionConfirmed
            ? 'Address deleted, but unable to verify the updated address list.'
            : 'Unable to confirm deletion. Please refresh your addresses.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );

    } finally {
      stopwatch.stop();

      deletingAddressId.value = '';
      isDeletingAddress.value = false;

      _log('[DELETE QA] Loading state: false');
    }
  }


  Future<void> retryFetchAddresses() async {
    _log('Retry address fetch requested.');
    await loadAddresses();
  }

  void selectAddress(int index) {
    if (index < 0 || index >= addresses.length) {
      _log('Invalid selection index: $index');
      return;
    }
    selectedAddress.value = index;
    _log('Selected address index: $index');
  }
}
