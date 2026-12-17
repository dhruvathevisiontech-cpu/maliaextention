
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';

class SplashController extends GetxController
    with GetSingleTickerProviderStateMixin {
  static const String _tag = '[SPLASH]';

  late AnimationController animationController;

  late Animation<double> logoScale;
  late Animation<double> logoOpacity;
  late Animation<double> logoRotation;
  late Animation<double> glowOpacity;

  bool _sessionCheckStarted = false;
  bool _navigationCompleted = false;

  void _log(String message) {
    debugPrint('$_tag $message');
  }

  @override
  void onInit() {
    super.onInit();

    _log('Controller initialized.');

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

    _log('Animations configured.');
  }

  @override
  void onReady() {
    super.onReady();

    _log('Splash screen ready.');

    animationController.forward();

    checkSession();
  }

  Future<void> checkSession() async {
    if (_sessionCheckStarted) {
      _log('Duplicate session check ignored.');
      return;
    }

    _sessionCheckStarted = true;

    final stopwatch = Stopwatch()..start();

    _log('Starting session validation.');

    try {
      await Future.delayed(
        const Duration(milliseconds: 2300),
      );

      if (isClosed) return;

      _log('Reading local session.');

      final session = AuthSessionHelper.getSession();

      final firebaseUser = FirebaseAuth.instance.currentUser;

      final localLoggedIn =
          session?['isLoggedIn'] == true &&
              AuthSessionHelper.isLoggedIn();

      final hasFirebaseUser = firebaseUser != null;

      final isAnonymous = firebaseUser?.isAnonymous ?? false;

      _log('Local session exists: ${session != null}');
      _log('Local logged-in state: $localLoggedIn');
      _log('Firebase user exists: $hasFirebaseUser');
      _log('Firebase anonymous: $isAnonymous');

      // Current guest policy:
      // Guests are not treated as authenticated customers.
      if (isAnonymous) {
        _log('Anonymous guest detected.');

        await _handleGuestSession();

        return;
      }

      // No local session and no Firebase user.
      if (!localLoggedIn && firebaseUser == null) {
        _log('Fresh or logged-out user detected.');

        await AuthSessionHelper.clearSession();

        _navigateToOnboarding();

        return;
      }

      // Local session exists but Firebase user is missing.
      if (localLoggedIn && firebaseUser == null) {
        _log('Local session exists without Firebase user.');

        await AuthSessionHelper.clearSession();

        _navigateToOnboarding();

        return;
      }

      // Firebase user exists but local session is missing.
      if (!localLoggedIn && firebaseUser != null) {
        _log('Firebase user exists without local session.');

        _log('Clearing unverified local authentication state.');

        await AuthSessionHelper.clearSession();

        await FirebaseAuth.instance.signOut();

        _navigateToOnboarding();

        return;
      }

      if (firebaseUser == null || session == null) {
        _log('Required authentication information is missing.');

        await AuthSessionHelper.clearSession();

        _navigateToOnboarding();

        return;
      }

      final sessionUid =
      session['firebaseUid']?.toString().trim();

      final firebaseUid = firebaseUser.uid;

      if (sessionUid == null ||
          sessionUid.isEmpty ||
          sessionUid != firebaseUid) {
        _log('Firebase UID mismatch detected.');

        await AuthSessionHelper.clearSession();

        await FirebaseAuth.instance.signOut();

        _navigateToOnboarding();

        return;
      }

      final localEmail =
      session['email']?.toString().trim().toLowerCase();

      final firebaseEmail =
      firebaseUser.email?.trim().toLowerCase();

      if (localEmail != null &&
          localEmail.isNotEmpty &&
          firebaseEmail != null &&
          firebaseEmail.isNotEmpty &&
          localEmail != firebaseEmail) {
        _log('Email mismatch detected.');

        await AuthSessionHelper.clearSession();

        await FirebaseAuth.instance.signOut();

        _navigateToOnboarding();

        return;
      }

      _log('Local and Firebase identity match.');

      // Ask Firebase Auth to refresh/verify its ID token.
      // Never log or persist the token in application logs.
      try {
        final token = await firebaseUser.getIdToken(true);

        if (token == null || token.isEmpty) {
          throw FirebaseAuthException(
            code: 'invalid-id-token',
            message: 'Firebase ID token is unavailable.',
          );
        }

        _log('Firebase ID token refresh successful.');
      } on FirebaseAuthException catch (error) {
        _log('Firebase token validation failed: ${error.code}');

        // Do not destroy the account for transient network errors.
        if (_isPermanentAuthError(error.code)) {
          await AuthSessionHelper.clearSession();
          await FirebaseAuth.instance.signOut();

          _navigateToOnboarding();
        } else {
          _log('Authentication verification could not complete.');
          _log('Do not clear the existing session automatically.');

          _navigateToOnboarding();
        }

        return;
      }

      if (isClosed) return;

      _log('Authenticated customer validation successful.');

      _navigateToBottomNavigation();
    } catch (error, stackTrace) {
      _log('Session validation error: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (isClosed) return;

      // Unexpected storage or runtime failures should not
      // automatically sign out a valid Firebase account.
      _log('Unexpected validation failure. Using safe onboarding fallback.');

      _navigateToOnboarding();
    } finally {
      stopwatch.stop();

      _log(
        'Session validation completed in '
            '${stopwatch.elapsedMilliseconds}ms.',
      );
    }
  }

  bool _isPermanentAuthError(String code) {
    const permanentErrors = {
      'user-disabled',
      'user-not-found',
      'user-token-expired',
      'invalid-user-token',
      'user-mismatch',
    };

    return permanentErrors.contains(code);
  }

  Future<void> _handleGuestSession() async {
    _log('Guest account requires separate session handling.');

    // Current policy: do not automatically enter the
    // authenticated customer area as an anonymous user.
    //
    // Guest routing will be implemented after the guest
    // authentication flow and guest persistence are verified.

    await AuthSessionHelper.clearSession();

    _navigateToOnboarding();
  }

  void _navigateToBottomNavigation() {
    if (_navigationCompleted || isClosed) return;

    _navigationCompleted = true;

    _log('Navigating to BOTTOMNAV.');

    Get.offAllNamed(Routes.BOTTOMNAV);
  }

  void _navigateToOnboarding() {
    if (_navigationCompleted || isClosed) return;

    _navigationCompleted = true;

    _log('Navigating to ONBOARDING.');

    Get.offAllNamed(Routes.ONBOARDING);
  }

  @override
  void onClose() {
    _log('Disposing animation controller.');

    animationController.dispose();

    super.onClose();
  }
}
