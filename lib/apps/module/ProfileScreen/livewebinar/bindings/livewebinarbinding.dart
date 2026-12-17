import 'package:get/get.dart';
import 'package:maliaextention/apps/module/ProfileScreen/livewebinar/controller/livewebinarcontroller.dart';

class Livewebinarbinding extends Bindings {
  @override
  void dependencies() {
    Get.put<Livewebinarcontroller>(Livewebinarcontroller());
  }
}
