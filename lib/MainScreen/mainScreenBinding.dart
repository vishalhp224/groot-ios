import 'package:get/get.dart';
import 'package:groot/MainScreen/Fragment/AboutUs/AboutUsController.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/CreateGoalController.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import 'package:groot/MainScreen/Fragment/Graph/GraphController.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardController.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/CategoryController.dart';
import 'package:groot/MainScreen/Fragment/PrivacyPolicy/PrivacyPolicyController.dart';
import 'package:groot/MainScreen/Fragment/Setting/SettingController.dart';
import 'package:groot/MainScreen/Fragment/ShareApp/ShareAppController.dart';
import 'package:groot/MainScreen/Fragment/TermsCondition/TermsConditionControlle.dart';
import 'mainscreenController.dart';



class MainScreenBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<MainScreenController>(MainScreenController());
    Get.put<HomeController>(HomeController());
    Get.put<ManageCardController>(ManageCardController());
    Get.put<CategoriesController>(CategoriesController());
    Get.put<CreateGoalController  >(CreateGoalController());
    Get.put<GraphController>(GraphController());
    Get.put<SettingsController>(SettingsController());
    Get.put<AboutUsController>(AboutUsController());
    Get.put<ShareAppController>(ShareAppController());
    Get.put<PrivacyPolicyController>(PrivacyPolicyController());
    Get.put<TermsAndConditionsController>(TermsAndConditionsController());

  }
}
