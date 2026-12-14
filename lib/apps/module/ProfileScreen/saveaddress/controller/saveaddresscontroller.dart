import 'dart:async';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:maliaextention/color/colorstheam.dart';
import '../../../../model/countrymodel.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart';

class Saveaddresscontroller extends GetxController {
  static const String _googlePlacesApiKey = Colorstheam.GoogleApiKey;
  FlutterGooglePlacesSdk? places;
  final FirebaseFunctions functions = FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );
  final formKey = GlobalKey<FormState>();
  final phoneController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final companyController = TextEditingController();
  final addressController = TextEditingController();
  final apartmentController = TextEditingController();
  final cityController = TextEditingController();
  final stateController = TextEditingController();
  final zipController = TextEditingController();
  final RxString selectedCountry = 'US'.obs;
  final RxString selectedCountryName = 'United States'.obs;
  final RxString selectedPhoneCountryCode = 'US'.obs;
  final RxBool isSaving = false.obs;
  final RxBool isSearching = false.obs;
  final RxList<Map<String, String>> addressSuggestions =
      <Map<String, String>>[].obs;
  final RxList<Map<String, dynamic>> availableCountries =
      <Map<String, dynamic>>[].obs;
  final RxString countryError = ''.obs;
  final List<CountryModel> countries = [
    CountryModel(name: 'United States', code: 'US', dialCode: '+1'),
    CountryModel(name: 'Canada', code: 'CA', dialCode: '+1'),
    CountryModel(name: 'India', code: 'IN', dialCode: '+91'),
    CountryModel(name: 'United Kingdom', code: 'GB', dialCode: '+44'),
    CountryModel(name: 'Australia', code: 'AU', dialCode: '+61'),
  ];
  Timer? _searchDebounce;
  String _lastSearch = '';
  int _searchRequestId = 0;
  bool _isSelectingPlace = false;

  @override
  void onInit() {
    super.onInit();
    availableCountries.assignAll(
      countries.map((country) {
        return {'name': country.name, 'isoCode': country.code};
      }).toList(),
    );
    if (_googlePlacesApiKey.isNotEmpty) {
      places = FlutterGooglePlacesSdk(_googlePlacesApiKey, useNewApi: true);
      debugPrint('[ADDRESS] Google Places initialized.');
    } else {
      debugPrint(
        '[ADDRESS] GOOGLE_PLACES_API_KEY is missing. '
        'Autocomplete is unavailable.',
      );
    }

    _syncPhoneCountryCode();
  }

  CountryModel get selectedCountryModel {
    return countries.firstWhere(
      (country) => country.code == selectedCountry.value,
      orElse: () => countries.first,
    );
  }

  String get selectedDialCode {
    final country = countries.firstWhere(
      (country) => country.code == selectedPhoneCountryCode.value,
      orElse: () => countries.first,
    );
    return country.dialCode;
  }

  void _syncPhoneCountryCode() {
    selectedPhoneCountryCode.value = selectedCountry.value;
  }

  void selectCountry(String countryCode, String countryName) {
    final normalizedCode = countryCode.trim().toUpperCase();
    final countryExists = countries.any(
      (country) => country.code == normalizedCode,
    );
    if (!countryExists) {
      debugPrint('[ADDRESS] Unsupported country selected: $normalizedCode');
      return;
    }
    selectedCountry.value = normalizedCode;
    selectedCountryName.value = countryName;
    selectedPhoneCountryCode.value = normalizedCode;
    _searchDebounce?.cancel();
    _lastSearch = '';
    _searchRequestId++;
    addressSuggestions.clear();
    isSearching.value = false;
    addressController.clear();
    apartmentController.clear();
    cityController.clear();
    stateController.clear();
    zipController.clear();
    debugPrint(
      '[ADDRESS] Country changed: '
      '${selectedCountryName.value} '
      '(${selectedCountry.value})',
    );
    debugPrint('[ADDRESS] Phone dial code: $selectedDialCode');
  }

  Future<void> searchAddress(String query) async {
    if (_isSelectingPlace) return;
    final searchText = query.trim();
    _lastSearch = searchText;
    final requestId = ++_searchRequestId;
    _searchDebounce?.cancel();
    if (searchText.length < 3) {
      addressSuggestions.clear();
      isSearching.value = false;
      return;
    }
    if (places == null) {
      debugPrint(
        '[ADDRESS] Google Places is not initialized. '
        'Check GOOGLE_PLACES_API_KEY.',
      );
      addressSuggestions.clear();
      isSearching.value = false;
      return;
    }
    isSearching.value = true;
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _performAddressSearch(searchText, requestId);
    });
  }

  Future<void> _performAddressSearch(String searchText, int requestId) async {
    try {
      debugPrint('[ADDRESS] Searching address: $searchText');
      debugPrint('[ADDRESS] Search country: ${selectedCountry.value}');
      final response = await places!.findAutocompletePredictions(
        searchText,
        countries: [selectedCountry.value],
      );
      if (requestId != _searchRequestId || _lastSearch != searchText) {
        return;
      }
      addressSuggestions.assignAll(
        response.predictions.map((prediction) {
          return {
            'placeId': prediction.placeId,
            'address': prediction.primaryText,
            'location': prediction.secondaryText,
          };
        }).toList(),
      );
      debugPrint(
        '[ADDRESS] Suggestions received: '
        '${addressSuggestions.length}',
      );
    } catch (e, stackTrace) {
      if (requestId == _searchRequestId) {
        addressSuggestions.clear();
        debugPrint('[ADDRESS] Autocomplete error: $e');
        debugPrint('$stackTrace');
      }
    } finally {
      if (requestId == _searchRequestId) {
        isSearching.value = false;
      }
    }
  }

  Future<void> selectAddress(Map<String, String> address) async {
    final placeId = address['placeId'];
    if (placeId == null || placeId.isEmpty) {
      debugPrint('[ADDRESS] Selected suggestion has no place ID.');
      return;
    }
    if (places == null) {
      Get.snackbar(
        'Address error',
        'Google Places is not configured.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    try {
      _isSelectingPlace = true;
      _searchDebounce?.cancel();
      _searchRequestId++;
      isSearching.value = false;
      addressSuggestions.clear();
      debugPrint('[ADDRESS] Fetching place details: $placeId');
      final response = await places!.fetchPlace(
        placeId,
        fields: const [PlaceField.Address, PlaceField.AddressComponents],
      );
      final place = response.place;
      if (place == null) {
        throw Exception('Google Places returned no address details.');
      }
      final components = place.addressComponents ?? [];
      String componentValue(String type, {bool shortName = false}) {
        for (final component in components) {
          if (component.types.contains(type)) {
            return shortName ? component.shortName : component.name;
          }
        }
        return '';
      }

      final streetNumber = componentValue('street_number');
      final route = componentValue('route');
      final street = [
        streetNumber,
        route,
      ].where((part) => part.trim().isNotEmpty).join(' ');
      final city = _firstNonEmpty([
        componentValue('locality'),
        componentValue('postal_town'),
        componentValue('sublocality_level_1'),
        componentValue('administrative_area_level_2'),
        componentValue('sublocality'),
      ]);
      final state = _firstNonEmpty([
        componentValue('administrative_area_level_1'),
        componentValue('administrative_area_level_2'),
      ]);
      final countryName = componentValue('country');
      final countryCode = componentValue(
        'country',
        shortName: true,
      ).toUpperCase();
      final postalCode = componentValue('postal_code');
      final postalSuffix = componentValue('postal_code_suffix');
      final completePostalCode = postalSuffix.isNotEmpty
          ? '$postalCode-$postalSuffix'
          : postalCode;
      addressController.text = street.isNotEmpty
          ? street
          : (place.address ?? address['address'] ?? '');
      cityController.text = city;
      stateController.text = state;
      zipController.text = completePostalCode;
      if (countryCode.isNotEmpty) {
        final matchingCountry = countries.where(
          (country) => country.code == countryCode,
        );
        if (matchingCountry.isNotEmpty) {
          selectedCountry.value = countryCode;
          selectedPhoneCountryCode.value = countryCode;
          selectedCountryName.value = countryName.isNotEmpty
              ? countryName
              : matchingCountry.first.name;
        } else {
          selectedCountry.value = countryCode;
          selectedCountryName.value = countryName;
        }
      }
      debugPrint('[ADDRESS] Place selected successfully.');
      debugPrint('[ADDRESS] Street: ${addressController.text}');
      debugPrint('[ADDRESS] City: ${cityController.text}');
      debugPrint('[ADDRESS] State: ${stateController.text}');
      debugPrint('[ADDRESS] ZIP: ${zipController.text}');
      debugPrint('[ADDRESS] Country: ${selectedCountry.value}');
      debugPrint('[ADDRESS] Phone prefix: $selectedDialCode');
      update();
    } catch (e, stackTrace) {
      debugPrint('[ADDRESS] Google Places details error: $e');
      debugPrint('$stackTrace');
      Get.snackbar(
        'Address error',
        'Unable to retrieve this address. Please try another suggestion.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isSelectingPlace = false;
    }
  }

  String _firstNonEmpty(List<String> values) {
    for (final value in values) {
      if (value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return '';
  }

  String _formattedPhone() {
    final phone = phoneController.text.trim();
    if (phone.isEmpty) return '';
    if (phone.startsWith('+')) {
      final digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
      return digits;
    }
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    return '$selectedDialCode$digits';
  }

  Future<bool> saveAddress() async {
    if (isSaving.value) return false;
    if (!(formKey.currentState?.validate() ?? false)) {
      return false;
    }
    if (selectedCountry.value.isEmpty) {
      Get.snackbar(
        'Required',
        'Please select a country.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
    if (addressController.text.trim().isEmpty ||
        cityController.text.trim().isEmpty ||
        zipController.text.trim().isEmpty) {
      Get.snackbar(
        'Required',
        'Please complete the address, city and ZIP code.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
    try {
      isSaving.value = true;
      debugPrint('[ADDRESS] Checking existing Shopify addresses.');
      final addressesResult = await functions
          .httpsCallable('getCustomerAddresses')
          .call();
      final addressesData = Map<String, dynamic>.from(
        addressesResult.data as Map,
      );
      final existingAddresses =
          (addressesData['addresses'] as List<dynamic>?) ?? [];
      final isFirstAddress = existingAddresses.isEmpty;
      final addressData = {
        'firstName': firstNameController.text.trim(),
        'lastName': lastNameController.text.trim(),
        'company': companyController.text.trim(),
        'address1': addressController.text.trim(),
        'address2': apartmentController.text.trim(),
        'city': cityController.text.trim(),
        'province': stateController.text.trim(),
        'countryCode': selectedCountry.value,
        'zip': zipController.text.trim(),
        'phone': _formattedPhone(),
      };
      debugPrint('[ADDRESS] Saving address to Shopify.');
      debugPrint('[ADDRESS] Country code: ${selectedCountry.value}');
      debugPrint('[ADDRESS] Phone: ${addressData['phone']}');
      final result = await functions
          .httpsCallable('createCustomerAddress')
          .call({
            'address': addressData,
            'type': 'Home',
            'setAsDefault': isFirstAddress,
          });
      final response = Map<String, dynamic>.from(result.data as Map);
      if (response['success'] == false) {
        throw Exception(
          response['message'] ?? 'Shopify could not save the address.',
        );
      }
      debugPrint('[ADDRESS] Address saved successfully.');
      Get.snackbar(
        'Success',
        'Address saved successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } on FirebaseFunctionsException catch (e, stackTrace) {
      debugPrint('[ADDRESS] Firebase error: ${e.code} ${e.message}');
      debugPrint('$stackTrace');
      Get.snackbar(
        'Error',
        e.message ?? 'Unable to save your address. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } catch (e, stackTrace) {
      debugPrint('[ADDRESS] Save error: $e');
      debugPrint('$stackTrace');
      Get.snackbar(
        'Error',
        'Unable to save address. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    phoneController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    companyController.dispose();
    addressController.dispose();
    apartmentController.dispose();
    cityController.dispose();
    stateController.dispose();
    zipController.dispose();
    super.onClose();
  }
}
