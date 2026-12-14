import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:maliaextention/firebase_options.dart';
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _initialized = false;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<User?>? _authStateSubscription;
  Future<void> initialize() async {
    if (_initialized) return;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    });
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    });
    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((String token) async {
        await _saveTokenForCurrentUser(token);
      },
      onError: (error) {
      },
    );
    _authStateSubscription = _auth.authStateChanges().listen(
      (User? user) async {
        if (user == null) {
          return;
        }
        await _syncTokenForUser(user.uid);
      },
      onError: (error) {
      },
    );
    _initialized = true;
  }
  Future<String?> requestPermissionAndGetToken() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        announcement: false,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
      );
      if (settings.authorizationStatus != AuthorizationStatus.authorized && settings.authorizationStatus != AuthorizationStatus.provisional) {
        return null;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS) {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken == null) {
          return null;
        }
      }
      final fcmToken = await _messaging.getToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await _saveTokenForCurrentUser(fcmToken);
      }
      return fcmToken;
    } catch (error, stackTrace) {
      return null;
    }
  }
  Future<void> _syncTokenForUser(String uid) async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('[FCM] No registration token available to sync.');
        return;
      }
      if (_auth.currentUser?.uid != uid) return;
      await _saveToken(uid, token);
    } catch (error) {
    }
  }
  Future<void> _saveTokenForCurrentUser(String token) async {
    final user = _auth.currentUser;
    if (user == null) {
      return;
    }
    await _saveToken(user.uid, token);
  }
  Future<void> _saveToken(String uid, String token) async {
    try {
      final tokenDocument = _firestore.collection('users').doc(uid).collection('fcmTokens').doc(token);
      final platform = defaultTargetPlatform.name;
      final currentUid = _auth.currentUser?.uid;
      await tokenDocument.set({
        'token': token,
        'platform': platform,
        'enabled': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error, stackTrace) {
    }
  }
  void listenForTokenRefresh(void Function(String token) onToken) {
    _messaging.onTokenRefresh.listen(
      onToken,
      onError: (error) {
      },
    );
  }
  Future<String?> getCurrentToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveTokenForCurrentUser(token);
      }
      return token;
    } catch (error) {
      return null;
    }
  }
}