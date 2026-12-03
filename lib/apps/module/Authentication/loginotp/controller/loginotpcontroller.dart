
import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/Authentication/login/controller/logincontroller.dart';

import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';

class Loginotpcontroller extends GetxController {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  final FirebaseFunctions _functions =
  FirebaseFunctions.instanceFor(region: 'us-central1');

  final otpController = TextEditingController();
  final otpFocusNode = FocusNode();

  final isLoading = false.obs;
  final isResending = false.obs;

  final email = ''.obs;

  final canResend = false.obs;
  final seconds = 30.obs;

  Timer? _timer;

  @override
  void onInit() {
    super.onInit();

    final arguments = Get.arguments;

    if (arguments is Map) {
      email.value = arguments['email']?.toString() ?? '';
    }

    startTimer();
  }

  void startTimer() {
    _timer?.cancel();

    canResend.value = false;
    seconds.value = 30;

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (seconds.value <= 1) {
          timer.cancel();
          seconds.value = 0;
          canResend.value = true;
        } else {
          seconds.value--;
        }
      },
    );
  }

  String getReadableError(dynamic error) {
    final e = error.toString().toLowerCase();

    if (e.contains('network') ||
        e.contains('socket') ||
        e.contains('unavailable')) {
      return 'Please check your internet connection.';
    }

    if (e.contains('timeout')) {
      return 'Request timed out. Please try again.';
    }

    if (e.contains('permission-denied')) {
      return 'Permission denied.';
    }

    if (e.contains('resource-exhausted') ||
        e.contains('too-many-requests')) {
      return 'Too many attempts. Please try again later.';
    }

    if (e.contains('invalid-otp')) {
      return 'Invalid OTP. Please try again.';
    }

    if (e.contains('expired')) {
      return 'Your OTP has expired. Please request a new one.';
    }

    return 'Something went wrong. Please try again.';
  }

  Future<void> verifyOtp() async {
    if (isLoading.value) return;

    final enteredOtp = otpController.text.trim();
    final normalizedEmail = email.value.trim().toLowerCase();

    if (enteredOtp.length != 6) {
      AppSnackbar.error("Please enter the complete verification code.");
      return;
    }

    isLoading.value = true;

    try {
      debugPrint("VERIFY OTP: $normalizedEmail");

      // STEP 1: Call Firebase OTP verification.
      final result = await FirebaseFunctions.instanceFor(
        region: "us-central1",
      ).httpsCallable("verifyOtpEmail").call({
        "email": normalizedEmail,
        "otp": enteredOtp,
      });

      final response = Map<String, dynamic>.from(
        result.data as Map,
      );

      debugPrint("VERIFY OTP RESPONSE: $response");

      if (response["success"] != true) {
        throw Exception("OTP verification failed.");
      }

      // STEP 2: Get Firebase custom token.
      final customToken = response["customToken"]?.toString() ?? "";

      if (customToken.isEmpty) {
        throw Exception("Firebase authentication token is missing.");
      }

      // STEP 3: Get Shopify customer details.
      final customer = Map<String, dynamic>.from(
        response["customer"] as Map,
      );

      final customerId = customer["id"]?.toString() ?? "";

      if (customerId.isEmpty) {
        throw Exception("Shopify customer ID is missing.");
      }

      debugPrint("SHOPIFY CUSTOMER ID: $customerId");

      // STEP 4: Sign in to Firebase.
      final userCredential = await FirebaseAuth.instance
          .signInWithCustomToken(customToken);

      debugPrint(
        "FIREBASE LOGIN SUCCESS: ${userCredential.user?.uid}",
      );

      // STEP 5: Save Shopify customer session.
      final loginController = Get.find<Logincontroller>();

      await loginController.completeLoginSession(
        email: normalizedEmail,
        customerId: customerId,
        loginType: "email",
      );

      debugPrint("MALIA CUSTOMER SESSION SAVED");

      // STEP 6: Navigate to home.
      AppSnackbar.success("Login successful!");

      Get.offAllNamed(Routes.BOTTOMNAV);

    } on FirebaseFunctionsException catch (e) {
      debugPrint("OTP FIREBASE ERROR: ${e.code}");
      debugPrint("OTP FIREBASE MESSAGE: ${e.message}");

      AppSnackbar.error(
        e.message ?? "Unable to verify your verification code.",
      );

    } catch (e, stackTrace) {
      debugPrint("OTP VERIFICATION ERROR: $e");
      debugPrint("$stackTrace");

      AppSnackbar.error(
        "Unable to complete login. Please try again.",
      );

    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendOtp() async {
    if (!canResend.value || isResending.value) return;

    try {
      isResending.value = true;

      await _functions.httpsCallable('sendOtpEmail').call({
        'email': email.value.trim(),
      });

      otpController.clear();
      otpFocusNode.requestFocus();

      startTimer();

      AppSnackbar.success('OTP resent successfully.');
    } on FirebaseFunctionsException catch (e) {
      debugPrint('Resend OTP Error: ${e.code} - ${e.message}');
      AppSnackbar.error(getReadableError(e));
    } catch (e) {
      debugPrint('Resend OTP Error: $e');
      AppSnackbar.error(getReadableError(e));
    } finally {
      isResending.value = false;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    otpController.dispose();
    otpFocusNode.dispose();

    super.onClose();
  }
}
