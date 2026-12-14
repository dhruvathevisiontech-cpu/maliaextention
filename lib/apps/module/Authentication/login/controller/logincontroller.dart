import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';

class Logincontroller extends GetxController {
  final formKey = GlobalKey<FormState>();
  final emailError = ''.obs;
  final isEmailValid = false.obs;
  final RxBool isLoading = false.obs;
  final inputController = TextEditingController();
  static const String _customerApiUrl =
      'https://shopify.com/59194507347/account/customer/api/2026-10/graphql';
  Timer? _debounce;
  Future<void> login() async {
    if (isLoading.value) return;
    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }
    final email = inputController.text.trim().toLowerCase();
    isLoading.value = true;
    try {
      final authApp = FirebaseAuth.instance.app;
      final functions = FirebaseFunctions.instanceFor(
        app: authApp,
        region: 'us-central1',
      );
      final callable = functions.httpsCallable('sendOtpEmail');
      final result = await callable.call({'email': email});
      if (result.data is! Map) {
        throw Exception('Invalid OTP response.');
      }
      final response = Map<String, dynamic>.from(result.data as Map);
      if (response['success'] != true) {
        throw Exception('OTP could not be sent.');
      }
      Map<String, dynamic>? customer;
      final customerData = response['customer'];
      if (customerData is Map) {
        customer = Map<String, dynamic>.from(customerData);
      }
      final customerId = customer?['id']?.toString();
      if (customerId != null && customerId.trim().isEmpty) {
        throw Exception('Invalid Shopify customer ID.');
      }
      AppSnackbar.success('Verification code sent to your email.');
      Get.toNamed(
        Routes.LOGINOTP,
        arguments: {
          'email': email,
          'customerId': customerId,
          'customer': customer,
          'isProStylist': response['isProStylist'] == true,
        },
      );
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'not-found') {
        AppSnackbar.error(
          'No eligible Malia Extensions account was found with this email address.',
        );
      } else if (e.code == 'unavailable') {
        AppSnackbar.error(
          e.message ?? 'Unable to verify your account. Please try again.',
        );
      } else {
        AppSnackbar.error(e.message ?? 'Unable to send verification code.');
      }
    } catch (e, stackTrace) {
      AppSnackbar.error('Unable to continue. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> completeLoginSession({
    required String email,
    String? customerId,
    required String loginType,
    bool isProStylist = false,
    String proStylistStatus = 'unknown',
  }) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      throw Exception('Firebase user is not authenticated.');
    }
    final firebaseIdToken = await firebaseUser.getIdToken();
    if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
      throw Exception('Firebase ID token is missing.');
    }
    String? normalizedCustomerId;
    if (customerId != null && customerId.trim().isNotEmpty) {
      normalizedCustomerId = customerId.trim().split('/').last;
    }
    await AuthSessionHelper.saveFirebaseSession(
      email: email.trim().toLowerCase(),
      firebaseUid: firebaseUser.uid,
      firebaseIdToken: firebaseIdToken,
      customerId: normalizedCustomerId,
      loginType: loginType,
      phone: firebaseUser.phoneNumber,
      isProStylist: isProStylist,
      proStylistStatus: proStylistStatus,
    );
  }

  Future<Map<String, dynamic>?> getShopifyCustomerByEmail(String email) async {
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('checkShopifyCustomerByEmail')
          .call({'email': email.trim().toLowerCase()});
      final response = Map<String, dynamic>.from(result.data as Map);
      if (response['exists'] != true) {
        return null;
      }
      final customer = response['customer'];
      if (customer is! Map) {
        throw Exception('Invalid Shopify customer response.');
      }
      return Map<String, dynamic>.from(customer);
    } on FirebaseFunctionsException catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getAuthenticatedCustomer(
    String accessToken,
  ) async {
    const query = '''
      query {
        customer {
          id
          firstName
          lastName
          emailAddress {
            emailAddress
          }
        }
      }
    ''';
    final response = await http.post(
      Uri.parse(_customerApiUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': accessToken,
      },
      body: jsonEncode({'query': query}),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Customer API failed: ${response.statusCode} ${response.body}',
      );
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (decoded['errors'] != null) {
      throw Exception('Shopify GraphQL error: ${decoded['errors']}');
    }
    final data = decoded['data'] as Map<String, dynamic>?;
    final customer = data?['customer'];
    if (customer == null || customer is! Map) {
      throw Exception('Authenticated customer was not found.');
    }
    return Map<String, dynamic>.from(customer);
  }

  void onInputChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => validateEmailLive(value),
    );
  }

  void validateEmailLive(String value) {
    if (value.isEmpty) {
      emailError.value = '';
      isEmailValid.value = false;
      return;
    }
    if (!GetUtils.isEmail(value.trim())) {
      emailError.value = 'Enter a valid email';
      isEmailValid.value = false;
      return;
    }
    emailError.value = '';
    isEmailValid.value = true;
  }

  String? validateEmailField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!GetUtils.isEmail(value.trim())) {
      return 'Enter a valid email';
    }
    return null;
  }

  @override
  void onClose() {
    _debounce?.cancel();
    inputController.dispose();

    super.onClose();
  }
}
