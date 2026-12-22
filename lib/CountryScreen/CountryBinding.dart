
import 'package:get/get.dart';
import 'package:groot/CountryScreen/CountryController.dart';


class CountryBinding extends Bindings{
  @override
  void dependencies() {
    Get.put<CountrySelectController>(CountrySelectController());
  }
}
