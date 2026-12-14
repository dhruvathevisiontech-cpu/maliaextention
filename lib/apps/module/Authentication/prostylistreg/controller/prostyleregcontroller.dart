import 'dart:async';
import 'dart:io';
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/model/addressmodel.dart';
import 'package:maliaextention/color/colorstheam.dart';

class Prostyleregcontroller extends GetxController {
  void _log(String message) {
    debugPrint('[ProStylist] $message');
  }

  void _logError(String message, Object error, [StackTrace? stackTrace]) {
    debugPrint('[ProStylist] ERROR: $message');
    debugPrint('[ProStylist] Details: $error');
    if (stackTrace != null) {
      debugPrintStack(
        label: '[ProStylist] Stack trace',
        stackTrace: stackTrace,
      );
    }
  }

  void _validationLog(String field, bool isValid, {String? reason}) {
    if (isValid) {
      _log('VALIDATION PASSED: $field');
    } else {
      _log(
        'VALIDATION FAILED: $field'
        '${reason == null ? '' : ' - $reason'}',
      );
    }
  }

  final formKey = GlobalKey<FormState>();

  final firstnamecontroller = TextEditingController();
  final lastnamecontroller = TextEditingController();
  final emailcontroller = TextEditingController();
  final phonecontroller = TextEditingController();
  final addresscontroller = TextEditingController();
  final citycontroller = TextEditingController();
  var cityerror = "".obs;
  var iscityvalid = false.obs;
  final statecontroller = TextEditingController();
  final zipcodecontroller = TextEditingController();
  final countrycontroller = TextEditingController();
  final cosmetologylicensenumbercontroller = TextEditingController();
  static const String _placesApiKey = Colorstheam.GoogleApiKey;
  late final FlutterGooglePlacesSdk _places;
  Timer? _addressSearchDebounce;
  int _addressSearchRequestId = 0;
  final RxBool isAddressSearching = false.obs;
  final RxBool isAddressLoading = false.obs;
  bool get _isPlacesConfigured => _placesApiKey.isNotEmpty;
  var firstnameerror = "".obs;
  var isFirstnamevalid = false.obs;
  var lastnameerror = "".obs;
  var isLastnamevalid = false.obs;
  var emailerror = "".obs;
  var isemailvalid = false.obs;
  var phoneerror = "".obs;
  var isphonevalid = false.obs;
  var addresserror = "".obs;
  var isaddressvalid = false.obs;
  var selectedState = "".obs;
  var isAddressSelected = false.obs;
  var zipcodeerror = "".obs;
  var iszipcodevalid = false.obs;
  var cosmetologyerror = "".obs;
  var iscosmetologyvalid = false.obs;
  var selectedCountry = "".obs;
  var stateFieldTitle = "State / Province / Region".obs;
  final Rxn<PlatformFile> cosmetologyLicenseFile = Rxn<PlatformFile>();
  final RxString cosmetologyLicenseError = ''.obs;
  final RxBool isAccepted = false.obs;
  final RxBool isAccepted1 = false.obs;
  RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  var addressSuggestions = <AddressSuggestion>[].obs;
  final Rxn<PlatformFile> licenseFile = Rxn<PlatformFile>();
  final RxString licenseError = ''.obs;
  // ---------------------------------------------------------------------------
  // City validation
  // ---------------------------------------------------------------------------

  void validateCityLive(String value) {
    final city = value.trim();

    if (city.isEmpty) {
      cityerror.value = "";
      iscityvalid.value = false;
      _validationLog('City live', false, reason: 'Empty value');
      return;
    }

    if (city.length < 2 || !RegExp(r"^[a-zA-ZÀ-ÿ\s.'-]+$").hasMatch(city)) {
      cityerror.value = "Enter a valid city";
      iscityvalid.value = false;
      _validationLog('City live', false, reason: 'Invalid city format');
      return;
    }

    cityerror.value = "";
    iscityvalid.value = true;
    _validationLog('City live', true);
  }

  String? validateCityField(String? value) {
    final city = value?.trim() ?? '';

    if (city.isEmpty) {
      _validationLog('City field', false, reason: 'Required');
      return "City is required";
    }

    if (city.length < 2 || !RegExp(r"^[a-zA-ZÀ-ÿ\s.'-]+$").hasMatch(city)) {
      _validationLog('City field', false, reason: 'Invalid city format');
      return "Enter a valid city";
    }

    _validationLog('City field', true);
    return null;
  }

  Future<void> pickLicenseFile() async {
    _log('General license picker opened.');
    licenseError.value = '';
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (result == null || result.isEmpty) {
        _log('General license selection cancelled.');
        return;
      }
      final file = result.first;
      _log('General license file selected.');
      if (file.path == null || file.path!.isEmpty) {
        _log('General license validation failed: file path unavailable.');
        licenseError.value = 'Unable to access the selected file.';
        return;
      }
      final pickedFile = File(file.path!);
      final fileSize = await pickedFile.length();
      const maxSize = 10 * 1024 * 1024;
      _log(
        'General license file size: '
        '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB.',
      );
      if (fileSize > maxSize) {
        licenseFile.value = null;
        licenseError.value = 'File size must be less than 10 MB.';
        _log('General license validation failed: exceeds 10 MB.');
        return;
      }
      licenseFile.value = file;
      _log('General license selected and validated successfully.');
    } catch (e, stackTrace) {
      _logError('General license picker failed.', e, stackTrace);
      licenseError.value = 'Unable to select the license. Please try again.';
    }
  }

  Future<void> pickCosmetologyLicense() async {
    _log('Cosmetology license picker opened.');

    try {
      cosmetologyLicenseError.value = '';

      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
        withData: false,
      );

      if (result == null || result.isEmpty) {
        _log('Cosmetology license selection cancelled.');
        return;
      }

      final file = result.first;
      _log('Cosmetology license file selected.');

      if (file.path == null || file.path!.isEmpty) {
        _log('License validation failed: file path unavailable.');
        cosmetologyLicenseError.value = 'Unable to access the selected file.';
        return;
      }

      final extension = file.name.contains('.')
          ? file.name.split('.').last.toLowerCase()
          : '';

      if (!['jpg', 'jpeg', 'png', 'pdf'].contains(extension)) {
        cosmetologyLicenseFile.value = null;
        cosmetologyLicenseError.value =
            'Only JPG, PNG or PDF files are allowed.';
        _log('License validation failed: unsupported extension.');
        return;
      }

      _log('License extension validation passed: $extension.');

      final pickedFile = File(file.path!);
      final fileSize = await pickedFile.length();
      const maxSize = 20 * 1024 * 1024;

      _log(
        'Cosmetology license file size: '
        '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB.',
      );

      if (fileSize > maxSize) {
        cosmetologyLicenseFile.value = null;
        cosmetologyLicenseError.value = 'File size must not exceed 20 MB.';
        _log('License validation failed: exceeds 20 MB.');
        return;
      }

      cosmetologyLicenseFile.value = file;
      cosmetologyLicenseError.value = '';

      _log('Cosmetology license selected and validated successfully.');
    } catch (e, stackTrace) {
      _logError('Cosmetology license picker failed.', e, stackTrace);
      cosmetologyLicenseError.value =
          'Unable to select license file. Please try again.';
    }
  }

  // ---------------------------------------------------------------------------
  // Firebase account, Storage upload, and application submission
  // ---------------------------------------------------------------------------

  Future<String?> createFirebaseAccountAndUploadLicense() async {
    if (isSubmitting.value) {
      _log('Submission blocked: another submission is already in progress.');
      return null;
    }

    _log('========== APPLICATION SUBMISSION STARTED ==========');
    isSubmitting.value = true;

    try {
      final email = emailcontroller.text.trim().toLowerCase();
      final selectedFile = cosmetologyLicenseFile.value;

      _log('Step 1: Checking selected cosmetology license file.');

      if (selectedFile == null || selectedFile.path == null) {
        _validationLog(
          'Cosmetology license file',
          false,
          reason: 'No file selected or file path unavailable',
        );
        cosmetologyLicenseError.value =
            'Please upload your cosmetology license.';
        return null;
      }

      _validationLog('Cosmetology license file', true);

      _log('Step 2: Initializing Firebase Authentication.');

      final firebaseAuth = FirebaseAuth.instance;
      User? user = firebaseAuth.currentUser;

      if (user == null) {
        _log('No current Firebase user. Starting anonymous sign-in.');

        final credential = await firebaseAuth.signInAnonymously();
        user = credential.user;

        _log('Anonymous Firebase sign-in request completed.');
      } else {
        _log('Existing Firebase session found.');
      }

      if (user == null) {
        _log('Authentication failed: Firebase user is null.');
        throw Exception('Unable to initialize your application.');
      }

      _log('Firebase authentication successful.');

      final displayName =
          '${firstnamecontroller.text.trim()} '
          '${lastnamecontroller.text.trim()}';

      await user.updateDisplayName(displayName);
      _log('Firebase display name updated.');

      _log('Step 3: Validating license file extension.');

      final extension = selectedFile.name.contains('.')
          ? selectedFile.name.split('.').last.toLowerCase()
          : null;

      if (extension == null ||
          !['jpg', 'jpeg', 'png', 'pdf'].contains(extension)) {
        _validationLog(
          'Cosmetology license extension',
          false,
          reason: 'Unsupported file extension',
        );
        throw Exception('Please select a valid license file.');
      }

      _validationLog('Cosmetology license extension', true);

      final contentType = extension == 'pdf'
          ? 'application/pdf'
          : extension == 'png'
          ? 'image/png'
          : 'image/jpeg';

      final uniqueFileName =
          'license_${DateTime.now().millisecondsSinceEpoch}.$extension';

      final storagePath =
          'pro-stylist-applications/${user.uid}/license/$uniqueFileName';

      _log('Step 4: Uploading license to Firebase Storage.');

      final storageRef = FirebaseStorage.instance.ref().child(storagePath);

      final uploadTask = storageRef.putFile(
        File(selectedFile.path!),
        SettableMetadata(contentType: contentType),
      );

      uploadTask.snapshotEvents.listen((snapshot) {
        final totalBytes = snapshot.totalBytes;
        final transferredBytes = snapshot.bytesTransferred;

        if (totalBytes > 0) {
          final progress = (transferredBytes / totalBytes * 100)
              .toStringAsFixed(0);
          _log('License upload progress: $progress%.');
        }
      });

      await uploadTask;

      _log('License uploaded successfully to Firebase Storage.');

      _log('Step 5: Calling submitProStylistApplication.');

      final callable = FirebaseFunctions.instanceFor(
        region: 'us-central1',
      ).httpsCallable('submitProStylistApplication');

      final response = await callable.call({
        'email': email,
        'firstName': firstnamecontroller.text.trim(),
        'lastName': lastnamecontroller.text.trim(),
        'phone': phonecontroller.text.trim(),
        'address': addresscontroller.text.trim(),
        'city': citycontroller.text.trim(),
        'state': statecontroller.text.trim(),
        'zipcode': zipcodecontroller.text.trim(),
        'country': countrycontroller.text.trim(),
        'cosmetologyLicenseNumber': cosmetologylicensenumbercontroller.text
            .trim(),
        'licenseStoragePath': storagePath,
      });

      _log('Cloud Function response received.');

      final data = Map<String, dynamic>.from(response.data);
      final success = data['success'];
      final status = data['status'];

      _log('Cloud Function success: $success.');
      _log('Application status returned: $status.');

      if (success != true || status != 'pending') {
        _log('Submission failed: unexpected Cloud Function response.');

        throw Exception(
          data['message'] ?? 'Unable to submit your application.',
        );
      }

      cosmetologyLicenseError.value = '';

      _log('APPLICATION SUBMITTED SUCCESSFULLY.');
      _log('Final application status: pending.');
      _log('========== APPLICATION SUBMISSION COMPLETED ==========');

      return storagePath;
    } on FirebaseAuthException catch (e, stackTrace) {
      _logError(
        'Firebase Authentication exception. Code: ${e.code}',
        e,
        stackTrace,
      );

      if (e.code == 'email-already-in-use') {
        cosmetologyLicenseError.value =
            'An account already exists with this email. Please sign in first.';
      } else if (e.code == 'weak-password') {
        cosmetologyLicenseError.value = 'Please choose a stronger password.';
      } else if (e.code == 'invalid-email') {
        cosmetologyLicenseError.value = 'Please enter a valid email address.';
      } else {
        cosmetologyLicenseError.value =
            e.message ?? 'Account registration failed.';
      }

      return null;
    } on FirebaseFunctionsException catch (e, stackTrace) {
      _logError(
        'Cloud Function exception. Code: ${e.code}, '
        'Message: ${e.message}',
        e,
        stackTrace,
      );

      cosmetologyLicenseError.value =
          e.message ?? 'Unable to submit your application.';

      return null;
    } on FirebaseException catch (e, stackTrace) {
      _logError(
        'Firebase service exception. Plugin: ${e.plugin}, '
        'Code: ${e.code}',
        e,
        stackTrace,
      );

      cosmetologyLicenseError.value = e.message ?? 'A Firebase error occurred.';

      return null;
    } catch (e, stackTrace) {
      _logError('Unexpected application submission failure.', e, stackTrace);

      cosmetologyLicenseError.value = e.toString().replaceFirst(
        'Exception: ',
        '',
      );

      return null;
    } finally {
      isSubmitting.value = false;
      _log('Submission loading state reset.');
    }
  }

  // ---------------------------------------------------------------------------
  // Address search and selection
  // ---------------------------------------------------------------------------

  void onAddressChanged(String value) {
    final query = value.trim();

    _addressSearchDebounce?.cancel();
    _addressSearchRequestId++;

    isAddressSelected.value = false;
    isaddressvalid.value = false;

    if (query.isEmpty) {
      addressSuggestions.clear();
      addresserror.value = '';
      isAddressSearching.value = false;
      return;
    }

    if (query.length < 3) {
      addressSuggestions.clear();
      isAddressSearching.value = false;
      addresserror.value = '';
      return;
    }

    addresserror.value = '';

    final requestId = _addressSearchRequestId;

    _addressSearchDebounce = Timer(const Duration(milliseconds: 400), () {
      _searchGoogleAddresses(query, requestId);
    });
  }

  Future<void> _searchGoogleAddresses(String query, int requestId) async {
    if (!_isPlacesConfigured) {
      _log('Autocomplete skipped: Google Places key missing.');
      return;
    }

    try {
      isAddressSearching.value = true;
      final response = await _places.findAutocompletePredictions(query);
      if (requestId != _addressSearchRequestId) return;
      addressSuggestions.value = response.predictions
          .take(5)
          .map(
            (prediction) => AddressSuggestion(
              address: prediction.primaryText,
              city: prediction.secondaryText,
              state: '',
              stateCode: '',
              zipCode: '',
              country: '',
              placeId: prediction.placeId,
              secondaryText: prediction.secondaryText,
            ),
          )
          .toList();

      _log(
        'Google Places suggestions received: '
        '${addressSuggestions.length}.',
      );
    } catch (e, stackTrace) {
      _logError('Google Places autocomplete failed.', e, stackTrace);

      if (requestId == _addressSearchRequestId) {
        addressSuggestions.clear();
      }
    } finally {
      if (requestId == _addressSearchRequestId) {
        isAddressSearching.value = false;
      }
    }
  }

  Future<AddressSuggestion?> _getGooglePlaceDetails(
    AddressSuggestion suggestion,
  ) async {
    final placeId = suggestion.placeId;

    if (placeId == null || placeId.isEmpty) {
      return null;
    }

    final response = await _places.fetchPlace(
      placeId,
      fields: const [PlaceField.Address, PlaceField.AddressComponents],
    );
    final place = response.place;
    if (place == null) return null;
    for (final item in place.addressComponents ?? []) {
      _log(
        'ADDRESS COMPONENT: '
        'name=${item.name}, '
        'shortName=${item.shortName}, '
        'types=${item.types}',
      );
    }
    String componentValue(String type, {bool shortName = false}) {
      final component = place.addressComponents?.firstWhereOrNull(
        (item) => item.types.contains(type),
      );

      if (component == null) return '';

      return shortName ? component.shortName : component.name;
    }

    final streetNumber = componentValue('street_number');
    final route = componentValue('route');

    final street = [
      streetNumber,
      route,
    ].where((part) => part.isNotEmpty).join(' ');

    final city = [
      componentValue('locality'),
      componentValue('postal_town'),
      componentValue('sublocality_level_1'),
    ].firstWhere((value) => value.isNotEmpty, orElse: () => '');

    final state = componentValue('administrative_area_level_1');

    final stateCode = componentValue(
      'administrative_area_level_1',
      shortName: true,
    );

    final postalCode = componentValue('postal_code');
    final postalCodeSuffix = componentValue('postal_code_suffix');

    final zipCode = postalCode.isEmpty
        ? ''
        : postalCodeSuffix.isNotEmpty
        ? '$postalCode-$postalCodeSuffix'
        : postalCode;

    final country = componentValue('country');

    return AddressSuggestion(
      address: street.isNotEmpty ? street : suggestion.address,
      city: city,
      state: state,
      stateCode: stateCode,
      zipCode: zipCode,
      country: country,
      placeId: placeId,
      secondaryText: suggestion.secondaryText,
    );
  }

  Future<void> selectAddress(AddressSuggestion suggestion) async {
    if (isAddressLoading.value) return;

    try {
      isAddressLoading.value = true;

      _log('Fetching selected Google Place details.');

      final details = await _getGooglePlaceDetails(suggestion);

      if (details == null) {
        throw Exception('Unable to retrieve address details.');
      }

      addresscontroller.text = details.address;
      citycontroller.text = details.city;
      validateCityLive(details.city);
      zipcodecontroller.text = details.zipCode;

      countrycontroller.text = details.country;
      selectedCountry.value = details.country;

      selectedState.value = details.state;
      statecontroller.text = details.state;

      // Restore the state returned by Google.
      selectedState.value = details.state;
      statecontroller.text = details.state;

      isAddressSelected.value = true;
      isaddressvalid.value = true;

      addresserror.value = '';
      addressSuggestions.clear();

      addresscontroller.selection = TextSelection.collapsed(
        offset: addresscontroller.text.length,
      );

      _log('Google Place details populated successfully.');
    } catch (e, stackTrace) {
      _logError('Google Place selection failed.', e, stackTrace);

      isAddressSelected.value = false;
      isaddressvalid.value = false;

      addresserror.value = 'Unable to verify this address. Please try again.';
    } finally {
      isAddressLoading.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    _log('Prostyleregcontroller initialized.');
    if (!_isPlacesConfigured) {
      _log('Google Places API key is missing.');
    } else {
      _places = FlutterGooglePlacesSdk(_placesApiKey);
      _log('Google Places client initialized.');
    }
  }

  @override
  void onClose() {
    _log('Prostyleregcontroller disposing controllers.');
    _addressSearchDebounce?.cancel();
    _addressSearchRequestId++;

    firstnamecontroller.dispose();
    lastnamecontroller.dispose();
    emailcontroller.dispose();
    phonecontroller.dispose();
    addresscontroller.dispose();
    citycontroller.dispose();
    statecontroller.dispose();
    zipcodecontroller.dispose();
    countrycontroller.dispose();
    cosmetologylicensenumbercontroller.dispose();
    _log('Prostyleregcontroller disposed.');
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // First name validation
  // ---------------------------------------------------------------------------

  void validateFirstnameLive(String value) {
    if (value.isEmpty) {
      firstnameerror.value = "";
      isFirstnamevalid.value = false;
      _validationLog('First name live', false, reason: 'Empty value');
      return;
    }

    if (!GetUtils.isUsername(value.trim())) {
      firstnameerror.value = "Enter a valid name";
      isFirstnamevalid.value = false;
      _validationLog('First name live', false, reason: 'Invalid name format');
      return;
    }

    firstnameerror.value = "";
    isFirstnamevalid.value = true;
    _validationLog('First name live', true);
  }

  String? validateFirstnameField(String? value) {
    if (value == null || value.trim().isEmpty) {
      _validationLog('First name field', false, reason: 'Required');
      return "First Name is required";
    }

    _validationLog('First name field', true);
    return null;
  }

  // ---------------------------------------------------------------------------
  // Last name validation
  // ---------------------------------------------------------------------------

  void validatelastnameLive(String value) {
    if (value.isEmpty) {
      lastnameerror.value = "";
      isLastnamevalid.value = false;
      _validationLog('Last name live', false, reason: 'Empty value');
      return;
    }

    if (!GetUtils.isUsername(value.trim())) {
      lastnameerror.value = "Enter a valid name";
      isLastnamevalid.value = false;
      _validationLog('Last name live', false, reason: 'Invalid name format');
      return;
    }

    lastnameerror.value = "";
    isLastnamevalid.value = true;
    _validationLog('Last name live', true);
  }

  String? validateLastnameField(String? value) {
    if (value == null || value.trim().isEmpty) {
      _validationLog('Last name field', false, reason: 'Required');
      return "Last Name is required";
    }

    _validationLog('Last name field', true);
    return null;
  }

  // ---------------------------------------------------------------------------
  // Email validation
  // ---------------------------------------------------------------------------

  void validateemailLive(String value) {
    if (value.isEmpty) {
      emailerror.value = "";
      isemailvalid.value = false;
      _validationLog('Email live', false, reason: 'Empty value');
      return;
    }

    if (!GetUtils.isEmail(value.trim())) {
      emailerror.value = "Enter a valid email";
      isemailvalid.value = false;
      _validationLog('Email live', false, reason: 'Invalid email format');
      return;
    }

    emailerror.value = "";
    isemailvalid.value = true;
    _validationLog('Email live', true);
  }

  String? validateemailField(String? value) {
    if (value == null || value.trim().isEmpty) {
      _validationLog('Email field', false, reason: 'Required');
      return "Email is required";
    }

    if (!GetUtils.isEmail(value.trim())) {
      _validationLog('Email field', false, reason: 'Invalid email format');
      return "Enter a valid email";
    }

    _validationLog('Email field', true);
    return null;
  }

  // ---------------------------------------------------------------------------
  // Phone validation
  // ---------------------------------------------------------------------------

  void validatephoneLive(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      phoneerror.value = "";
      isphonevalid.value = false;
      _validationLog('Phone live', false, reason: 'Empty value');
      return;
    }

    if (digits.length != 10) {
      phoneerror.value = "Enter a valid phone number";
      isphonevalid.value = false;
      _validationLog(
        'Phone live',
        false,
        reason: 'Expected 10 digits; received ${digits.length}',
      );
      return;
    }

    phoneerror.value = "";
    isphonevalid.value = true;
    _validationLog('Phone live', true);
  }

  String? validatephoneField(String? value) {
    if (value == null || value.trim().isEmpty) {
      _validationLog('Phone field', false, reason: 'Required');
      return "Phone number is required";
    }

    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length != 10) {
      _validationLog(
        'Phone field',
        false,
        reason: 'Expected 10 digits; received ${digits.length}',
      );
      return "Enter a valid phone number";
    }

    _validationLog('Phone field', true);
    return null;
  }

  // ---------------------------------------------------------------------------
  // Address validation
  // ---------------------------------------------------------------------------

  void validateaddressLive(String value) {
    if (value.trim().isEmpty) {
      addresserror.value = "";
      isaddressvalid.value = false;
      _validationLog('Address live', false, reason: 'Empty value');
      return;
    }

    if (value.trim().length < 5) {
      addresserror.value = "Enter a valid address";
      isaddressvalid.value = false;
      _validationLog(
        'Address live',
        false,
        reason: 'Address must contain at least 5 characters',
      );
      return;
    }

    addresserror.value = "";
    isaddressvalid.value = true;
    _validationLog('Address live', true);
  }

  String? validateaddressField(String? value) {
    if (value == null || value.trim().isEmpty) {
      _validationLog('Address field', false, reason: 'Required');
      return "Address is required";
    }

    if (value.trim().length < 5) {
      _validationLog(
        'Address field',
        false,
        reason: 'Address must contain at least 5 characters',
      );
      return "Enter a valid address";
    }

    _validationLog('Address field', true);
    return null;
  }

  // ---------------------------------------------------------------------------
  // ZIP code validation
  // ---------------------------------------------------------------------------

  void validateZipcodeLive(String value) {
    final zip = value.trim();

    if (zip.isEmpty) {
      zipcodeerror.value = "";
      iszipcodevalid.value = false;
      _validationLog('ZIP code live', false, reason: 'Empty value');
      return;
    }

    if (!RegExp(r'^\d{5}(-\d{4})?$').hasMatch(zip)) {
      zipcodeerror.value = "Enter a valid ZIP code";
      iszipcodevalid.value = false;
      _validationLog(
        'ZIP code live',
        false,
        reason: 'Expected exactly 5 digits',
      );
      return;
    }

    zipcodeerror.value = "";
    iszipcodevalid.value = true;
    _validationLog('ZIP code live', true);
  }

  String? validateZipcodeField(String? value) {
    final zip = value?.trim() ?? '';

    if (zip.isEmpty) {
      debugPrint('[ProStylist] VALIDATION FAILED: ZIP code field - Required');
      return 'Please enter your ZIP code.';
    }

    // Accept 5-digit ZIP or ZIP+4.
    final zipRegex = RegExp(r'^\d{5}(-\d{4})?$');

    if (!zipRegex.hasMatch(zip)) {
      debugPrint(
        '[ProStylist] VALIDATION FAILED: ZIP code field - Invalid format',
      );
      return 'Please enter a valid ZIP code.';
    }

    debugPrint('[ProStylist] VALIDATION PASSED: ZIP code field');
    return null;
  }

  // ---------------------------------------------------------------------------
  // Cosmetology license number validation
  // ---------------------------------------------------------------------------

  void validatecosmetologyLive(String value) {
    final licenseNumber = value.trim();

    if (licenseNumber.isEmpty) {
      cosmetologyerror.value = "";
      iscosmetologyvalid.value = false;
      _validationLog(
        'Cosmetology license number live',
        false,
        reason: 'Empty value',
      );
      return;
    }

    final normalizedLicense = licenseNumber.replaceAll(' ', '');
    final licenseRegex = RegExp(r'^[A-Za-z0-9/-]{4,20}$');

    if (!licenseRegex.hasMatch(normalizedLicense)) {
      cosmetologyerror.value = "Enter a valid cosmetology license number";
      iscosmetologyvalid.value = false;
      _validationLog(
        'Cosmetology license number live',
        false,
        reason: 'Expected 4 to 20 letters, numbers, / or -',
      );
      return;
    }

    cosmetologyerror.value = "";
    iscosmetologyvalid.value = true;
    _validationLog('Cosmetology license number live', true);
  }

  String? validateCosmetologyField(String? value) {
    final licenseNumber = value?.trim() ?? '';

    if (licenseNumber.isEmpty) {
      _validationLog(
        'Cosmetology license number field',
        false,
        reason: 'Required',
      );
      return "Cosmetology license number is required";
    }

    final normalizedLicense = licenseNumber.replaceAll(' ', '');
    final licenseRegex = RegExp(r'^[A-Za-z0-9/-]{4,20}$');

    if (!licenseRegex.hasMatch(normalizedLicense)) {
      _validationLog(
        'Cosmetology license number field',
        false,
        reason: 'Expected 4 to 20 letters, numbers, / or -',
      );
      return "Enter a valid cosmetology license number";
    }

    _validationLog('Cosmetology license number field', true);
    return null;
  }
}
