import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/bindings_interface.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:groot/MainScreen/Fragment/Graph/GraphController.dart';
class GraphBinding extends Bindings{
  @override
  void dependencies() {
    Get.put<GraphController>(GraphController());
  }
}