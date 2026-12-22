import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/utility/ColorCode.dart';
import '../../SplashController.dart';

class SplashMobileView extends GetView<SplashController> {
  const SplashMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    final _ = controller;

    final double logoSize = MediaQuery.sizeOf(context).width * 0.85;
    final int cachePx =
    (logoSize * MediaQuery.devicePixelRatioOf(context)).round();

    return Scaffold(
      backgroundColor: ColorCode.black,
      body: SafeArea(
        child: Center(
          child: Image.asset(
            'Assets/logo.webp',
            width: logoSize,
            height: logoSize,
            cacheWidth: cachePx > 0 ? cachePx : null,
            gaplessPlayback: true,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}