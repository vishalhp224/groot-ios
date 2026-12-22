import 'package:get/get.dart';
import 'package:groot/ForgotPassword/ForgotController.dart';


class ForgotPassBinding extends Bindings{
  @override
  void dependencies() {
    Get.put<ForgotController>(ForgotController());
  }
}
