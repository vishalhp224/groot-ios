import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/GoogleAuth/GoogleAuthService.dart';
import 'package:groot/MainScreen/Fragment/AboutUs/AboutusMobileView/AboutusMobileView.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/CreateGoalMobileView/CreateGoalMobileVIew.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeMobileView/HomeMobileVIew.dart';
import 'package:groot/MainScreen/Fragment/Graph/GraphMobileView/GraphMobileView.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardController.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardMobileVIew/ManageCardMobileView.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/CategoryMobileVIew/CategoryMobileView.dart';
import 'package:groot/MainScreen/Fragment/PrivacyPolicy/PrivacyPolicyMobileVIew/PrivacyPolicyMobileVIew.dart';
import 'package:groot/MainScreen/Fragment/ShareApp/ShareAppMobileView/ShareAppMobileVIew.dart';
import 'package:groot/MainScreen/Fragment/TermsCondition/TermConditionMobileView/TermConditionMobileVIew.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utility/Utils.dart';
import 'Fragment/Setting/SettingMobileView/SettingMobileVIew.dart';

class MainScreenController extends GetxController {
  int selectedMenuTabIndex = 0;
  int currentIndex = 0;
  var scaffoldKey = GlobalKey<ScaffoldState>();
  bool isDrawerOpened = false;
  bool isDrawerClosing = false;

  /*
  void changeMenuTab(int index) {
    if (index >= 0 && index < screenList.length) {
      selectedMenuTabIndex = index;
      update();
    }
  }
*/
  @override
  void onInit() {
    super.onInit();
    // Handles opening a specific tab when the app starts from a terminated state
    if (Get.arguments is Map && Get.arguments['tabIndex'] != null) {
      currentIndex = Get.arguments['tabIndex'] as int;
    }
  }
  void changeTab(int index) {
    currentIndex = index;
    update(); // Rebuilds GetBuilder widgets
  }

  final Set<int> visitedTabs = {0};
  final Map<int, Widget> _cachedTabs = {};
  static const int _tabCount = 10;

  void changeMenuTab(int index) {
    if (index >= 0 && index < _tabCount) {
      if (selectedMenuTabIndex == index) return;
      selectedMenuTabIndex = index;
      visitedTabs.add(index);
      update(['tab', 'drawer']);

      if (index == 0 && Get.isRegistered<HomeController>()) {
        final homeCtrl = Get.find<HomeController>();
        if (Get.isRegistered<ManageCardController>()) {
          final manageCtrl = Get.find<ManageCardController>();
          homeCtrl.syncFromManageCards(
            manageCtrl.balanceCards,
            pendingHideOverrides: manageCtrl.pendingHideOverridesSnapshot,
          );
        }
        unawaited(homeCtrl.refreshAllData());
      } else if (index == 1 && Get.isRegistered<ManageCardController>()) {
        final manageCtrl = Get.find<ManageCardController>();
        if (!manageCtrl.isLoading) {
          unawaited(manageCtrl.refreshCardsInBackground());
        }
      }
    }
  }

  Widget getTabScreen(int index) {
    return _cachedTabs.putIfAbsent(index, () {
      switch (index) {
        case 0:
          return HomeMobileView();
        case 1:
          return ManageCardMobileView();
        case 2:
          return CategoriesMobileView();
        case 3:
          return CreateGoalView();
        case 4:
          return GraphMobileView();
        case 5:
          return SettingMobileView();
        case 6:
          return AboutUsMobileView();
        case 7:
          return ShareAppMobileView();
        case 8:
          return PrivacyPolicyMobileView();
        case 9:
          return TermsAndConditionsMobileView();
        default:
          return const SizedBox.shrink();
      }
    });
  }


  void toggleDrawer() {
    if (isDrawerOpened) {
      scaffoldKey.currentState?.closeDrawer();
    } else {
      scaffoldKey.currentState?.openDrawer();
    }
    isDrawerOpened = !isDrawerOpened;
    update();
  }

  final List<Widget> screenList = [
    HomeMobileView(),
    ManageCardMobileView(),
    CategoriesMobileView(),
    CreateGoalView(),
    GraphMobileView(),
    SettingMobileView(),
    AboutUsMobileView(),
    ShareAppMobileView(),
    PrivacyPolicyMobileView(),
    TermsAndConditionsMobileView(),
  ];

  void logout() {
    Get.defaultDialog(
      title: "Logout",
      titleStyle: TextStyle(
        color: Utils.getColor(ColorCode.whiteColor),
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
      middleText: 'Are you sure you want to log out?',
      middleTextStyle: TextStyle(
        color: Utils.getColor(ColorCode.whiteColor),
        fontSize: 16,
      ),
      confirm: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Utils.getColor(ColorCode.headingText),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () async {
          Get.back();
          try {
            await GoogleAuthService.instance.signOut();
          } catch (e) {
            debugPrint('Google signOut skipped: $e');
          }
          NotificationService.stopListening();
          final Api api =
          Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
          try {
            await api.clearSessionAndGoToLogin();
          } catch (e) {
            debugPrint('api.clearSessionAndGoToLogin error: $e');
          }
          final box = GetStorage();
          await box.erase();
          await box.write('hasSeenOnboarding', true);

          try {
            final SharedPreferences prefs =
            await SharedPreferences.getInstance();
            await prefs.setBool('hasSeenOnboarding', true);
            await prefs.setBool('isLoggedIn', false);
            await prefs.remove('accessToken');
            await prefs.remove('token');
            await prefs.remove('refreshToken');
            await prefs.remove('tokenExpiryMs');
            await prefs.remove('uid');
            await prefs.remove('backendUserId');
          } catch (e) {
            debugPrint('SharedPreferences logout cleanup error: $e');
          }

          Get.offAllNamed(RouteInfo.login);
        },
        child: Text(
          "Yes",
          style: TextStyle(color: Utils.getColor(ColorCode.white)),
        ),
      ),
      cancel: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Utils.getColor(ColorCode.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: Utils.getColor(ColorCode.headingText),
              width: 2,
            ),
          ),
        ),
        onPressed: () {
          Get.back();
        },
        child: Text(
          "No",
          style: TextStyle(color: Utils.getColor(ColorCode.black)),
        ),
      ),
    );
  }
}