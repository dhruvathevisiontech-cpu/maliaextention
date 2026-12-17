  import 'package:flutter/material.dart';
  import 'package:flutter/services.dart';
  import 'package:get/get.dart';
  import 'package:cloud_functions/cloud_functions.dart';
  import 'package:firebase_auth/firebase_auth.dart';
  import 'package:maliaextention/apps/module/Authentication/googleauthcontroller.dart';
  import 'package:maliaextention/typo/appsnackbar.dart';
  import 'package:maliaextention/apps/routes/app_pages.dart';
  import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';
  import 'package:phone_numbers_parser/phone_numbers_parser.dart';
  class Createaccountcontroller extends GetxController {
    final formKey = GlobalKey<FormState>();
    final firstNameController = TextEditingController();
    final lastNameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    String countryCode = '+1';
    String countryIsoCode = 'US';
    final RxBool isAccepted = false.obs;
    final RxBool isAccepted1 = false.obs;
    final firstNameError = ''.obs;
    final lastNameError = ''.obs;
    final emailError = ''.obs;
    final phoneError = ''.obs;
    final isFirstNameValid = false.obs;
    final isLastNameValid = false.obs;
    final isEmailValid = false.obs;
    final isPhoneValid = false.obs;
    final isLoading = false.obs;
    final RxBool showConsentErrors = false.obs;
    void validateFirstNameLive(String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        firstNameError.value = '';
        isFirstNameValid.value = false;
      } else if (trimmed.length < 2) {
        firstNameError.value = 'Minimum 2 characters required';
        isFirstNameValid.value = false;
      } else if (!RegExp(r'^[a-zA-Z]+( [a-zA-Z]+)*$').hasMatch(trimmed)) {
        firstNameError.value = 'Enter a valid name';
        isFirstNameValid.value = false;
      } else {
        firstNameError.value = '';
        isFirstNameValid.value = true;
      }
    }
    String? validateFirstName(String? value) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isEmpty) return 'First name is required';
      if (trimmed.length < 2) {
        return 'Minimum 2 characters required';
      }
      if (!RegExp(r'^[a-zA-Z]+( [a-zA-Z]+)*$').hasMatch(trimmed)) {
        return 'Enter a valid name';
      }
      return null;
    }
    void validateLastNameLive(String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        lastNameError.value = '';
        isLastNameValid.value = false;
      } else if (trimmed.length < 2) {
        lastNameError.value = 'Minimum 2 characters required';
        isLastNameValid.value = false;
      } else if (!RegExp(r'^[a-zA-Z]+( [a-zA-Z]+)*$').hasMatch(trimmed)) {
        lastNameError.value = 'Enter a valid name';
        isLastNameValid.value = false;
      } else {
        lastNameError.value = '';
        isLastNameValid.value = true;
      }
    }
    String? validateLastName(String? value) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isEmpty) return 'Last name is required';
      if (trimmed.length < 2) {
        return 'Minimum 2 characters required';
      }
      if (!RegExp(r'^[a-zA-Z]+( [a-zA-Z]+)*$').hasMatch(trimmed)) {
        return 'Enter a valid name';
      }
      return null;
    }
    void validateEmailLive(String value) {
      final email = value.trim();
      if (email.isEmpty) {
        emailError.value = '';
        isEmailValid.value = false;
      } else if (!GetUtils.isEmail(email)) {
        emailError.value = 'Enter a valid email';
        isEmailValid.value = false;
      } else {
        emailError.value = '';
        isEmailValid.value = true;
      }
    }
    String? validateEmail(String? value) {
      final email = value?.trim() ?? '';
      if (email.isEmpty) return 'Email is required';
      if (!GetUtils.isEmail(email)) {
        return 'Enter a valid email';
      }
      return null;
    }
    void updateCountry({required String dialCode, required String isoCode}) {
      countryCode = dialCode;
      countryIsoCode = isoCode;
      validatePhoneLive(phoneController.text);
    }
    bool isValidUSPhone(String digits) {
      return RegExp(r'^[2-9][0-9]{2}[2-9][0-9]{6}$').hasMatch(digits);
    }
    void validatePhoneLive(String value) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      if (digits.isEmpty) {
        phoneError.value = '';
        isPhoneValid.value = false;
        return;
      }
      if (countryIsoCode == 'US') {
        final valid = digits.length == 10 && RegExp(r'^[2-9][0-9]{2}[2-9][0-9]{6}$').hasMatch(digits);
        isPhoneValid.value = valid;
        phoneError.value = valid ? '' : 'Enter a valid phone number';
        return;
      }
      try {
        final parsedPhone = PhoneNumber.parse(
          digits,
          destinationCountry: IsoCode.fromJson(countryIsoCode),
        );
        isPhoneValid.value = parsedPhone.isValid();
        phoneError.value = isPhoneValid.value ? '' : 'Enter a valid phone number';
      } catch (_) {
        isPhoneValid.value = false;
        phoneError.value = 'Enter a valid phone number';
      }
    }
    String? validatePhoneField(String? value) {
      final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
      if (digits.isEmpty) {
        return 'Phone number is required';
      }
      if (countryIsoCode == 'US') {
        return isValidUSPhone(digits) ? null : 'Enter a valid phone number';
      }
      try {
        final parsedPhone = PhoneNumber.parse(
          digits,
          destinationCountry: IsoCode.fromJson(countryIsoCode),
        );
        return parsedPhone.isValid() ? null : 'Enter a valid phone number';
      } catch (_) {
        return 'Enter a valid phone number';
      }
    }
    void validatephoneLive(String value) {
      validatePhoneLive(value);
    }
    String? validatephoneField(String? value) {
      return validatePhoneField(value);
    }
    String getFullPhoneNumber() {
      final digits = phoneController.text.replaceAll(RegExp(r'\D'), '');
      final parsedPhone = PhoneNumber.parse(
        digits,
        destinationCountry: IsoCode.fromJson(countryIsoCode),
      );
      final internationalDigits = parsedPhone.international.replaceAll(
        RegExp(r'\D'),
        '',
      );
      return '+$internationalDigits';
    }


    bool validateForm() {
      final firstNameMessage =
      validateFirstName(firstNameController.text);
      final lastNameMessage =
      validateLastName(lastNameController.text);
      final emailMessage =
      validateEmail(emailController.text);
      final phoneMessage =
      validatePhoneField(phoneController.text);

      firstNameError.value = firstNameMessage ?? '';
      lastNameError.value = lastNameMessage ?? '';
      emailError.value = emailMessage ?? '';
      phoneError.value = phoneMessage ?? '';

      isFirstNameValid.value = firstNameMessage == null;
      isLastNameValid.value = lastNameMessage == null;
      isEmailValid.value = emailMessage == null;
      isPhoneValid.value = phoneMessage == null;

      // Track whether either consent checkbox is unchecked.
      showConsentErrors.value =
          !isAccepted.value || !isAccepted1.value;

      final isValid =
          firstNameMessage == null &&
              lastNameMessage == null &&
              emailMessage == null &&
              phoneMessage == null &&
              isAccepted.value &&
              isAccepted1.value;

      debugPrint('[VALIDATION] First name: $firstNameMessage');
      debugPrint('[VALIDATION] Last name: $lastNameMessage');
      debugPrint('[VALIDATION] Email: $emailMessage');
      debugPrint('[VALIDATION] Phone: $phoneMessage');
      debugPrint('[VALIDATION] SMS consent: ${isAccepted.value}');
      debugPrint('[VALIDATION] Email consent: ${isAccepted1.value}');
      debugPrint('[VALIDATION] Overall: $isValid');

      return isValid;
    }

    Future<void> createAccount() async {
      debugPrint('[CREATE ACCOUNT] Method entered');

      if (isLoading.value) {
        debugPrint('[CREATE ACCOUNT] Already loading');
        return;
      }

      debugPrint('[CREATE ACCOUNT] Before validateForm');

      final isValid = validateForm();

      debugPrint('[CREATE ACCOUNT] Validation result: $isValid');
      debugPrint('[CREATE ACCOUNT] First name error: ${firstNameError.value}');
      debugPrint('[CREATE ACCOUNT] Last name error: ${lastNameError.value}');
      debugPrint('[CREATE ACCOUNT] Email error: ${emailError.value}');
      debugPrint('[CREATE ACCOUNT] Phone error: ${phoneError.value}');

      if (!isValid) {
        debugPrint('[CREATE ACCOUNT] Validation failed');
        return;
      }
      debugPrint('[CREATE ACCOUNT] Validation passed');

      // Stop here temporarily. Do not create a Shopify customer.
    }

    GoogleAuthController get _googleAuthController => Get.find<GoogleAuthController>();
    bool validateSocialSignupForm() {
      validateFirstNameLive(firstNameController.text);
      validateLastNameLive(lastNameController.text);
      validatephoneLive(phoneController.text);
      final firstNameError = validateFirstName(firstNameController.text);
      final lastNameError = validateLastName(lastNameController.text);
      final phoneError = validatephoneField(phoneController.text);
      if (firstNameError != null || lastNameError != null || phoneError != null) {
        AppSnackbar.error('Please check your name and phone number.');
        return false;
      }
      return true;
    }
    Future<void> signUpWithGoogle() async {
      debugPrint('[CREATE ACCOUNT] Google button handler called');

      if (isLoading.value ||
          _googleAuthController.isLoading.value ||
          _googleAuthController.isAppleLoading.value) {
        debugPrint('[CREATE ACCOUNT] Social signup already in progress');
        return;
      }

      debugPrint('[CREATE ACCOUNT] Calling GoogleAuthController.signUpWithGoogle');

      await _googleAuthController.signUpWithGoogle(
        smsMarketingConsent: isAccepted.value,
        emailMarketingConsent: isAccepted1.value,
      );
    }

    Future<void> signUpWithApple() async {
      debugPrint('[CREATE ACCOUNT] Apple button handler called');

      if (isLoading.value ||
          _googleAuthController.isLoading.value ||
          _googleAuthController.isAppleLoading.value) {
        debugPrint('[CREATE ACCOUNT] Social signup already in progress');
        return;
      }
      await _googleAuthController.signUpWithApple(
        smsMarketingConsent: isAccepted.value,
        emailMarketingConsent: isAccepted1.value,
      );
    }
    // Google and Apple loading states from GoogleAuthController
    RxBool get googleLoading => _googleAuthController.isLoading;

    RxBool get appleLoading => _googleAuthController.isAppleLoading;

    bool get isSocialSignupLoading =>
        googleLoading.value || appleLoading.value;
    @override
    void onClose() {
      firstNameController.dispose();
      lastNameController.dispose();
      emailController.dispose();
      phoneController.dispose();
      super.onClose();
    }
  }
  class UsPhoneNumberFormatter extends TextInputFormatter {
    @override
    TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
    ) {
      final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
      final limitedDigits = digits.length > 10 ? digits.substring(0, 10) : digits;
      final buffer = StringBuffer();
      for (int i = 0; i < limitedDigits.length; i++) {
        if (i == 0) buffer.write('(');
        if (i == 3) buffer.write(') ');
        if (i == 6) buffer.write('-');
        buffer.write(limitedDigits[i]);
      }
      final formatted = buffer.toString();
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }