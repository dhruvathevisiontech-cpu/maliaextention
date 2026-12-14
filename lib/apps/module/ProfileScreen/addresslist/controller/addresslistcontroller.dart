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
      errorMessage.value = '';
      _log('========== LOAD ADDRESSES START ==========');
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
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
        final Map<String, dynamic> address = Map<String, dynamic>.from(
          shopifyAddresses[i] as Map,
        );

        final String firstName = (address['firstName'] ?? '').toString().trim();

        final String lastName = (address['lastName'] ?? '').toString().trim();

        final String fullName = '$firstName $lastName'.trim();

        final Map<String, dynamic> formatted = {
          'id': address['id'] ?? '',
          'type': 'Home',
          'name': fullName,
          'address': address['address1'] ?? '',
          'address2': address['address2'] ?? '',
          'city': address['city'] ?? '',
          'state': address['province'] ?? address['provinceCode'] ?? '',
          'pincode': address['zip'] ?? '',
          'country': address['country'] ?? '',
          'countryCode':
              address['countryCodeV2'] ?? address['countryCode'] ?? '',
          'phone': address['phone'] ?? '',
          'dialCode': '',
          'company': address['company'] ?? '',
          'isDefault': address['isDefault'] == true,
        };
        formattedAddresses.add(formatted);
        _log(
          'Address ${i + 1}: '
          'ID=${formatted['id']}, '
          'City=${formatted['city']}, '
          'Default=${formatted['isDefault']}',
        );
      }
      addresses.assignAll(formattedAddresses);
      _log('Observable address list updated.');
      _log('Total displayed addresses: ${addresses.length}');
      await storage.write(addressStorageKey, formattedAddresses);

      _log('Address cache saved successfully.');
      _log('Cache key: $addressStorageKey');

      _updateSelectedAddress();

      _log('Selected address index: ${selectedAddress.value}');
      _log('========== LOAD ADDRESSES SUCCESS ==========');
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
    if (isUpdatingDefault.value) return;

    if (index < 0 || index >= addresses.length) {
      _log('Invalid address index: $index');
      return;
    }

    if (addresses[index]['isDefault'] == true) {
      _log('Address is already the default.');
      return;
    }
    try {
      isUpdatingDefault.value = true;
      final String addressId = (addresses[index]['id'] ?? '').toString();
      if (addressId.isEmpty) {
        throw Exception('Shopify address ID is missing.');
      }
      _log('========== SET DEFAULT START ==========');
      _log('Address ID: $addressId');
      final callable = functions.httpsCallable('setCustomerDefaultAddress');
      final result = await callable.call({'addressId': addressId});
      final response = Map<String, dynamic>.from(result.data as Map);
      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Unable to update default address.',
        );
      }
      _log('Shopify default address updated.');
      // Refresh from Shopify to get the authoritative default status.
      await loadAddresses();
      if (errorMessage.value.isNotEmpty) {
        throw Exception('Default updated, but address refresh failed.');
      }
      Get.snackbar(
        'Success',
        'Your default address has been updated.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );
      _log('========== SET DEFAULT SUCCESS ==========');
    } catch (e, stackTrace) {
      _logError('Set default address failed.', e, stackTrace);

      Get.snackbar(
        'Error',
        'Unable to update your default address. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colorstheam.nobelblack,
        colorText: Colorstheam.white,
        margin: const EdgeInsets.all(12),
      );
    } finally {
      isUpdatingDefault.value = false;
    }
  }

  Future<void> deleteAddress(int index) async {
    if (index < 0 || index >= addresses.length) {
      _log('Invalid delete index: $index');
      return;
    }

    final String addressId = addresses[index]['id']?.toString() ?? '';

    if (addressId.isEmpty) {
      _log('Shopify address ID is missing.');
      return;
    }

    try {
      _log('========== DELETE ADDRESS START ==========');
      _log('Address ID: $addressId');

      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please sign in to delete an address.');
      }

      final callable = FirebaseFunctions.instanceFor(
        region: 'us-central1',
      ).httpsCallable('deleteCustomerAddress');

      _log('Calling Cloud Function: deleteCustomerAddress');

      final result = await callable.call({'addressId': addressId});

      final data = Map<String, dynamic>.from(result.data);

      if (data['success'] != true) {
        throw Exception(data['message'] ?? 'Unable to delete address.');
      }

      _log('Shopify address deletion confirmed.');
      _log('Deleted address ID: ${data['deletedAddressId']}');

      await loadAddresses();

      _log('========== DELETE ADDRESS SUCCESS ==========');
    } on FirebaseFunctionsException catch (e, stackTrace) {
      _log('DELETE FUNCTION ERROR: ${e.code}');
      _log('Message: ${e.message}');
      _log('Details: ${e.details}');
      _log('StackTrace: $stackTrace');
    } catch (e, stackTrace) {
      _log('DELETE ADDRESS ERROR: $e');
      _log('StackTrace: $stackTrace');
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
