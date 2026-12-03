import 'package:get/get.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycoursesdetails/controller/mycoursesdetailscontroller.dart';

class Mycoursesdetailsbinding extends Bindings {
  @override
  void dependencies() {
    final courseId = Get.arguments as String;

    Get.put<Mycoursesdetailscontroller>(
      Mycoursesdetailscontroller(
        courseId: courseId,
      ),
    );
  }
}