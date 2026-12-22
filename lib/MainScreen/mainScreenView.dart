  import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/utility/Responsive.dart';
import 'mainScreenMobileView/mainScreenMobileView.dart';
import 'mainscreenController.dart';

class MainScreenView extends GetView<MainScreenController> {
  const MainScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    return Responsive(
      mobile: MainScreenMobileView(),
      tablet: MainScreenMobileView(),
      desktop: MainScreenMobileView(),
    );
  }
}