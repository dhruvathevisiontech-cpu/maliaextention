import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/routes/app_pages.dart';

class Onboardingcontroller extends GetxController {
  RxInt selectedButton = 0.obs;
  void selectButton(int index) {
    selectedButton.value = index;
  }
  final RxBool isGuestLoading = false.obs;

  void continueAsGuest() {
    if (isGuestLoading.value) return;
    isGuestLoading.value = true;
    HapticFeedback.lightImpact();
    Future.delayed(const Duration(milliseconds: 500), () {
      Get.offAllNamed(Routes.BOTTOMNAV);
    });
  }
  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
  }
}