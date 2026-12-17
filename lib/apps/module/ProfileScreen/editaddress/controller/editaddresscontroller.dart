import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:country_picker/country_picker.dart';
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:maliaextention/color/colorstheam.dart';

class Editaddresscontroller extends GetxController {
  // =========================================================
  // SERVICES
  // =========================================================

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFunctions _functions =
  FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );
  bool _isResettingForm = false;
  static const String _googlePlacesApiKey =
      Colorstheam.GoogleApiKey;

  FlutterGooglePlacesSdk? places;

  // =========================================================
  // FORM CONTROLLERS
  // =========================================================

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

  // =========================================================
  // EDIT ADDRESS STATE
  // =========================================================

  String? editingAddressId;
  String? _editingCustomerUid;

  bool get isEditing =>
      editingAddressId != null &&
          editingAddressId!.isNotEmpty;

  final RxBool isDefaultAddress = false.obs;

  final RxBool isSaving = false.obs;
  final RxBool isSearching = false.obs;
  final RxBool isFetchingPlaceDetails = false.obs;

  final RxBool isAddressSelected = false.obs;
  final RxBool isExistingAddressUnchanged = false.obs;

  final RxString selectedPlaceId = ''.obs;
  final RxString countryError = ''.obs;

  Map<String, String> _originalAddress = {};

  // =========================================================
  // DYNAMIC COUNTRY
  // =========================================================

  final RxString selectedCountry = 'US'.obs;

  final RxString selectedCountryName =
      'United States'.obs;

  final RxString selectedPhoneCountryCode = 'US'.obs;

  final Rx<Country> selectedCountryData =
      Country.parse('US').obs;

  Country get selectedCountryModel =>
      selectedCountryData.value;

  String get selectedDialCode =>
      '+${selectedCountryData.value.phoneCode}';

  // =========================================================
  // GOOGLE PLACES STATE
  // =========================================================

  final RxList<Map<String, String>> addressSuggestions =
      <Map<String, String>>[].obs;

  Timer? _searchDebounce;

  String _lastSearch = '';

  int _searchRequestId = 0;
  int _placeSelectionRequestId = 0;

  // =========================================================
  // DYNAMIC CUSTOMER AUTHENTICATION
  // =========================================================

  String? get customerUid {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      return null;
    }

    return user.uid;
  }

  // =========================================================
  // INITIALIZATION
  // =========================================================

  @override
  void onInit() {
    super.onInit();

    debugPrint(
      '[EDIT ADDRESS QA] Controller initialized.',
    );

    if (_googlePlacesApiKey.trim().isNotEmpty) {
      try {
        places = FlutterGooglePlacesSdk(
          _googlePlacesApiKey,
          useNewApi: true,
        );

        debugPrint(
          '[EDIT ADDRESS QA] Google Places initialized.',
        );
      } catch (e) {
        debugPrint(
          '[EDIT ADDRESS QA] Google Places initialization failed.',
        );
      }
    } else {
      debugPrint(
        '[EDIT ADDRESS QA] Google Places API key missing.',
      );
    }
  }

  // =========================================================
  // HELPERS
  // =========================================================

  String _firstNonEmpty(List<String> values) {
    for (final value in values) {
      if (value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    return '';
  }

  String _stringValue(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  void _showError(String message) {
    Get.snackbar(
      'Error',
      message,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Map<String, String> _currentLocation() {
    return {
      'address1': addressController.text.trim(),
      'city': cityController.text.trim(),
      'province': stateController.text.trim(),
      'zip': zipController.text.trim(),
      'countryCode': selectedCountry.value,
    };
  }

  bool _hasUnchangedLocation() {
    if (!isExistingAddressUnchanged.value ||
        _originalAddress.isEmpty) {
      return false;
    }

    final current = _currentLocation();

    return _originalAddress.entries.every(
          (entry) => current[entry.key] == entry.value,
    );
  }

  void _cancelAddressSearch() {
    _searchDebounce?.cancel();

    _searchRequestId++;
    _lastSearch = '';

    addressSuggestions.clear();

    isSearching.value = false;
  }

  // =========================================================
  // INVALIDATE ADDRESS SELECTION
  // =========================================================

  void _invalidateAddressSelection() {
    final hadSelection =
        isAddressSelected.value ||
            isExistingAddressUnchanged.value ||
            selectedPlaceId.value.isNotEmpty ||
            isFetchingPlaceDetails.value;

    _placeSelectionRequestId++;

    isAddressSelected.value = false;
    isExistingAddressUnchanged.value = false;

    selectedPlaceId.value = '';

    isFetchingPlaceDetails.value = false;

    cityController.clear();
    stateController.clear();
    zipController.clear();

    if (hadSelection) {
      debugPrint(
        '[EDIT ADDRESS QA] Previous address selection invalidated.',
      );
    }
  }

  // =========================================================
  // LOAD EXISTING SHOPIFY ADDRESS
  // =========================================================

  void setAddressForEdit(Map<String, dynamic> address) {
    if (isSaving.value) return;

    debugPrint(
      '[EDIT ADDRESS QA] ========== LOAD EDIT ADDRESS START ==========',
    );

    resetForm();

    final uid = customerUid;

    if (uid == null) {
      _showError('Please sign in to edit your address.');
      return;
    }

    _editingCustomerUid = uid;

    editingAddressId = _stringValue(address['id']);

    if (editingAddressId!.isEmpty) {
      editingAddressId = null;

      debugPrint(
        '[EDIT ADDRESS QA] Existing address ID missing.',
      );

      _showError('Address not found.');

      return;
    }

    firstNameController.text =
        _stringValue(address['firstName']);

    lastNameController.text =
        _stringValue(address['lastName']);

    companyController.text =
        _stringValue(address['company']);

    addressController.text = _firstNonEmpty([
      _stringValue(address['address1']),
      _stringValue(address['address']),
    ]);

    apartmentController.text =
        _stringValue(address['address2']);

    cityController.text =
        _stringValue(address['city']);

    stateController.text = _firstNonEmpty([
      _stringValue(address['province']),
      _stringValue(address['state']),
    ]);

    zipController.text = _firstNonEmpty([
      _stringValue(address['zip']),
      _stringValue(address['postalCode']),
    ]);

    isDefaultAddress.value =
        address['isDefault'] == true;

    // Resolve the existing address country dynamically.
    String countryCode = _firstNonEmpty([
      _stringValue(address['countryCodeV2']),
      _stringValue(address['countryCode']),
      _stringValue(address['isoCode']),
    ]).toUpperCase();

    final existingCountryName =
    _stringValue(address['country']);

    if (countryCode.isEmpty &&
        existingCountryName.length == 2) {
      countryCode = existingCountryName.toUpperCase();
    }

    if (countryCode.isNotEmpty) {
      try {
        final country = Country.parse(countryCode);

        selectedCountryData.value = country;

        selectedCountry.value = country.countryCode;

        selectedCountryName.value = country.name;

        selectedPhoneCountryCode.value =
            country.countryCode;
      } catch (e) {
        countryError.value =
        'Please select a valid country.';

        debugPrint(
          '[EDIT ADDRESS QA] Existing country could not be resolved.',
        );
      }
    } else {
      countryError.value =
      'Please select your address country.';

      debugPrint(
        '[EDIT ADDRESS QA] Existing country ISO code missing.',
      );
    }

    // Populate the existing phone number without
    // duplicating the international dial code.
    final existingPhone =
    _stringValue(address['phone']);

    phoneController.text = existingPhone;

    if (existingPhone.isNotEmpty &&
        countryError.value.isEmpty) {
      try {
        final isoCode = IsoCode.values.firstWhere(
              (code) =>
          code.name ==
              selectedPhoneCountryCode.value,
        );

        final parsedPhone = PhoneNumber.parse(
          existingPhone,
          callerCountry: isoCode,
        );

        if (parsedPhone.isoCode == isoCode) {
          phoneController.text = parsedPhone.nsn;
        }
      } catch (e) {
        debugPrint(
          '[EDIT ADDRESS QA] Existing phone parsing unavailable.',
        );
      }
    }

    _originalAddress = _currentLocation();

    // Existing Shopify addresses can be retained
    // without forcing a new autocomplete selection.
    isExistingAddressUnchanged.value =
        countryError.value.isEmpty &&
            addressController.text.trim().isNotEmpty &&
            cityController.text.trim().isNotEmpty &&
            stateController.text.trim().isNotEmpty &&
            zipController.text.trim().isNotEmpty;

    isAddressSelected.value = false;

    selectedPlaceId.value = '';

    addressSuggestions.clear();

    debugPrint(
      '[EDIT ADDRESS QA] Authentication: VALID',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Existing address ID available: true',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Existing address fields populated.',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Country: ${selectedCountry.value}',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Phone prefix: $selectedDialCode',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Default address: ${isDefaultAddress.value}',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Existing location retained: '
          '${isExistingAddressUnchanged.value}',
    );

    debugPrint(
      '[EDIT ADDRESS QA] ========== LOAD EDIT ADDRESS SUCCESS ==========',
    );

    update();
  }

  // =========================================================
  // SELECT COUNTRY
  // =========================================================

  void selectCountry(Country country) {
    if (isSaving.value) return;

    final countryCode =
    country.countryCode.toUpperCase();

    if (selectedCountry.value == countryCode &&
        countryError.value.isEmpty) {
      return;
    }

    _invalidateAddressSelection();

    _cancelAddressSearch();

    selectedCountryData.value = country;

    selectedCountry.value = countryCode;

    selectedCountryName.value = country.name;

    selectedPhoneCountryCode.value = countryCode;

    addressController.clear();
    apartmentController.clear();
    cityController.clear();
    stateController.clear();
    zipController.clear();

    countryError.value = '';

    debugPrint(
      '[EDIT ADDRESS QA] Country changed: $countryCode',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Phone dial code: $selectedDialCode',
    );

    debugPrint(
      '[EDIT ADDRESS QA] New autocomplete selection required.',
    );

    update();
  }

  // =========================================================
  // SEARCH GOOGLE PLACES
  // =========================================================

  Future<void> searchAddress(String query) async {
    if (_isResettingForm || isSaving.value || !isEditing) {
      debugPrint(
        '[EDIT ADDRESS QA] Address search skipped: '
            'Form reset, saving or no active address.',
      );
      return;
    }
    if (isSaving.value) return;

    _invalidateAddressSelection();

    final searchText = query.trim();

    _lastSearch = searchText;

    final requestId = ++_searchRequestId;

    _searchDebounce?.cancel();

    addressSuggestions.clear();

    if (searchText.length < 3 ||
        countryError.value.isNotEmpty) {
      isSearching.value = false;
      return;
    }

    if (places == null) {
      debugPrint(
        '[EDIT ADDRESS QA] Google Places is not initialized.',
      );

      isSearching.value = false;
      return;
    }

    isSearching.value = true;

    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
          () {
        _performAddressSearch(
          searchText,
          requestId,
        );
      },
    );
  }

  Future<void> _performAddressSearch(
      String searchText,
      int requestId,
      ) async {
    try {
      if (isClosed ||
          requestId != _searchRequestId) {
        return;
      }

      debugPrint(
        '[EDIT ADDRESS QA] Searching Google Places.',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Search country: '
            '${selectedCountry.value}',
      );

      final response =
      await places!.findAutocompletePredictions(
        searchText,
        countries: [selectedCountry.value],
      );

      if (isClosed ||
          requestId != _searchRequestId ||
          searchText != _lastSearch) {
        return;
      }

      addressSuggestions.assignAll(
        response.predictions.map((prediction) {
          return {
            'placeId': prediction.placeId,
            'primaryText': prediction.primaryText,
            'secondaryText': prediction.secondaryText,

            // Compatibility with the existing view.
            'address': prediction.primaryText,
            'location': prediction.secondaryText,
          };
        }).toList(),
      );

      debugPrint(
        '[EDIT ADDRESS QA] Suggestions received: '
            '${addressSuggestions.length}',
      );
    } catch (e) {
      if (isClosed ||
          requestId != _searchRequestId) {
        return;
      }

      addressSuggestions.clear();

      debugPrint(
        '[EDIT ADDRESS QA] Address search failed: '
            '${e.runtimeType}',
      );
    } finally {
      if (!isClosed &&
          requestId == _searchRequestId) {
        isSearching.value = false;
      }
    }
  }

  // =========================================================
  // SELECT GOOGLE PLACES ADDRESS
  // =========================================================

  Future<void> selectAddress(
      Map<String, String> address,
      ) async {
    if (isSaving.value ||
        isFetchingPlaceDetails.value) {
      return;
    }

    final placeId = address['placeId'];

    if (placeId == null || placeId.isEmpty) {
      debugPrint(
        '[EDIT ADDRESS QA] Selected place ID missing.',
      );
      return;
    }

    if (places == null) {
      _showError('Google Places is not configured.');
      return;
    }

    _invalidateAddressSelection();

    final requestId = ++_placeSelectionRequestId;

    final requestedCountry = selectedCountry.value;

    try {
      isFetchingPlaceDetails.value = true;

      _cancelAddressSearch();

      debugPrint(
        '[EDIT ADDRESS QA] ========== SELECT ADDRESS START ==========',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Fetching Google Places details.',
      );
      final response = await places!.fetchPlace(
        placeId,
        fields: const [
          PlaceField.Address,
          PlaceField.AddressComponents,
        ],
      );

      if (isClosed ||
          requestId != _placeSelectionRequestId) {
        return;
      }

      final place = response.place;

      if (place == null) {
        throw Exception(
          'Google Places returned no address details.',
        );
      }

      final components =
          place.addressComponents ?? [];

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

      final streetNumber =
      componentValue('street_number');

      final route = componentValue('route');

      final street = [
        streetNumber,
        route,
      ].where((part) {
        return part.trim().isNotEmpty;
      }).join(' ');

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

      final countryCode = componentValue(
        'country',
        shortName: true,
      ).toUpperCase();

      final countryName =
      componentValue('country');

      final postalCode =
      componentValue('postal_code');

      final postalSuffix =
      componentValue('postal_code_suffix');

      final completePostalCode =
      postalCode.isNotEmpty &&
          postalSuffix.isNotEmpty
          ? '$postalCode-$postalSuffix'
          : postalCode;

      if (countryCode.isEmpty ||
          countryCode != requestedCountry) {
        debugPrint(
          '[EDIT ADDRESS QA] Country mismatch.',
        );

        _showError(
          'Please select an address within your selected country.',
        );

        return;
      }

      if (street.trim().isEmpty ||
          city.trim().isEmpty ||
          state.trim().isEmpty ||
          postalCode.trim().isEmpty) {
        debugPrint(
          '[EDIT ADDRESS QA] Incomplete address components.',
        );

        _showError(
          'Please select a complete street address.',
        );

        return;
      }

      final country = Country.parse(countryCode);

      addressController.text = street;
      cityController.text = city;
      stateController.text = state;
      zipController.text = completePostalCode;

      selectedCountryData.value = country;

      selectedCountry.value = countryCode;

      selectedCountryName.value =
      countryName.isNotEmpty
          ? countryName
          : country.name;

      selectedPhoneCountryCode.value =
          countryCode;

      countryError.value = '';

      selectedPlaceId.value = placeId;

      isAddressSelected.value = true;

      isExistingAddressUnchanged.value = false;

      addressSuggestions.clear();

      debugPrint(
        '[EDIT ADDRESS QA] Place selected successfully.',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Address components validated.',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Country: $countryCode',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Phone prefix: $selectedDialCode',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Autocomplete selection valid: true',
      );

      debugPrint(
        '[EDIT ADDRESS QA] ========== SELECT ADDRESS SUCCESS ==========',
      );

      update();
    } catch (e) {
      if (isClosed ||
          requestId != _placeSelectionRequestId) {
        return;
      }

      isAddressSelected.value = false;

      selectedPlaceId.value = '';

      debugPrint(
        '[EDIT ADDRESS QA] Google Places details failed: '
            '${e.runtimeType}',
      );

      _showError(
        'Unable to retrieve this address. Please try again.',
      );
    } finally {
      if (!isClosed &&
          requestId == _placeSelectionRequestId) {
        isFetchingPlaceDetails.value = false;
      }
    }
  }

  // =========================================================
  // INTERNATIONAL PHONE VALIDATION
  // =========================================================

  String _formattedPhone() {
    final rawPhone = phoneController.text.trim();

    if (rawPhone.isEmpty) return '';

    if (!RegExp(
      r'^\+?[0-9\s().-]+$',
    ).hasMatch(rawPhone)) {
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
          '[EDIT ADDRESS QA] Phone country mismatch.',
        );

        return '';
      }

      if (!phoneNumber.isValid()) {
        debugPrint(
          '[EDIT ADDRESS QA] Invalid phone number format.',
        );

        return '';
      }

      return '+${phoneNumber.countryCode}${phoneNumber.nsn}';
    } catch (e) {
      debugPrint(
        '[EDIT ADDRESS QA] Phone parsing failed: '
            '${e.runtimeType}',
      );

      return '';
    }
  }

  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      debugPrint(
        '[EDIT ADDRESS QA] Phone validation failed: Empty.',
      );

      return 'Please enter your phone number';
    }

    final formattedPhone = _formattedPhone();

    if (formattedPhone.isEmpty) {
      debugPrint(
        '[EDIT ADDRESS QA] Phone validation failed | '
            'Country: ${selectedPhoneCountryCode.value}',
      );

      return 'Please enter a valid phone number';
    }

    debugPrint(
      '[EDIT ADDRESS QA] Phone validation passed | '
          'Country: ${selectedPhoneCountryCode.value} | '
          'International format: true',
    );

    return null;
  }

  // =========================================================
  // UPDATE EXISTING SHOPIFY ADDRESS
  // =========================================================

  Future<bool> saveAddress() async {
    debugPrint(
      '[EDIT ADDRESS QA] ========== UPDATE ADDRESS START ==========',
    );

    if (isSaving.value) {
      debugPrint(
        '[EDIT ADDRESS QA] Duplicate update blocked.',
      );

      return false;
    }

    final uid = customerUid;

    if (uid == null ||
        uid != _editingCustomerUid) {
      debugPrint(
        '[EDIT ADDRESS QA] Authentication failed.',
      );

      _showError(
        'Please sign in again to update your address.',
      );

      return false;
    }

    final addressId = editingAddressId;

    if (addressId == null ||
        addressId.trim().isEmpty) {
      debugPrint(
        '[EDIT ADDRESS QA] Existing address ID missing.',
      );

      _showError('Address not found.');

      return false;
    }

    if (isFetchingPlaceDetails.value) {
      debugPrint(
        '[EDIT ADDRESS QA] Update blocked: Fetching address details.',
      );

      Get.snackbar(
        'Please wait',
        'We are retrieving your address details.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    }

    final hasValidAutocomplete =
        isAddressSelected.value &&
            selectedPlaceId.value.isNotEmpty;

    final hasExistingLocation =
    _hasUnchangedLocation();

    if (!hasValidAutocomplete &&
        !hasExistingLocation) {
      debugPrint(
        '[EDIT ADDRESS QA] Update blocked: No valid autocomplete selection.',
      );

      Get.snackbar(
        'Select address',
        'Please select an address from the suggestions.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    }

    debugPrint(
      '[EDIT ADDRESS QA] Authentication: VALID',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Existing address ID available: true',
    );

    debugPrint(
      '[EDIT ADDRESS QA] Location validation passed.',
    );

    if (!(formKey.currentState?.validate() ?? false)) {
      debugPrint(
        '[EDIT ADDRESS QA] FORM VALIDATION FAILED.',
      );

      return false;
    }

    if (countryError.value.isNotEmpty ||
        addressController.text.trim().isEmpty ||
        cityController.text.trim().isEmpty ||
        stateController.text.trim().isEmpty ||
        zipController.text.trim().isEmpty) {
      _showError(
        'Please select a complete address.',
      );

      return false;
    }

    final formattedPhone = _formattedPhone();

    if (formattedPhone.isEmpty) {
      _showError(
        'Please enter a valid phone number.',
      );

      return false;
    }

    debugPrint(
      '[EDIT ADDRESS QA] FORM VALIDATION PASSED.',
    );

    // Capture the address before starting the API request.
    final Map<String, dynamic> addressData = {
      'firstName': firstNameController.text.trim(),
      'lastName': lastNameController.text.trim(),
      'company': companyController.text.trim(),
      'address1': addressController.text.trim(),
      'address2': apartmentController.text.trim(),
      'city': cityController.text.trim(),
      'province': stateController.text.trim(),
      'countryCode': selectedCountry.value,
      'zip': zipController.text.trim(),
      'phone': formattedPhone,
    };

    try {
      isSaving.value = true;

      debugPrint(
        '[EDIT ADDRESS QA] Calling updateCustomerAddress.',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Country: '
            '${selectedCountry.value}',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Preserving existing default status.',
      );

      final callable = _functions.httpsCallable(
        'updateCustomerAddress',
      );

      final result = await callable.call({
        'addressId': addressId,
        'address': addressData,
      });

      final rawData = result.data;

      if (rawData is! Map) {
        throw Exception(
          'Invalid address update response.',
        );
      }

      final data =
      Map<String, dynamic>.from(rawData);

      if (data['success'] != true) {
        throw Exception(
          'Shopify address update was unsuccessful.',
        );
      }

      final updatedAddress = data['address'];

      if (updatedAddress is! Map ||
          _stringValue(updatedAddress['id']).isEmpty) {
        throw Exception(
          'Updated address ID missing.',
        );
      }

      if (_stringValue(updatedAddress['id']) !=
          addressId) {
        throw Exception(
          'Updated address ID does not match.',
        );
      }

      debugPrint(
        '[EDIT ADDRESS QA] Shopify address update confirmed.',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Updated address ID available: true',
      );

      debugPrint(
        '[EDIT ADDRESS QA] ========== UPDATE ADDRESS SUCCESS ==========',
      );

      Get.snackbar(
        'Success',
        'Address updated successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } on FirebaseFunctionsException catch (e) {
      debugPrint(
        '[EDIT ADDRESS QA] Firebase update failed: ${e.code}',
      );

      _showError(
        e.message ??
            'Unable to update address. Please try again.',
      );

      return false;
    } catch (e) {
      debugPrint(
        '[EDIT ADDRESS QA] Address update failed: '
            '${e.runtimeType}',
      );

      _showError(
        'Unable to update address. Please try again.',
      );

      return false;
    } finally {
      if (!isClosed) {
        isSaving.value = false;
      }
    }
  }

  // =========================================================
  // RESET FORM
  // =========================================================

  void resetForm() {
    if (isSaving.value || _isResettingForm) return;

    _isResettingForm = true;

    try {
      debugPrint(
        '[EDIT ADDRESS QA] ========== FORM RESET START ==========',
      );

      // Cancel pending Google Places requests.
      _cancelAddressSearch();

      // Invalidate existing address selection.
      _invalidateAddressSelection();

      // Clear editing identity.
      editingAddressId = null;
      _editingCustomerUid = null;

      // Reset form validation.
      formKey.currentState?.reset();

      // Clear original address data.
      _originalAddress.clear();

      // Clear all text controllers.
      firstNameController.clear();
      lastNameController.clear();
      companyController.clear();
      phoneController.clear();
      addressController.clear();
      apartmentController.clear();
      cityController.clear();
      stateController.clear();
      zipController.clear();

      // Restore default country.
      final defaultCountry = Country.parse('US');

      selectedCountryData.value = defaultCountry;

      selectedCountry.value =
          defaultCountry.countryCode;

      selectedCountryName.value =
          defaultCountry.name;

      selectedPhoneCountryCode.value =
          defaultCountry.countryCode;

      // Reset address selection states.
      isDefaultAddress.value = false;

      isAddressSelected.value = false;

      isExistingAddressUnchanged.value = false;

      selectedPlaceId.value = '';

      countryError.value = '';

      // Clear Google Places states.
      addressSuggestions.clear();

      isSearching.value = false;

      isFetchingPlaceDetails.value = false;

      debugPrint(
        '[EDIT ADDRESS QA] All address fields cleared.',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Default country restored: US',
      );

      debugPrint(
        '[EDIT ADDRESS QA] Edit address form reset.',
      );

      update();
    } finally {
      // Cancel any search triggered during form reset.
      _cancelAddressSearch();

      // Always release the reset guard.
      _isResettingForm = false;

      debugPrint(
        '[EDIT ADDRESS QA] Pending autocomplete searches cancelled.',
      );

      debugPrint(
        '[EDIT ADDRESS QA] ========== FORM RESET END ==========',
      );
    }
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void onClose() {
    _searchDebounce?.cancel();

    _searchRequestId++;
    _placeSelectionRequestId++;

    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    companyController.dispose();
    addressController.dispose();
    apartmentController.dispose();
    cityController.dispose();
    stateController.dispose();
    zipController.dispose();
    debugPrint(
      '[EDIT ADDRESS QA] Controller disposed.',
    );

    super.onClose();
  }
}