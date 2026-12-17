
import 'package:get/get.dart';
import 'package:maliaextention/apps/model/webinarmodel.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';

class Livewebinarcontroller extends GetxController {
  final RxList<Webinar> webinars = <Webinar>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchWebinars();
  }

  Future<void> fetchWebinars() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final page = await ShopifyCollectionService.getWebinarsPage();

      if (page == null) {
        webinars.clear();
        errorMessage.value = 'Webinars are currently unavailable.';
        return;
      }

      final html = page['body']?.toString() ?? '';
      final results = Webinar.fromShopifyHtml(html);

      webinars.assignAll(results);
    } catch (e) {
      errorMessage.value = 'Unable to load webinars. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }
}
