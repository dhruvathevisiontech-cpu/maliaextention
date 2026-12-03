import 'dart:async';
import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:maliaextention/apps/module/HomemainScreen/viewcart/controller/viewcartcontroller.dart';
import 'package:maliaextention/apps/module/WishlistScreen/wishlist/controller/wishlistcontroller.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';

class Logincontroller extends GetxController {
  final formKey = GlobalKey<FormState>();
  final emailError = ''.obs;
  final isEmailValid = false.obs;
  final RxBool isLoading = false.obs;
  final inputController = TextEditingController();
  final FlutterAppAuth _appAuth = FlutterAppAuth();
  static const String _clientId = '6ddc14ee-d8e6-403b-b938-7cbf9b6d9423';
  static const String _redirectUrl = 'shop.59194507347.app://callback';
  static const String _discoveryUrl = 'https://maliaextensions.com/.well-known/openid-configuration';
  static const AuthorizationServiceConfiguration _serviceConfiguration =
  AuthorizationServiceConfiguration(
    authorizationEndpoint: 'https://shopify.com/authentication/59194507347/oauth/authorize',
    tokenEndpoint: 'https://shopify.com/authentication/59194507347/oauth/token',
    endSessionEndpoint: 'https://shopify.com/authentication/59194507347/logout',
  );
  static const String _customerApiUrl = 'https://shopify.com/59194507347/account/customer/api/2026-10/graphql';
  static const List<String> _scopes = ['openid', 'email', 'customer-account-api:full',];
  Timer? _debounce;

  Future<void> login() async {
    if (isLoading.value) return;

    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }

    final email = inputController.text.trim().toLowerCase();

    isLoading.value = true;

    try {
      debugPrint("LOGIN: Checking Malia Extensions account: $email");

      final authApp = FirebaseAuth.instance.app;

      final functions = FirebaseFunctions.instanceFor(
        app: authApp,
        region: "us-central1",
      );

      final callable = functions.httpsCallable("sendOtpEmail");

      final result = await callable.call({
        "email": email,
      });

      final response = Map<String, dynamic>.from(result.data as Map);

      debugPrint("SEND OTP RESPONSE: $response");

      if (response["success"] != true) {
        throw Exception("OTP could not be sent.");
      }

      final customer = Map<String, dynamic>.from(
        response["customer"] as Map,
      );

      final customerId = customer["id"]?.toString() ?? "";

      if (customerId.isEmpty) {
        throw Exception("Shopify customer ID was not returned.");
      }

      AppSnackbar.success(
        "Verification code sent to your email.",
      );

      Get.toNamed(
        Routes.LOGINOTP,
        arguments: {
          "email": email,
          "customerId": customerId,
          "customer": customer,
        },
      );
    } on FirebaseFunctionsException catch (e) {
      debugPrint("LOGIN FIREBASE ERROR: ${e.code}");
      debugPrint("LOGIN FIREBASE MESSAGE: ${e.message}");
      debugPrint("LOGIN FIREBASE DETAILS: ${e.details}");

      if (e.code == "not-found") {
        AppSnackbar.error(
          "No Malia Extensions customer account was found with this email address.",
        );
      } else if (e.code == "unavailable") {
        AppSnackbar.error(
          e.message ??
              "Unable to verify your account. Please try again.",
        );
      } else {
        AppSnackbar.error(
          e.message ?? "Unable to send verification code.",
        );
      }
    } catch (e, stackTrace) {
      debugPrint("LOGIN ERROR: $e");
      debugPrint("$stackTrace");

      AppSnackbar.error(
        "Unable to continue. Please try again.",
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> completeLoginSession({
    required String email,
    required String customerId,
    required String loginType,
  }) async {
    final normalizedCustomerId = customerId.split("/").last;
    final storage = GetStorage();
    await AuthSessionHelper.saveSession(
      email: email,
      token: FirebaseAuth.instance.currentUser?.uid ?? "",
      customerId: normalizedCustomerId,
      loginType: loginType,
    );
    await storage.write(
      "customerId",
      normalizedCustomerId,
    );

  }
  Future<Map<String, dynamic>?> getShopifyCustomerByEmail(
      String email,
      ) async {
    try {
      final result = await FirebaseFunctions.instanceFor(
        region: "us-central1",
      ).httpsCallable(
        "checkShopifyCustomerByEmail",
      ).call({
        "email": email.trim().toLowerCase(),
      });

      final response = Map<String, dynamic>.from(
        result.data as Map,
      );

      if (response["exists"] != true) {
        return null;
      }

      final customer = response["customer"];

      if (customer is! Map) {
        throw Exception("Invalid Shopify customer response.");
      }

      return Map<String, dynamic>.from(customer);
    } on FirebaseFunctionsException catch (e) {
      debugPrint("SHOPIFY CUSTOMER CHECK ERROR: ${e.code}");
      debugPrint("SHOPIFY CUSTOMER CHECK MESSAGE: ${e.message}");

      // Do not treat a server/API error as a non-existing customer.
      rethrow;
    }
  }
  Future<Map<String, dynamic>> getAuthenticatedCustomer(String accessToken) async {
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
      body: jsonEncode({
        'query': query,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Customer API failed: ${response.statusCode} ${response.body}',
      );
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (decoded['errors'] != null) {
      throw Exception(
        'Shopify GraphQL error: ${decoded['errors']}',
      );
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
    _debounce = Timer(const Duration(milliseconds: 300), () => validateEmailLive(value));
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