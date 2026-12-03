import 'package:get/get.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mycourses/controller/mycoursecontroller.dart';
import 'package:maliaextention/apps/module/ProfileScreen/profile/controller/profilecontroller.dart';

class Mycoursebinding extends Bindings {
  @override
  void dependencies() {
    Get.put<Mycoursecontroller>(
      Mycoursecontroller(),
    );
  }
}
