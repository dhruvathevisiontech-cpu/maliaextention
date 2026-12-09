
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';

class AuthSessionHelper {
  static final GetStorage _storage = GetStorage();

  static const FlutterSecureStorage _secureStorage =
  FlutterSecureStorage();

  static const String _accessTokenKey = 'malia_access_token';
  static const String _idTokenKey = 'malia_id_token';
  static const String _refreshTokenKey = 'malia_refresh_token';
  static const String _tokenExpiryKey = 'malia_token_expiry';


  // --------------------------------------------------
  // SAVE FIREBASE + SHOPIFY CUSTOMER SESSION
  // --------------------------------------------------

  static Future<void> saveFirebaseSession({
    required String email,
    required String firebaseUid,
    required String firebaseIdToken,
    required String loginType,
    String? customerId,
    String? phone,
  }) async {
    if (firebaseUid.isEmpty) {
      throw Exception('Firebase UID is missing.');
    }

    if (firebaseIdToken.isEmpty) {
      throw Exception('Firebase ID token is missing.');
    }

    if (email.trim().isEmpty) {
      throw Exception('Customer email is missing.');
    }

    final normalizedEmail = email.trim().toLowerCase();

    // Store Firebase ID token securely.
    await _secureStorage.write(
      key: _idTokenKey,
      value: firebaseIdToken,
    );

    // Remove old incorrectly stored credentials.
    await _secureStorage.delete(
      key: _accessTokenKey,
    );

    await _secureStorage.delete(
      key: _refreshTokenKey,
    );

    await _secureStorage.delete(
      key: _tokenExpiryKey,
    );

    final session = <String, dynamic>{
      'email': normalizedEmail,
      'customerId': customerId,
      'firebaseUid': firebaseUid,
      'loginType': loginType,
      'phone': phone,
      'isLoggedIn': true,
      'createdAt': DateTime.now().toIso8601String(),
    };

    await _storage.write('session', session);
    await _storage.write('isLoggedIn', true);
    await _storage.write('userEmail', normalizedEmail);
    await _storage.write('customerId', customerId);
    await _storage.write('firebaseUid', firebaseUid);
    await _storage.write('loginType', loginType);
  }

  // --------------------------------------------------
  // LEGACY SESSION SUPPORT
  // --------------------------------------------------

  static Future<void> saveSession({
    required String email,
    required String customerId,
    required String token,
    required String loginType,
    String? phone,
    String? idToken,
    String? refreshToken,
    DateTime? accessTokenExpiresAt,
  }) async {
    if (token.isEmpty) {
      throw Exception('Session token is empty.');
    }

    await _secureStorage.write(
      key: _accessTokenKey,
      value: token,
    );

    if (idToken != null && idToken.isNotEmpty) {
      await _secureStorage.write(
        key: _idTokenKey,
        value: idToken,
      );
    }

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _secureStorage.write(
        key: _refreshTokenKey,
        value: refreshToken,
      );
    }

    if (accessTokenExpiresAt != null) {
      await _secureStorage.write(
        key: _tokenExpiryKey,
        value: accessTokenExpiresAt.toIso8601String(),
      );
    }

    final session = <String, dynamic>{
      'email': email,
      'customerId': customerId,
      'loginType': loginType,
      'phone': phone,
      'isLoggedIn': true,
      'createdAt': DateTime.now().toIso8601String(),
    };

    await _storage.write('session', session);
    await _storage.write('isLoggedIn', true);
    await _storage.write('userEmail', email);
    await _storage.write('customerId', customerId);
    await _storage.write('loginType', loginType);
  }

  // --------------------------------------------------
  // GOOGLE LOGIN
  // --------------------------------------------------

  static Future<void> saveGoogleSession({
    required String email,
    required String firebaseUid,
    required String firebaseIdToken,
    String? phone,
  }) async {
    await saveFirebaseSession(
      email: email,
      firebaseUid: firebaseUid,
      firebaseIdToken: firebaseIdToken,
      loginType: 'google',
      phone: phone,
    );
  }

  // --------------------------------------------------
  // SESSION STATUS
  // --------------------------------------------------

  static bool isLoggedIn() {
    return _storage.read('isLoggedIn') == true;
  }

  static Map<String, dynamic>? getSession() {
    final session = _storage.read('session');

    if (session is Map) {
      return Map<String, dynamic>.from(session);
    }

    return null;
  }

  static String? getCustomerId() {
    final value = _storage.read('customerId');

    return value?.toString();
  }

  static String? getFirebaseUid() {
    final value = _storage.read('firebaseUid');

    return value?.toString();
  }

  static String? getUserEmail() {
    final value = _storage.read('userEmail');

    return value?.toString();
  }

  // --------------------------------------------------
  // SECURE TOKEN ACCESS
  // --------------------------------------------------

  static Future<String?> getAccessToken() async {
    return _secureStorage.read(
      key: _accessTokenKey,
    );
  }

  static Future<String?> getIdToken() async {
    return _secureStorage.read(
      key: _idTokenKey,
    );
  }

  static Future<String?> getRefreshToken() async {
    return _secureStorage.read(
      key: _refreshTokenKey,
    );
  }

  static Future<DateTime?> getAccessTokenExpiry() async {
    final value = await _secureStorage.read(
      key: _tokenExpiryKey,
    );

    if (value == null) return null;

    return DateTime.tryParse(value);
  }

  // --------------------------------------------------
  // LOGOUT
  // --------------------------------------------------

  static Future<void> logout() async {
    await clearSession();
  }

  // --------------------------------------------------
  // CLEAR ALL SESSION DATA
  // --------------------------------------------------

  static Future<void> clearSession() async {
    await _storage.remove('session');
    await _storage.remove('isLoggedIn');
    await _storage.remove('userEmail');
    await _storage.remove('customerId');
    await _storage.remove('firebaseUid');
    await _storage.remove('loginType');

    await _secureStorage.delete(
      key: _accessTokenKey,
    );

    await _secureStorage.delete(
      key: _idTokenKey,
    );

    await _secureStorage.delete(
      key: _refreshTokenKey,
    );

    await _secureStorage.delete(
      key: _tokenExpiryKey,
    );
  }
}
