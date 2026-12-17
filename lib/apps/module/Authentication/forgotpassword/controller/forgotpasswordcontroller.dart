import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';
import 'package:maliaextention/typo/appsnackbar.dart';

class Forgotpasswordcontroller extends GetxController {
  final formKey = GlobalKey<FormState>();
  var emailError = "".obs;
  var isEmailValid = false.obs;
  final inputController = TextEditingController();
  Timer? _debounce;
  RxBool isLoading = false.obs;
  @override
  void onClose() {
    _debounce?.cancel();
    inputController.dispose();
    super.onClose();
  }

  Future<void> sendResetLink() async {
    final email = inputController.text.trim();

    if (!GetUtils.isEmail(email)) {
      validateEmailLive(email);
      emailError.value = 'Enter a valid email';
      isEmailValid.value = false;
      return;
    }

    if (isLoading.value) return;

    isLoading.value = true;

    try {
      await ShopifyCollectionService.sendPasswordResetEmail(email);

      AppSnackbar.error(
        'Check your email',
      );
    } catch (e) {
      log('[FORGOT PASSWORD] Error: $e');

      AppSnackbar.error(
        'Unable to send email',
      );
    } finally {
      isLoading.value = false;
    }
  }

  void onInputChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      validateEmailLive(value);
    });
  }

  //Validation
  void validateEmailLive(String value) {
    if (value.isEmpty) {
      emailError.value = "";
      isEmailValid.value = false;
      return;
    }

    if (!GetUtils.isEmail(value.trim())) {
      emailError.value = "Enter a valid email";
      isEmailValid.value = false;
      return;
    }

    emailError.value = "";
    isEmailValid.value = true;
  }

  String? validateEmailField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Email is required";
    }

    if (!GetUtils.isEmail(value.trim())) {
      return "Enter a valid email";
    }

    return null;
  }
}
