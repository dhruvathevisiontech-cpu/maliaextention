import 'dart:async';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';


class SplashController extends GetxController with GetSingleTickerProviderStateMixin {
  late AnimationController animationController;
  late Animation<double> logoScale;
  late Animation<double> logoOpacity;
  late Animation<double> logoRotation;
  late Animation<double> glowOpacity;

  @override
  void onInit() {
    super.onInit();

    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    logoScale = Tween<double>(
      begin: 0.78,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: animationController,
        curve: Curves.easeOutBack,
      ),
    );

    logoOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(
          0.0,
          0.55,
          curve: Curves.easeOut,
        ),
      ),
    );

    logoRotation = Tween<double>(
      begin: -0.025,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    glowOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(
          0.15,
          0.65,
          curve: Curves.easeOut,
        ),
      ),
    );
  }

  @override
  void onReady() {
    super.onReady();
    animationController.forward();
    checkSession();
  }

  Future<void> checkSession() async {
    await Future.delayed(const Duration(milliseconds: 2300));

    if (isClosed) return;

    final session = AuthSessionHelper.getSession();
    final firebaseUser = FirebaseAuth.instance.currentUser;

    final hasLocalSession = session?['isLoggedIn'] == true;
    final hasFirebaseUser =
        firebaseUser != null && !firebaseUser.isAnonymous;

    if (hasLocalSession && hasFirebaseUser) {
      Get.offAllNamed(Routes.BOTTOMNAV);
      return;
    }

    // Clear any stale local session.
    await AuthSessionHelper.clearSession();

    // Remove a registered Firebase session if its local session is missing.
    if (firebaseUser != null && !firebaseUser.isAnonymous) {
      await FirebaseAuth.instance.signOut();
    }

    if (isClosed) return;

    Get.offAllNamed(Routes.LOGIN);
  }
  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }
}