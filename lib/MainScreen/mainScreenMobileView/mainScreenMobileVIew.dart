import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../Custom/drawerWidget.dart';
import '../../utility/ColorCode.dart';
import '../mainscreenController.dart';

class MainScreenMobileView extends GetView<MainScreenController> {
  const MainScreenMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    final MainScreenController ctrl = Get.isRegistered<MainScreenController>()
        ? controller
        : Get.put(MainScreenController());

    final GlobalKey<ScaffoldState> localScaffoldKey =
    GlobalKey<ScaffoldState>();
    ctrl.scaffoldKey = localScaffoldKey;

    return Scaffold(
      key: localScaffoldKey,
      backgroundColor: ColorCode.backgroundColor,
      drawerEdgeDragWidth: 20,
      drawer: GetBuilder<MainScreenController>(
        id: 'drawer',
        builder: (c) {
          return DrawerWidget(
            currentPosition: c.selectedMenuTabIndex,
            onClick: (selectedIndex) async {
              if (c.isDrawerClosing) return;
              c.isDrawerClosing = true;
              try {
                localScaffoldKey.currentState?.closeDrawer();
                await Future.delayed(const Duration(milliseconds: 8));
                if (selectedIndex == 10) {
                   c.logout();
                } else {
                  c.changeMenuTab(selectedIndex);
                }
              } finally {
                c.isDrawerClosing = false;
              }
            },
          );
        },
      ),
      body: GetBuilder<MainScreenController>(
        id: 'tab',
        builder: (c) {
          return IndexedStack(
            index: c.selectedMenuTabIndex,
            children: List.generate(
              10,
                  (i) => c.visitedTabs.contains(i)
                  ? c.getTabScreen(i)
                  : const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}