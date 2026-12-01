
import 'dart:async';

import 'package:get/get.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class Nointernetcontroller extends GetxController {
  final RxBool isOffline = false.obs;
  final RxBool isChecking = false.obs;

  StreamSubscription<InternetStatus>? _subscription;

  @override
  void onInit() {
    super.onInit();

    // Start monitoring immediately.
    _startInternetListener();

    // Check initial internet status separately.
    _initialInternetCheck();
  }

  void _startInternetListener() {
    _subscription =
        InternetConnection().onStatusChange.listen(
              (InternetStatus status) {
            isOffline.value =
                status == InternetStatus.disconnected;
          },
          onError: (_) {
            isOffline.value = true;
          },
        );
  }

  Future<void> _initialInternetCheck() async {
    try {
      final connected =
      await InternetConnection()
          .hasInternetAccess
          .timeout(const Duration(seconds: 2));

      isOffline.value = !connected;
    } on TimeoutException {
      isOffline.value = true;
    } catch (_) {
      isOffline.value = true;
    }
  }

  Future<void> checkInternetConnection() async {
    if (isChecking.value) return;

    isChecking.value = true;

    try {
      final connected =
      await InternetConnection()
          .hasInternetAccess
          .timeout(const Duration(seconds: 3));

      isOffline.value = !connected;
    } on TimeoutException {
      isOffline.value = true;
    } catch (_) {
      isOffline.value = true;
    } finally {
      isChecking.value = false;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
