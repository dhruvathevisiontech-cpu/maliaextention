import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:maliaextention/typo/appsnackbar.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';
import 'package:maliaextention/apps/module/Authentication/auth_session_helper.dart';

class GoogleAuthController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isAppleLoading = false.obs; // Apple loader
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    app: FirebaseAuth.instance.app,
    region: 'us-central1',
  );
  static Future<void>? _initialization;
  Future<void> _initializeGoogleSignIn() async {
    _initialization ??= _googleSignIn.initialize();
    await _initialization;
  }
  String _generateNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)],).join();
  }
  Future<Map<String, dynamic>> _checkProStylistAccess(User firebaseUser,) async {
    try {
      await firebaseUser.getIdToken(true);
      final callable = _functions.httpsCallable('getProStylistAccess');
      final result = await callable.call();
      if (result.data is! Map) {
        throw Exception('Invalid Pro Stylist response.');
      }
      final data = Map<String, dynamic>.from(result.data);
      if (data['success'] != true) {
        throw Exception('Pro Stylist verification failed.');
      }
      return {
        'isProStylist': data['isProStylist'] == true,
        'status': data['status']?.toString() ?? 'unknown',
      };
    } catch (e) {
      return {
        'isProStylist': false,
        'status': 'verification_unavailable',
      };
    }
  }
  Future<String> _syncShopifyCustomer(User firebaseUser) async {
    final currentUser = _firebaseAuth.currentUser;
    if (currentUser == null) {
      throw Exception('No authenticated Firebase user found.');
    }
    if (currentUser.uid != firebaseUser.uid) {
      throw Exception(
        'Firebase authentication session does not match the signed-in user.',
      );
    }
    final email = currentUser.email?.trim();
    if (email == null || email.isEmpty) {
      throw Exception(
        'Your authenticated account does not have an email address.',
      );
    }
    final idToken = await currentUser.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Unable to obtain Firebase authentication token.');
    }
    final callable = _functions.httpsCallable('syncGoogleCustomerToShopify',);
    final result = await callable.call();
    if (result.data is! Map) {
      throw Exception('Invalid Shopify synchronization response.');
    }
    final data = Map<String, dynamic>.from(result.data);
    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Shopify customer synchronization failed.',
      );
    }
    final customerId = data['customerId']?.toString().trim();
    if (customerId == null || customerId.isEmpty) {
      throw Exception('Shopify customer ID was not returned.');
    }
    return customerId;
  }
  Future<void> _saveAuthenticatedSession({required User firebaseUser, required String loginType, String? fallbackEmail,}) async {
    final email = firebaseUser.email?.trim().isNotEmpty == true ? firebaseUser.email!.trim() : fallbackEmail?.trim();
    if (email == null || email.isEmpty) {
      throw Exception('Your account does not have a valid email address.');
    }
    final firebaseIdToken = await firebaseUser.getIdToken();
    if (firebaseIdToken == null || firebaseIdToken.isEmpty) {
      throw Exception('Firebase ID token was not received.');
    }
    final access = await _checkProStylistAccess(firebaseUser);
    final customerId = await _syncShopifyCustomer(firebaseUser);
    await AuthSessionHelper.saveGoogleSession(
      email: email,
      firebaseUid: firebaseUser.uid,
      firebaseIdToken: firebaseIdToken,
      customerId: customerId,
      phone: firebaseUser.phoneNumber,
      isProStylist: access['isProStylist'] == true,
      proStylistStatus: access['status']?.toString() ?? 'unknown',
      loginType: loginType,
    );
  }
  Map<String, String> _getSocialNameParts(String? displayName) {
    final name = displayName?.trim() ?? '';
    if (name.isEmpty) {
      return {
        'firstName': '',
        'lastName': '',
      };
    }
    final parts = name.split(RegExp(r'\s+'));
    return {
      'firstName': parts.first,
      'lastName': parts.length > 1 ? parts.sublist(1).join(' ') : '',
    };
  }
  Future<void> _completeSocialSignup({
    required User firebaseUser,
    required String loginType,
    required bool smsMarketingConsent,
    required bool emailMarketingConsent,
  }) async {
    try {
      await firebaseUser.reload();
      final user = _firebaseAuth.currentUser;
      if (user == null || user.uid != firebaseUser.uid) {
        throw Exception('Authentication session was not found.');
      }
      final email = user.email?.trim().toLowerCase();
      if (email == null || email.isEmpty) {
        throw Exception(
          'Your authenticated account does not have an email address.',
        );
      }
      if (!user.emailVerified) {
        throw Exception(
          'A verified email address is required to create your account.',
        );
      }
      final idToken = await user.getIdToken(true);
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Unable to retrieve your authentication token.');
      }
      final nameParts = _getSocialNameParts(user.displayName);
      final callable = _functions.httpsCallable('createSocialShopifyCustomer',);
      debugPrint('[SOCIAL SIGNUP] =================================');
      debugPrint('[SOCIAL SIGNUP] Starting Shopify customer creation');
      debugPrint('[SOCIAL SIGNUP] Login type: $loginType');
      debugPrint('[SOCIAL SIGNUP] Firebase UID: ${user.uid}');
      debugPrint('[SOCIAL SIGNUP] Email: ${user.email}');
      debugPrint('[SOCIAL SIGNUP] Email verified: ${user.emailVerified}');
      final result = await callable.call({
        'firstName': nameParts['firstName'] ?? '',
        'lastName': nameParts['lastName'] ?? '',
        'phone': user.phoneNumber ?? '',
        'smsMarketingConsent': smsMarketingConsent,
        'emailMarketingConsent': emailMarketingConsent,
        'loginType': loginType,
      });
      debugPrint('[SOCIAL SIGNUP] Shopify function response: ${result.data}');

      final data = Map<String, dynamic>.from(result.data as Map);
      final customerId = data['customerId']?.toString();

      debugPrint('[SOCIAL SIGNUP] Shopify customer ID: $customerId');

      if (data['success'] != true ||
          customerId == null ||
          customerId.isEmpty) {
        throw Exception('Shopify customer creation was not successful.');
      }

      debugPrint('[SOCIAL SIGNUP] Shopify customer creation confirmed');
      final access = await _checkProStylistAccess(user);
      await AuthSessionHelper.saveGoogleSession(
        email: email,
        firebaseUid: user.uid,
        firebaseIdToken: idToken,
        customerId: customerId,
        phone: user.phoneNumber,
        isProStylist: access['isProStylist'] == true,
        proStylistStatus: access['status']?.toString() ?? 'unknown',
        loginType: loginType,
      );
      Get.offAllNamed(Routes.BOTTOMNAV);
    } on FirebaseFunctionsException catch (e) {
      throw Exception(
        e.message ?? 'Unable to create your Malia account.',
      );
    }
  }
  Future<void> signUpWithGoogle({
    bool smsMarketingConsent = false,
    bool emailMarketingConsent = false,
  }) async {
    debugPrint('[GOOGLE AUTH] CREATE ACCOUNT - Google signup started');
    if (isLoading.value || isAppleLoading.value) return;
    try {
      isLoading.value = true;
      await _initializeGoogleSignIn();
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final googleIdToken = googleAuth.idToken;
      if (googleIdToken == null || googleIdToken.isEmpty) {
        throw Exception('Google ID token was not received.');
      }
      final credential = GoogleAuthProvider.credential(idToken: googleIdToken,);
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      final user = userCredential.user;
      if (user == null) {
        throw Exception('Google authentication failed.');
      }
      await _completeSocialSignup(
        firebaseUser: user,
        loginType: 'google',
        smsMarketingConsent: smsMarketingConsent,
        emailMarketingConsent: emailMarketingConsent,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      AppSnackbar.error(e.description ?? e.toString(),);
    } on FirebaseAuthException catch (e) {
      AppSnackbar.error(e.message ?? e.code,);
    } catch (e) {
      AppSnackbar.error(e.toString().replaceFirst('Exception: ', ''),);
    } finally {
      isLoading.value = false;
    }
  }
  Future<void> signUpWithApple({
    bool smsMarketingConsent = false,
    bool emailMarketingConsent = false,
  }) async {
    debugPrint('[APPLE AUTH] CREATE ACCOUNT - Apple signup started');

    if (isLoading.value || isAppleLoading.value) return;

    try {
      isAppleLoading.value = true;

      final rawNonce = _generateNonce();
      final nonce = sha256.convert(utf8.encode(rawNonce)).toString();

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      final appleIdToken = appleCredential.identityToken;

      if (appleIdToken == null || appleIdToken.isEmpty) {
        throw Exception('Apple identity token was not received.');
      }

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleIdToken,
        rawNonce: rawNonce,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(
        oauthCredential,
      );

      final user = userCredential.user;

      if (user == null) {
        throw Exception('Apple authentication failed.');
      }

      final firstName = appleCredential.givenName?.trim() ?? '';
      final lastName = appleCredential.familyName?.trim() ?? '';

      final fullName = [
        firstName,
        lastName,
      ].where((name) => name.isNotEmpty).join(' ');

      if (fullName.isNotEmpty) {
        await user.updateDisplayName(fullName);
        await user.reload();
      }

      final currentUser = _firebaseAuth.currentUser;

      if (currentUser == null) {
        throw Exception('Apple authentication session was not found.');
      }

      await _completeSocialSignup(
        firebaseUser: currentUser,
        loginType: 'apple',
        smsMarketingConsent: smsMarketingConsent,
        emailMarketingConsent: emailMarketingConsent,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return;

      AppSnackbar.error(e.message);
    } on FirebaseAuthException catch (e) {
      AppSnackbar.error(e.message ?? e.code);
    } catch (e) {
      AppSnackbar.error(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isAppleLoading.value = false;
    }
  }
  Future<void> signInWithApple() async {
    debugPrint('[APPLE AUTH] LOGIN - Apple sign-in started');

    if (isLoading.value || isAppleLoading.value) return;

    try {
      isAppleLoading.value = true;
      debugPrint('[APPLE AUTH] Apple loader activated');

      final rawNonce = _generateNonce();
      final nonce = sha256.convert(utf8.encode(rawNonce)).toString();

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      final appleIdToken = appleCredential.identityToken;

      if (appleIdToken == null || appleIdToken.isEmpty) {
        throw Exception('Apple identity token was not received.');
      }

      final credential = OAuthProvider('apple.com').credential(
        idToken: appleIdToken,
        rawNonce: rawNonce,
      );

      final userCredential =
      await _firebaseAuth.signInWithCredential(credential);

      final firebaseUser = userCredential.user;

      if (firebaseUser == null) {
        throw Exception('Firebase user was not returned.');
      }

      final fullName = [
        appleCredential.givenName,
        appleCredential.familyName,
      ].where((name) => name != null && name.isNotEmpty).join(' ');

      if (fullName.isNotEmpty &&
          (firebaseUser.displayName == null ||
              firebaseUser.displayName!.isEmpty)) {
        await firebaseUser.updateDisplayName(fullName);
      }

      await _saveAuthenticatedSession(
        firebaseUser: firebaseUser,
        loginType: 'apple',
        fallbackEmail: appleCredential.email,
      );

      Get.offAllNamed(Routes.BOTTOMNAV);
      AppSnackbar.success('Apple sign-in successful.');

    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return;
      }
      AppSnackbar.error(e.message);

    } on FirebaseAuthException catch (e) {
      AppSnackbar.error(e.message ?? e.code);

    } on FirebaseFunctionsException catch (e) {
      AppSnackbar.error(
        e.message ?? 'Unable to synchronize your Shopify account.',
      );

    } catch (e) {
      AppSnackbar.error(
        e.toString().replaceFirst('Exception: ', ''),
      );

    } finally {
      isAppleLoading.value = false;
      debugPrint('[APPLE AUTH] Apple loader stopped');
    }
  }
  Future<void> signInWithGoogle() async {
    debugPrint('[GOOGLE AUTH] LOGIN - Google sign-in started');

    if (isLoading.value || isAppleLoading.value) return;

    try {
      isLoading.value = true;
      debugPrint('[GOOGLE AUTH] Google loader activated');

      await _initializeGoogleSignIn();

      final GoogleSignInAccount googleUser =
      await _googleSignIn.authenticate();

      final GoogleSignInAuthentication googleAuth =
          googleUser.authentication;

      final googleIdToken = googleAuth.idToken;

      if (googleIdToken == null || googleIdToken.isEmpty) {
        throw Exception('Google ID token was not received.');
      }

      final credential = GoogleAuthProvider.credential(
        idToken: googleIdToken,
      );

      final userCredential =
      await _firebaseAuth.signInWithCredential(credential);

      final firebaseUser = userCredential.user;

      if (firebaseUser == null) {
        throw Exception('Firebase user was not returned.');
      }

      await _saveAuthenticatedSession(
        firebaseUser: firebaseUser,
        loginType: 'google',
        fallbackEmail: googleUser.email,
      );

      AppSnackbar.success('Google sign-in successful.');
      Get.offAllNamed(Routes.BOTTOMNAV);

    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return;
      }
      AppSnackbar.error(e.description ?? e.toString());

    } on FirebaseAuthException catch (e) {
      AppSnackbar.error(e.message ?? e.code);

    } on FirebaseFunctionsException catch (e) {
      AppSnackbar.error(
        e.message ?? 'Unable to synchronize your Shopify account.',
      );

    } catch (e) {
      AppSnackbar.error(
        e.toString().replaceFirst('Exception: ', ''),
      );

    } finally {
      isLoading.value = false;
      debugPrint('[GOOGLE AUTH] Google loader stopped');
    }
  }
}
