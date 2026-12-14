import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/Authentication/login/controller/logincontroller.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';

class Loginotpcontroller extends GetxController {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );
  final otpController = TextEditingController();
  final otpFocusNode = FocusNode();
  final isLoading = false.obs;
  final isResending = false.obs;
  final email = ''.obs;
  final canResend = false.obs;
  final seconds = 60.obs;
  final isProStylist = false.obs;
  final proStylistStatus = 'unknown'.obs;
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
    seconds.value = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (seconds.value <= 1) {
        timer.cancel();
        seconds.value = 0;
        canResend.value = true;
      } else {
        seconds.value--;
      }
    });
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
    if (e.contains('resource-exhausted') || e.contains('too-many-requests')) {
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

  Future<void> _checkProStylistAccess(User firebaseUser) async {
    isProStylist.value = false;
    proStylistStatus.value = 'unknown';
    try {
      await firebaseUser.getIdToken(true);
      final result = await _functions
          .httpsCallable('getProStylistAccess')
          .call();
      if (result.data is! Map) {
        throw Exception('Invalid Pro Stylist access response format.');
      }
      final response = Map<String, dynamic>.from(result.data as Map);
      if (response['success'] != true) {
        throw Exception('Unable to verify Pro Stylist access.');
      }
      final accessGranted = response['isProStylist'] == true;
      final status = response['status']?.toString().trim() ?? 'unknown';
      isProStylist.value = accessGranted;
      proStylistStatus.value = status.isEmpty ? 'unknown' : status;
    } catch (error, stackTrace) {
      isProStylist.value = false;
      proStylistStatus.value = 'verification_unavailable';
    }
  }

  Future<void> verifyOtp() async {
    if (isLoading.value) {
      return;
    }
    final enteredOtp = otpController.text.trim();
    final normalizedEmail = email.value.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      AppSnackbar.error('Email address is missing.');
      return;
    }
    if (enteredOtp.length != 6) {
      AppSnackbar.error('Please enter the complete verification code.');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(enteredOtp)) {
      AppSnackbar.error('Please enter a valid verification code.');
      return;
    }
    isLoading.value = true;
    try {
      final callable = _functions.httpsCallable('verifyOtpEmail');
      final result = await callable.call({
        'email': normalizedEmail,
        'otp': enteredOtp,
      });
      if (result.data is! Map) {
        throw Exception('Invalid Cloud Function response format.');
      }
      final response = Map<String, dynamic>.from(result.data as Map);
      if (response['success'] != true) {
        throw Exception('OTP verification failed.');
      }
      final customToken = response['customToken']?.toString() ?? '';
      if (customToken.isEmpty) {
        throw Exception('Firebase authentication token is missing.');
      }
      Map<String, dynamic>? customer;
      if (response['customer'] is Map) {
        customer = Map<String, dynamic>.from(response['customer'] as Map);
      }
      String? customerId;
      if (customer != null) {
        final rawCustomerId = customer['id']?.toString().trim();
        if (rawCustomerId != null && rawCustomerId.isNotEmpty) {
          customerId = rawCustomerId;
        }
      }
      final userCredential = await FirebaseAuth.instance.signInWithCustomToken(
        customToken,
      );
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw Exception('Firebase user is null after authentication.');
      }
      await _checkProStylistAccess(firebaseUser);
      if (!Get.isRegistered<Logincontroller>()) {
        throw Exception('Login controller is not available.');
      }
      final loginController = Get.find<Logincontroller>();
      await loginController.completeLoginSession(
        email: normalizedEmail,
        customerId: customerId,
        loginType: 'email',
        isProStylist: isProStylist.value,
        proStylistStatus: proStylistStatus.value,
      );
      AppSnackbar.success('Login successful!');
      Get.offAllNamed(Routes.BOTTOMNAV);
    } on FirebaseFunctionsException catch (e, stackTrace) {
      AppSnackbar.error(
        e.message ?? 'Unable to verify your verification code.',
      );
    } on FirebaseAuthException catch (e, stackTrace) {
      AppSnackbar.error(e.message ?? 'Firebase authentication failed.');
    } catch (e, stackTrace) {
      AppSnackbar.error('Unable to complete login. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendOtp() async {
    if (!canResend.value || isResending.value) {
      return;
    }
    final normalizedEmail = email.value.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      AppSnackbar.error('Email address is missing.');
      return;
    }
    try {
      isResending.value = true;
      final result = await _functions.httpsCallable('sendOtpEmail').call({
        'email': normalizedEmail,
      });
      if (result.data is Map) {
        final response = Map<String, dynamic>.from(result.data as Map);
        if (response['success'] != true) {
          throw Exception('Unable to resend OTP.');
        }
      }
      otpController.clear();
      otpFocusNode.requestFocus();
      startTimer();
      AppSnackbar.success('OTP resent successfully.');
    } on FirebaseFunctionsException catch (e, stackTrace) {
      AppSnackbar.error(getReadableError(e));
    } catch (e, stackTrace) {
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
