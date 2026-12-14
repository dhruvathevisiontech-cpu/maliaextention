import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';

class AuthSessionHelper {
  static final GetStorage _storage = GetStorage();
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  static const String _accessTokenKey = 'malia_access_token';
  static const String _idTokenKey = 'malia_id_token';
  static const String _refreshTokenKey = 'malia_refresh_token';
  static const String _tokenExpiryKey = 'malia_token_expiry';
  static Future<void> saveFirebaseSession({
    required String email,
    required String firebaseUid,
    required String firebaseIdToken,
    required String loginType,
    String? customerId,
    String? phone,
    bool isProStylist = false,
    String proStylistStatus = 'unknown',
  }) async {
    if (firebaseUid.trim().isEmpty) {
      throw Exception('Firebase UID is missing.');
    }
    if (firebaseIdToken.trim().isEmpty) {
      throw Exception('Firebase ID token is missing.');
    }
    if (email.trim().isEmpty) {
      throw Exception('Customer email is missing.');
    }
    final normalizedEmail = email.trim().toLowerCase();
    await _secureStorage.write(key: _idTokenKey, value: firebaseIdToken);
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    await _secureStorage.delete(key: _tokenExpiryKey);
    final session = <String, dynamic>{
      'email': normalizedEmail,
      'customerId': customerId,
      'firebaseUid': firebaseUid,
      'loginType': loginType,
      'phone': phone,
      'isProStylist': isProStylist,
      'proStylistStatus': proStylistStatus,
      'isLoggedIn': true,
      'createdAt': DateTime.now().toIso8601String(),
    };
    await _storage.write('session', session);
    await _storage.write('isLoggedIn', true);
    await _storage.write('userEmail', normalizedEmail);
    await _storage.write('customerId', customerId);
    await _storage.write('firebaseUid', firebaseUid);
    await _storage.write('loginType', loginType);
    await _storage.write('isProStylist', isProStylist);
    await _storage.write('proStylistStatus', proStylistStatus);
  }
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
    await _secureStorage.write(key: _accessTokenKey, value: token);
    if (idToken != null && idToken.isNotEmpty) {
      await _secureStorage.write(key: _idTokenKey, value: idToken);
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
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
      'isProStylist': false,
      'proStylistStatus': 'unknown',
      'isLoggedIn': true,
      'createdAt': DateTime.now().toIso8601String(),
    };
    await _storage.write('session', session);
    await _storage.write('isLoggedIn', true);
    await _storage.write('userEmail', email);
    await _storage.write('customerId', customerId);
    await _storage.write('loginType', loginType);
    await _storage.write('isProStylist', false);
    await _storage.write('proStylistStatus', 'unknown');
  }
  static Future<void> saveGoogleSession({
    required String email,
    required String firebaseUid,
    required String firebaseIdToken,
    String? customerId,
    String? phone,
    bool isProStylist = false,
    String proStylistStatus = 'unknown',
    String loginType = 'google',
  }) async {
    await saveFirebaseSession(
      email: email,
      firebaseUid: firebaseUid,
      firebaseIdToken: firebaseIdToken,
      loginType: loginType,
      customerId: customerId,
      phone: phone,
      isProStylist: isProStylist,
      proStylistStatus: proStylistStatus,
    );
  }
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
  static bool isProStylist() {
    return _storage.read('isProStylist') == true;
  }

  static String getProStylistStatus() {
    return _storage.read('proStylistStatus')?.toString() ?? 'unknown';
  }

  static Future<String?> getAccessToken() async {
    return _secureStorage.read(key: _accessTokenKey);
  }

  static Future<String?> getIdToken() async {
    return _secureStorage.read(key: _idTokenKey);
  }

  static Future<String?> getRefreshToken() async {
    return _secureStorage.read(key: _refreshTokenKey);
  }

  static Future<DateTime?> getAccessTokenExpiry() async {
    final value = await _secureStorage.read(key: _tokenExpiryKey);
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  static Future<void> logout() async {
    await clearSession();
  }
  static Future<void> clearSession() async {
    await _storage.remove('session');
    await _storage.remove('isLoggedIn');
    await _storage.remove('userEmail');
    await _storage.remove('customerId');
    await _storage.remove('firebaseUid');
    await _storage.remove('loginType');
    await _storage.remove('isProStylist');
    await _storage.remove('proStylistStatus');
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _idTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    await _secureStorage.delete(key: _tokenExpiryKey);
  }
}