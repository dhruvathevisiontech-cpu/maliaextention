import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class Nointernetcontroller extends GetxController {
  final RxBool isOffline = false.obs;
  final RxBool isChecking = false.obs;

  final InternetConnection _internetConnection = InternetConnection();

  StreamSubscription<InternetStatus>? _subscription;
  Timer? _offlineConfirmationTimer;

  static const Duration _offlineConfirmationDelay = Duration(seconds: 2);

  @override
  void onInit() {
    super.onInit();

    debugPrint('[INTERNET] Controller initialized.');
    debugPrint('[INTERNET] Initial offline state: ${isOffline.value}');

    _startInternetListener();
    _initialInternetCheck();
  }

  void _startInternetListener() {
    debugPrint('[INTERNET] Starting connectivity listener.');

    _subscription = _internetConnection.onStatusChange.listen(
      (InternetStatus status) {
        debugPrint('[INTERNET] Connectivity status: $status');

        if (status == InternetStatus.connected) {
          _offlineConfirmationTimer?.cancel();
          _offlineConfirmationTimer = null;

          if (isOffline.value) {
            debugPrint('[INTERNET] Internet restored. Hiding offline screen.');
          }

          isOffline.value = false;
        } else {
          _scheduleOfflineConfirmation();
        }
      },
      onError: (error) {
        debugPrint('[INTERNET] Listener error: $error');

        // Do not mark the app offline because of a checker error.
        // Wait for a valid connectivity result.
      },
    );
  }

  void _scheduleOfflineConfirmation() {
    if (_offlineConfirmationTimer?.isActive == true) {
      return;
    }

    debugPrint('[INTERNET] Disconnection detected. Waiting for verification.');

    _offlineConfirmationTimer = Timer(_offlineConfirmationDelay, () async {
      try {
        debugPrint(
          '[INTERNET] Verifying connection before showing offline screen.',
        );

        final connected = await _internetConnection.hasInternetAccess.timeout(
          const Duration(seconds: 5),
        );

        debugPrint('[INTERNET] Final verification result: $connected');

        if (connected) {
          isOffline.value = false;
          debugPrint(
            '[INTERNET] Internet available. Offline screen not needed.',
          );
        } else {
          isOffline.value = true;
          debugPrint(
            '[INTERNET] No internet confirmed. Showing offline screen.',
          );
        }
      } on TimeoutException {
        debugPrint('[INTERNET] Verification timed out. Keeping current state.');
      } catch (error) {
        debugPrint('[INTERNET] Verification error: $error');
      } finally {
        _offlineConfirmationTimer = null;
      }
    });
  }

  Future<void> _initialInternetCheck() async {
    debugPrint('[INTERNET] Running initial internet check.');

    try {
      final connected = await _internetConnection.hasInternetAccess.timeout(
        const Duration(seconds: 5),
      );

      debugPrint('[INTERNET] Initial check result: $connected');

      if (connected) {
        _offlineConfirmationTimer?.cancel();
        _offlineConfirmationTimer = null;
        isOffline.value = false;
      } else {
        _scheduleOfflineConfirmation();
      }
    } on TimeoutException {
      debugPrint('[INTERNET] Initial check timed out. Keeping current state.');
    } catch (error) {
      debugPrint('[INTERNET] Initial check error: $error');
    }
  }

  Future<void> checkInternetConnection() async {
    if (isChecking.value) {
      debugPrint('[INTERNET] Check already running.');
      return;
    }

    isChecking.value = true;

    debugPrint('[INTERNET] Manual internet check started.');

    try {
      final connected = await _internetConnection.hasInternetAccess.timeout(
        const Duration(seconds: 5),
      );

      debugPrint('[INTERNET] Manual check result: $connected');

      if (connected) {
        _offlineConfirmationTimer?.cancel();
        _offlineConfirmationTimer = null;
        isOffline.value = false;

        debugPrint('[INTERNET] Connection verified successfully.');
      } else {
        _scheduleOfflineConfirmation();
      }
    } on TimeoutException {
      debugPrint('[INTERNET] Manual check timed out. Keeping current state.');
    } catch (error) {
      debugPrint('[INTERNET] Manual check error: $error');
    } finally {
      isChecking.value = false;
    }
  }

  @override
  void onClose() {
    debugPrint('[INTERNET] Disposing connectivity listener.');

    _offlineConfirmationTimer?.cancel();
    _subscription?.cancel();

    super.onClose();
  }
}
