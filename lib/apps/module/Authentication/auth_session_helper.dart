
import 'package:flutter/foundation.dart';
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

  static const String _sessionKey = 'session';

  static void _log(String message) {
    if (kDebugMode) {
      debugPrint('[AUTH SESSION] $message');
    }
  }

  static String _normalizeEmail(String email) {
    return email.trim().toLowerCase();
  }

  static Future<void> _writeOptionalSecureValue({
    required String key,
    String? value,
  }) async {
    if (value == null || value.trim().isEmpty) {
      await _secureStorage.delete(key: key);
    } else {
      await _secureStorage.write(
        key: key,
        value: value,
      );
    }
  }

  static Future<void> _writeSessionMetadata(
      Map<String, dynamic> session,
      ) async {
    // The session object is the authoritative local metadata record.
    await _storage.write(_sessionKey, session);

    // Compatibility keys retained for existing app code.
    await _storage.write('isLoggedIn', true);
    await _storage.write('userEmail', session['email']);
    await _storage.write('customerId', session['customerId']);
    await _storage.write('firebaseUid', session['firebaseUid']);
    await _storage.write('loginType', session['loginType']);
    await _storage.write('isProStylist', session['isProStylist']);
    await _storage.write(
      'proStylistStatus',
      session['proStylistStatus'],
    );
  }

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
    debugPrint('[AUTH SESSION] =================================');
    debugPrint('[AUTH SESSION] saveFirebaseSession called');
    debugPrint('[AUTH SESSION] Login type: $loginType');
    debugPrint('[AUTH SESSION] Firebase UID: $firebaseUid');
    debugPrint('[AUTH SESSION] Customer ID received: $customerId');
    debugPrint('[AUTH SESSION] =================================');
    final normalizedEmail = _normalizeEmail(email);

    if (firebaseUid.trim().isEmpty) {
      throw ArgumentError('Firebase UID is missing.');
    }

    if (firebaseIdToken.trim().isEmpty) {
      throw ArgumentError('Firebase ID token is missing.');
    }

    if (normalizedEmail.isEmpty) {
      throw ArgumentError('Customer email is missing.');
    }
    _log('Saving Firebase session.');
    _log('Login type: $loginType');
    _log('Pro Stylist account: $isProStylist');

    try {
      await _secureStorage.write(
        key: _idTokenKey,
        value: firebaseIdToken,
      );

      // Firebase Auth manages its own token refresh.
      // Do not retain legacy access/refresh credentials.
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

      await _writeSessionMetadata(session);

      _log('Firebase session saved successfully.');
    } catch (error, stackTrace) {
      _log('Failed to save Firebase session: $error');
      debugPrintStack(stackTrace: stackTrace);

      await clearSession();
      rethrow;
    }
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
    final normalizedEmail = _normalizeEmail(email);

    if (token.trim().isEmpty) {
      throw ArgumentError('Session token is empty.');
    }

    if (normalizedEmail.isEmpty) {
      throw ArgumentError('Session email is empty.');
    }

    if (customerId.trim().isEmpty) {
      throw ArgumentError('Customer ID is empty.');
    }

    _log('Saving legacy/custom-token session.');
    _log('Login type: $loginType');

    try {
      await _secureStorage.write(
        key: _accessTokenKey,
        value: token,
      );

      await _writeOptionalSecureValue(
        key: _idTokenKey,
        value: idToken,
      );

      await _writeOptionalSecureValue(
        key: _refreshTokenKey,
        value: refreshToken,
      );

      await _writeOptionalSecureValue(
        key: _tokenExpiryKey,
        value: accessTokenExpiresAt?.toIso8601String(),
      );

      final session = <String, dynamic>{
        'email': normalizedEmail,
        'customerId': customerId,
        'firebaseUid': null,
        'loginType': loginType,
        'phone': phone,
        'isProStylist': false,
        'proStylistStatus': 'unknown',
        'isLoggedIn': true,
        'createdAt': DateTime.now().toIso8601String(),
      };

      await _writeSessionMetadata(session);

      _log('Custom-token session saved successfully.');
    } catch (error, stackTrace) {
      _log('Failed to save custom-token session: $error');
      debugPrintStack(stackTrace: stackTrace);

      await clearSession();
      rethrow;
    }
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
    final session = _storage.read(_sessionKey);

    if (session is Map) {
      return Map<String, dynamic>.from(session);
    }

    return null;
  }

  static String? getCustomerId() {
    return _storage.read('customerId')?.toString();
  }

  static String? getFirebaseUid() {
    return _storage.read('firebaseUid')?.toString();
  }

  static String? getUserEmail() {
    return _storage.read('userEmail')?.toString();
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

    if (value == null || value.trim().isEmpty) {
      return null;
    }

    return DateTime.tryParse(value);
  }

  static Future<void> logout() async {
    _log('Local logout requested.');
    await clearSession();
  }

  static Future<void> clearSession() async {
    _log('Clearing local session.');

    await _storage.remove(_sessionKey);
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

    _log('Local session and stored credentials cleared.');
  }
}
