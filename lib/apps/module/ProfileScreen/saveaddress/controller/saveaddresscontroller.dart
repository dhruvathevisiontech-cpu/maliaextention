import 'dart:async';
import 'package:country_picker/country_picker.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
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
  final RxString lastSavedAddressId = ''.obs;
  final RxList<Map<String, String>> addressSuggestions =
      <Map<String, String>>[].obs;
  final RxString countryError = ''.obs;
  final Rx<Country> selectedCountryData =
      Country.parse('US').obs;
  Timer? _searchDebounce;
  String _lastSearch = '';
  int _searchRequestId = 0;
  final RxBool isAddressSelected = false.obs;
  final RxBool isFetchingPlaceDetails = false.obs;
  final RxString selectedPlaceId = ''.obs;

  int _placeSelectionRequestId = 0;
  void _invalidateAddressSelection() {
    final hadSelection =
        isAddressSelected.value ||
            selectedPlaceId.value.isNotEmpty ||
            isFetchingPlaceDetails.value;

    _placeSelectionRequestId++;

    isAddressSelected.value = false;
    selectedPlaceId.value = '';
    isFetchingPlaceDetails.value = false;
    cityController.clear();
    stateController.clear();
    zipController.clear();

    if (hadSelection) {
      debugPrint(
        '[ADDRESS QA] Previous address selection invalidated.',
      );
    }
  }
  @override
  void onInit() {
    super.onInit();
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

  Country get selectedCountryModel {
    return selectedCountryData.value;
  }

  String get selectedDialCode {
    return '+${selectedCountryData.value.phoneCode}';
  }
  void _syncPhoneCountryCode() {
    selectedPhoneCountryCode.value = selectedCountry.value;
  }

  void selectCountry(Country country) {
    final countryCode = country.countryCode.toUpperCase();

    if (selectedCountry.value == countryCode) {
      return;
    }

    _invalidateAddressSelection();

    selectedCountryData.value = country;
    selectedCountry.value = countryCode;
    selectedCountryName.value = country.name;
    selectedPhoneCountryCode.value = countryCode;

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

    countryError.value = '';

    debugPrint('[ADDRESS QA] Country changed: $countryCode');
    debugPrint('[ADDRESS QA] Phone dial code: $selectedDialCode');
    debugPrint('[ADDRESS QA] New autocomplete selection required.');

    update();
  }

  Future<void> searchAddress(String query) async {
    if (isSaving.value) return;

    _invalidateAddressSelection();

    final searchText = query.trim();

    _lastSearch = searchText;

    final requestId = ++_searchRequestId;

    _searchDebounce?.cancel();

    addressSuggestions.clear();

    if (searchText.length < 3) {
      isSearching.value = false;
      return;
    }

    if (places == null) {
      debugPrint(
        '[ADDRESS QA] Google Places is not initialized.',
      );

      isSearching.value = false;
      return;
    }

    isSearching.value = true;

    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
          () {
        _performAddressSearch(searchText, requestId);
      },
    );
  }

  Future<void> _performAddressSearch(String searchText, int requestId) async {
    try {
      debugPrint(
        '[ADDRESS QA] Searching address | '
            'Query length: ${searchText.length}',
      );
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
    if (isSaving.value || isFetchingPlaceDetails.value) {
      return;
    }

    final placeId = address['placeId'];

    if (placeId == null || placeId.isEmpty) {
      debugPrint('[ADDRESS QA] Selected suggestion has no place ID.');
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

    _invalidateAddressSelection();

    final requestId = ++_placeSelectionRequestId;
    final requestedCountry = selectedCountry.value;

    try {
      isFetchingPlaceDetails.value = true;

      _searchDebounce?.cancel();
      _searchRequestId++;

      isSearching.value = false;
      addressSuggestions.clear();

      debugPrint(
        '[ADDRESS QA] ========== SELECT ADDRESS START ==========',
      );

      debugPrint('[ADDRESS QA] Fetching Google Places details.');
      final response = await places!.fetchPlace(
        placeId,
        fields: const [
          PlaceField.Address,
          PlaceField.AddressComponents,
        ],
      );

      if (isClosed || requestId != _placeSelectionRequestId) {
        return;
      }

      final place = response.place;

      if (place == null) {
        throw Exception('Google Places returned no address details.');
      }

      final components = place.addressComponents ?? [];

      String componentValue(
          String type, {
            bool shortName = false,
          }) {
        for (final component in components) {
          if (component.types.contains(type)) {
            return shortName
                ? component.shortName
                : component.name;
          }
        }

        return '';
      }

      final streetNumber = componentValue('street_number');
      final route = componentValue('route');

      final street = [
        streetNumber,
        route,
      ].where(
            (part) => part.trim().isNotEmpty,
      ).join(' ');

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

      final completePostalCode =
      postalCode.isNotEmpty && postalSuffix.isNotEmpty
          ? '$postalCode-$postalSuffix'
          : postalCode;

      // Validate the country against the country picker selection.
      if (countryCode.isEmpty ||
          countryCode != requestedCountry) {
        debugPrint('[ADDRESS QA] Country mismatch.');

        Get.snackbar(
          'Invalid address',
          'Please select an address within your selected country.',
          snackPosition: SnackPosition.BOTTOM,
        );

        return;
      }

      // Use country_picker instead of the static country list.
      final resolvedCountry = Country.parse(countryCode);

      if (street.trim().isEmpty ||
          city.trim().isEmpty ||
          state.trim().isEmpty ||
          postalCode.trim().isEmpty) {
        debugPrint('[ADDRESS QA] Incomplete address components.');

        Get.snackbar(
          'Incomplete address',
          'Please select a complete street address from the suggestions.',
          snackPosition: SnackPosition.BOTTOM,
        );

        return;
      }

      // Populate address fields.
      addressController.text = street;
      cityController.text = city;
      stateController.text = state;
      zipController.text = completePostalCode;

      // Update dynamic country information.
      selectedCountryData.value = resolvedCountry;
      selectedCountry.value = resolvedCountry.countryCode;
      selectedPhoneCountryCode.value = resolvedCountry.countryCode;

      selectedCountryName.value = countryName.isNotEmpty
          ? countryName
          : resolvedCountry.name;

      // Confirm successful autocomplete selection.
      selectedPlaceId.value = placeId;
      isAddressSelected.value = true;

      addressSuggestions.clear();

      debugPrint('[ADDRESS QA] Place selected successfully.');
      debugPrint('[ADDRESS QA] Address components validated.');
      debugPrint('[ADDRESS QA] Country: ${selectedCountry.value}');
      debugPrint('[ADDRESS QA] Phone prefix: $selectedDialCode');
      debugPrint('[ADDRESS QA] Autocomplete selection valid: true');

      debugPrint(
        '[ADDRESS QA] ========== SELECT ADDRESS SUCCESS ==========',
      );

      update();

    } catch (e, stackTrace) {
      if (isClosed || requestId != _placeSelectionRequestId) {
        return;
      }

      isAddressSelected.value = false;
      selectedPlaceId.value = '';

      debugPrint('[ADDRESS QA] Google Places details failed.');
      debugPrint('[ADDRESS QA] Error type: ${e.runtimeType}');
      debugPrint('$stackTrace');

      Get.snackbar(
        'Address error',
        'Unable to retrieve this address. Please try another suggestion.',
        snackPosition: SnackPosition.BOTTOM,
      );

    } finally {
      if (!isClosed && requestId == _placeSelectionRequestId) {
        isFetchingPlaceDetails.value = false;
      }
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
    final rawPhone = phoneController.text.trim();

    if (rawPhone.isEmpty) return '';

    if (!RegExp(r'^\+?[0-9\s().-]+$').hasMatch(rawPhone)) {
      return '';
    }

    try {
      final countryCode =
      selectedPhoneCountryCode.value.toUpperCase();

      final isoCode = IsoCode.values.firstWhere(
            (code) => code.name == countryCode,
      );

      final phoneNumber = PhoneNumber.parse(
        rawPhone,
        callerCountry: isoCode,
      );

      if (phoneNumber.isoCode != isoCode) {
        debugPrint(
          '[ADDRESS QA] Phone country mismatch.',
        );
        return '';
      }

      if (!phoneNumber.isValid()) {
        debugPrint(
          '[ADDRESS QA] Invalid phone number format.',
        );
        return '';
      }

      return '+${phoneNumber.countryCode}${phoneNumber.nsn}';
    } catch (e) {
      debugPrint(
        '[ADDRESS QA] Phone parsing failed: ${e.runtimeType}',
      );
      return '';
    }
  }
  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      debugPrint(
        '[ADDRESS QA] Phone validation failed: Empty.',
      );

      return 'Please enter your phone number';
    }

    final formattedPhone = _formattedPhone();

    if (formattedPhone.isEmpty) {
      debugPrint(
        '[ADDRESS QA] Phone validation failed | '
            'Country: ${selectedPhoneCountryCode.value}',
      );

      return 'Please enter a valid phone number';
    }

    debugPrint(
      '[ADDRESS QA] Phone validation passed | '
          'Country: ${selectedPhoneCountryCode.value} | '
          'International format: true',
    );

    return null;
  }
  void resetForm() {
    debugPrint(
      '[ADDRESS QA] ========== RESET ADDRESS FORM ==========',
    );
    lastSavedAddressId.value = '';
    _searchDebounce?.cancel();
    _searchRequestId++;
    _lastSearch = '';

    _invalidateAddressSelection();

    formKey.currentState?.reset();

    firstNameController.clear();
    lastNameController.clear();
    phoneController.clear();
    companyController.clear();
    addressController.clear();
    apartmentController.clear();
    cityController.clear();
    stateController.clear();
    zipController.clear();

    final defaultCountry = Country.parse('US');

    selectedCountryData.value = defaultCountry;
    selectedCountry.value = defaultCountry.countryCode;
    selectedCountryName.value = defaultCountry.name;
    selectedPhoneCountryCode.value = defaultCountry.countryCode;

    addressSuggestions.clear();
    countryError.value = '';
    isSearching.value = false;
    isFetchingPlaceDetails.value = false;

    debugPrint('[ADDRESS QA] All address fields cleared.');
    debugPrint('[ADDRESS QA] Selected Google Place cleared.');
    debugPrint('[ADDRESS QA] Address suggestions cleared.');

    debugPrint(
      '[ADDRESS QA] Default country restored: '
          '${selectedCountry.value}',
    );

    debugPrint(
      '[ADDRESS QA] Default phone prefix restored: '
          '$selectedDialCode',
    );

    debugPrint('[ADDRESS QA] Address form reset successfully.');

    update();
  }
  Future<bool> saveAddress() async {
    debugPrint(
      '[ADDRESS QA] ========== SAVE ADDRESS START ==========',
    );

    if (isSaving.value) {
      debugPrint(
        '[ADDRESS QA] Save already in progress.',
      );
      return false;
    }
    lastSavedAddressId.value = '';

    debugPrint(
      '[ADDRESS QA] Previous saved address ID cleared.',
    );
    if (isFetchingPlaceDetails.value) {
      debugPrint(
        '[ADDRESS QA] Save blocked: Fetching address details.',
      );

      Get.snackbar(
        'Please wait',
        'We are retrieving your address details.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    }

    if (!isAddressSelected.value ||
        selectedPlaceId.value.isEmpty) {
      debugPrint(
        '[ADDRESS QA] Save blocked: No valid autocomplete selection.',
      );

      Get.snackbar(
        'Select address',
        'Please select an address from the suggestions.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    }

    debugPrint(
      '[ADDRESS QA] Autocomplete selection validation passed.',
    );
    if (!(formKey.currentState?.validate() ?? false)) {
      debugPrint(
        '[ADDRESS QA] FORM VALIDATION FAILED.',
      );
      return false;
    }

    debugPrint(
      '[ADDRESS QA] FORM VALIDATION PASSED.',
    );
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
      if (addressesData['success'] != true ||
          addressesData['addresses'] is! List) {
        throw Exception(
          'Unable to verify existing customer addresses.',
        );
      }

      final existingAddresses =
      addressesData['addresses'] as List<dynamic>;

      debugPrint(
        '[ADDRESS QA] Existing addresses: '
            '${existingAddresses.length}',
      );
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
      debugPrint(
        '[ADDRESS QA] Formatted phone available: '
            '${addressData['phone']?.toString().isNotEmpty == true}',
      );
      final result = await functions
          .httpsCallable('createCustomerAddress')
          .call({
            'address': addressData,
            'type': 'Home',
            'setAsDefault': isFirstAddress,
          });
      final response = Map<String, dynamic>.from(result.data as Map);
      final savedAddress = response['address'];

      if (response['success'] != true ||
          savedAddress is! Map ||
          (savedAddress['id']?.toString().trim() ?? '').isEmpty) {
        throw Exception(
          response['message'] ??
              'Shopify could not save the address.',
        );
      }
// NEW: Retain the exact newly created Shopify address ID.
      lastSavedAddressId.value =
          savedAddress['id'].toString().trim();

      debugPrint(
        '[ADDRESS QA] Newly created address ID stored: '
            '${lastSavedAddressId.value.isNotEmpty}',
      );
      debugPrint(
        '[ADDRESS QA] Shopify address creation confirmed.',
      );

      debugPrint(
        '[ADDRESS QA] Address ID available: true',
      );

      debugPrint(
        '[ADDRESS QA] Default requested: $isFirstAddress',
      );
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
    _searchRequestId++;
    _placeSelectionRequestId++;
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
