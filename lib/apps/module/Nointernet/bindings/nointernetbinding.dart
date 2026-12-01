import 'package:get/get.dart';
import 'package:maliaextention/apps/module/Nointernet/controller/nointernetcontroller.dart';

class Nointernetbinding extends Bindings {
  @override
  void dependencies() {
    Get.put<Nointernetcontroller>(
      Nointernetcontroller(),
    );
  }
}
