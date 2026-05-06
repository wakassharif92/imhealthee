import 'package:get/get.dart';
import 'package:imhealthee/modules/steps/controllers/steps_controller.dart';

class StepsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<StepsController>(() => StepsController());
  }
}
