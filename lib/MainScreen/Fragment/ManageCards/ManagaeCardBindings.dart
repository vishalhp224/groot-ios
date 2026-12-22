import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/bindings_interface.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardController.dart';



class ManageCardBinding extends Bindings{
  @override
  void dependencies() {
    Get.put<ManageCardController>(ManageCardController());
  }
}