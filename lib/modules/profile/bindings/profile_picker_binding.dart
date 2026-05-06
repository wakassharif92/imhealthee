import 'package:get/get.dart';

import '../controllers/profile_picker_controller.dart';

class ProfilePickerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProfilePickerController>(() => ProfilePickerController());
  }
}
