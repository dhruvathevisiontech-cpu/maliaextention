
import 'package:get/get.dart';
import 'package:maliaextention/apps/model/onlineeducationmodel.dart';
import 'package:maliaextention/apps/module/shopify_collection_service.dart';

class Onlinetrainingcontroller extends GetxController {
  final RxList<OnlineEducationCourse> courses =
      <OnlineEducationCourse>[].obs;

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchOnlineEducationCourses();
  }

  Future<void> fetchOnlineEducationCourses() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final products =
      await ShopifyCollectionService.getOnlineEducationCourses();

      courses.assignAll(
        products.map(
              (product) => OnlineEducationCourse.fromJson(product),
        ),
      );

      print('======================================');
      print('[ONLINE EDUCATION] Courses loaded: ${courses.length}');


      for (final course in courses) {
        print('[ONLINE EDUCATION] ${course.title}');
        print('========== PRODUCT ==========');
        print('TITLE: ${course.title}');
        print('HANDLE: ${course.handle}');
        print('IMAGE: ${course.imageUrl}');
        print('PRODUCT URL: ${course.productUrl}');

        print('========== COURSE METAOBJECT ==========');
        print('METAOBJECT ID: ${course.courseMetaobjectId}');
        print('METAOBJECT HANDLE: ${course.courseMetaobjectHandle}');
        print('METAOBJECT TYPE: ${course.courseMetaobjectType}');

        print('========== COURSE FIELDS ==========');

        course.courseFields.forEach((key, data) {
          print('FIELD KEY: $key');
          print('VALUE: ${data['value']}');
          print('IMAGE URL: ${data['imageUrl']}');
        });
      }


      print('======================================');
    } catch (e) {
      errorMessage.value = 'Unable to load courses. Please try again.';
      print('[ONLINE EDUCATION] Error: $e');
    } finally {
      isLoading.value = false;
    }
  }
}
