import 'package:get/get.dart';
import 'package:maliaextention/apps/module/EducationScreen/inpersondetails/controller/inpersondetailscontroller.dart';

class Inpersondetailsbinding extends Bindings {
  @override
  void dependencies() {
    Get.put<Inpersondetailscontroller>(Inpersondetailscontroller());
  }
}
