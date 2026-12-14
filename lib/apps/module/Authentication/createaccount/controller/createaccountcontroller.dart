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

// Add your existing ShopifyCollectionService import here.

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

  // ---------------- FIRST NAME ----------------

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

  // ---------------- LAST NAME ----------------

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

  // ---------------- EMAIL ----------------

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

  // ---------------- PHONE ----------------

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
      final valid =
          digits.length == 10 &&
          RegExp(r'^[2-9][0-9]{2}[2-9][0-9]{6}$').hasMatch(digits);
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

  // Keep these names because your existing UI may call them.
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

  // ---------------- FORM VALIDATION ----------------

  bool validateForm() {
    validateFirstNameLive(firstNameController.text);
    validateLastNameLive(lastNameController.text);
    validateEmailLive(emailController.text);
    validatePhoneLive(phoneController.text);

    final formValid = formKey.currentState?.validate() ?? false;

    return formValid &&
        isFirstNameValid.value &&
        isLastNameValid.value &&
        isEmailValid.value &&
        isPhoneValid.value;
  }

  // ---------------- CREATE ACCOUNT ----------------

  Future<void> createAccount() async {
    if (isLoading.value) return;

    if (!validateForm()) {
      AppSnackbar.error('Please check all required fields.');
      return;
    }

    isLoading.value = true;

    try {
      final email = emailController.text.trim().toLowerCase();
      final firstName = firstNameController.text.trim();
      final lastName = lastNameController.text.trim();
      final phone = getFullPhoneNumber();

      // Create Shopify customer through Firebase Cloud Function.
      final callable = FirebaseFunctions.instanceFor(
        region: 'us-central1',
      ).httpsCallable('createShopifyCustomer');

      final result = await callable.call({
        'email': email,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'smsMarketingConsent': isAccepted.value,
        'emailMarketingConsent': isAccepted1.value,
      });

      final response = Map<String, dynamic>.from(result.data as Map);

      if (response['success'] != true) {
        throw Exception('Unable to create your account.');
      }

      final customToken = response['customToken']?.toString() ?? '';

      if (customToken.isEmpty) {
        throw Exception('Firebase authentication token was not returned.');
      }

      final customer = Map<String, dynamic>.from(response['customer'] as Map);

      final customerId = customer['id']?.toString() ?? '';

      if (customerId.isEmpty) {
        throw Exception('Shopify customer ID was not returned.');
      }

      // Sign in to Firebase using the custom token.
      final credential = await FirebaseAuth.instance.signInWithCustomToken(
        customToken,
      );

      final firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Firebase sign-in failed.');
      }

      final firebaseIdToken = await firebaseUser.getIdToken();

      if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
        throw Exception('Unable to retrieve Firebase session.');
      }

      // Save the Firebase session.
      await AuthSessionHelper.saveFirebaseSession(
        email: email,
        firebaseUid: firebaseUser.uid,
        firebaseIdToken: firebaseIdToken,
        customerId: customerId.split('/').last,
        loginType: 'email',
        phone: phone,
      );

      AppSnackbar.success('Account created successfully!');

      await Future.delayed(const Duration(milliseconds: 500));

      Get.offAllNamed(Routes.BOTTOMNAV);
    } on FirebaseFunctionsException catch (e, stackTrace) {
      debugPrint('Signup Firebase error: ${e.code} - ${e.message}');
      debugPrintStack(stackTrace: stackTrace);

      AppSnackbar.error(
        e.message ?? 'Unable to create your account. Please try again.',
      );
    } catch (e, stackTrace) {
      debugPrint('Signup error: $e');
      debugPrintStack(stackTrace: stackTrace);

      AppSnackbar.error('Unable to create your account. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  // --------------------------------------------------
  // GOOGLE AND APPLE SOCIAL SIGNUP
  // --------------------------------------------------
  GoogleAuthController get _googleAuthController =>
      Get.find<GoogleAuthController>();

  /// Validates the fields required for social signup.
  /// Email is supplied by Google or Apple, not the email form field.
  bool validateSocialSignupForm() {
    validateFirstNameLive(firstNameController.text);
    validateLastNameLive(lastNameController.text);
    validatephoneLive(phoneController.text);

    final firstNameError = validateFirstName(firstNameController.text);

    final lastNameError = validateLastName(lastNameController.text);

    final phoneError = validatephoneField(phoneController.text);

    debugPrint('--- SOCIAL SIGNUP VALIDATION ---');
    debugPrint('First name valid: ${firstNameError == null}');
    debugPrint('Last name valid: ${lastNameError == null}');
    debugPrint('Phone valid: ${phoneError == null}');
    debugPrint('Phone error: $phoneError');

    if (firstNameError != null || lastNameError != null || phoneError != null) {
      AppSnackbar.error('Please check your name and phone number.');
      return false;
    }

    return true;
  }

  Future<void> signUpWithGoogle() async {
    if (isLoading.value || _googleAuthController.isLoading.value) {
      return;
    }

    await _googleAuthController.signUpWithGoogle(
      smsMarketingConsent: isAccepted.value,
      emailMarketingConsent: isAccepted1.value,
    );
  }

  Future<void> signUpWithApple() async {
    if (isLoading.value || _googleAuthController.isLoading.value) {
      return;
    }

    await _googleAuthController.signUpWithApple(
      smsMarketingConsent: isAccepted.value,
      emailMarketingConsent: isAccepted1.value,
    );
  }

  /// Combined loading state for the Create Account screen.
  bool get isSocialSignupLoading => _googleAuthController.isLoading.value;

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
