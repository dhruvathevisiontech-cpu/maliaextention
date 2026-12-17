
import 'dart:async';

import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:maliaextention/apps/model/webinarmodel.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';

class Livewebinardetailscontroller extends GetxController {
  final Webinar webinar;

  Livewebinardetailscontroller({
    required this.webinar,
  });

  // Loading and error states
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  // Webinar details
  final Rxn<WebinarDetails> webinarDetails =
  Rxn<WebinarDetails>();

  // Countdown values
  final RxInt countdownDays = 0.obs;
  final RxInt countdownHours = 0.obs;
  final RxInt countdownMinutes = 0.obs;

  Timer? _countdownTimer;

  @override
  void onInit() {
    super.onInit();
    fetchWebinarDetails();
  }

  Future<void> fetchWebinarDetails() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final page =
      await ShopifyCollectionService.getWebinarDetailsPage(
        webinar.registrationUrl,
      );

      if (page == null) {
        errorMessage.value = 'Webinar details are unavailable.';
        return;
      }

      final html = page['body']?.toString() ?? '';

      if (html.isEmpty) {
        errorMessage.value = 'No webinar content was found.';
        return;
      }

      debugPrint('WEBINAR DETAILS TITLE: ${page['title']}');
      debugPrint('WEBINAR HTML LENGTH: ${html.length}');

      final parsedDetails =
      WebinarDetails.fromShopifyHtml(html);

      webinarDetails.value = parsedDetails;

      // Start countdown after webinar details are loaded.
      startCountdown(parsedDetails.eventDateTimeUtc);
    } catch (e, stackTrace) {
      debugPrint('WEBINAR DETAILS ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      errorMessage.value =
      'Unable to load webinar details. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  // Countdown timer
  void startCountdown(DateTime? eventDateTimeUtc) {
    _countdownTimer?.cancel();

    if (eventDateTimeUtc == null) {
      countdownDays.value = 0;
      countdownHours.value = 0;
      countdownMinutes.value = 0;
      return;
    }

    void updateCountdown() {
      final difference =
      eventDateTimeUtc.toLocal().difference(DateTime.now());

      if (difference.isNegative || difference.inSeconds == 0) {
        countdownDays.value = 0;
        countdownHours.value = 0;
        countdownMinutes.value = 0;

        _countdownTimer?.cancel();
        return;
      }

      countdownDays.value = difference.inDays;
      countdownHours.value = difference.inHours % 24;
      countdownMinutes.value = difference.inMinutes % 60;
    }

    updateCountdown();

    _countdownTimer = Timer.periodic(
      const Duration(minutes: 1),
          (_) => updateCountdown(),
    );
  }

  @override
  void onClose() {
    _countdownTimer?.cancel();
    super.onClose();
  }
}
