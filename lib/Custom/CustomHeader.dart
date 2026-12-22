import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../utility/ColorCode.dart'; // adjust path if needed
import '../MainScreen/mainscreenController.dart'; // adjust path if needed

class CommonHeader extends StatelessWidget {
  final String title;
  final Widget? titleWidget;
  final Widget? trailing;
  final Color? backgroundColor;
  final bool hasBottomRadius;
  final bool centerTitle;

  const CommonHeader({
    super.key,
    required this.title,
    this.titleWidget,
    this.trailing,
    this.backgroundColor,
    this.hasBottomRadius = true,
    this.centerTitle = true,
  });

  static const String _logoAsset = 'Assets/logo.webp';

  void _onMenuTap(BuildContext context) {
    if (Get.isRegistered<MainScreenController>()) {
      Get.find<MainScreenController>()
          .scaffoldKey
          .currentState
          ?.openDrawer();
    } else if (Navigator.of(context).canPop()) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? ColorCode.circleButtonBackground,
        borderRadius: hasBottomRadius
            ? BorderRadius.only(
          bottomLeft: Radius.circular(20.r),
          bottomRight: Radius.circular(20.r),
        )
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 56.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Row(
            children: [
              Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _onMenuTap(context),
                  child: Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: ColorCode.whiteColor,
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        _logoAsset,
                        width: 40.w,
                        height: 40.w,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(width: 12.w),

              Expanded(
                child: titleWidget ??
                    Align(
                      alignment: centerTitle
                          ? Alignment.center
                          : Alignment.centerLeft,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                          color: Colors.white,
                        ),
                      ),
                    ),
              ),
              SizedBox(width: 12.w),
              SizedBox(
                width: 40.w,
                height: 40.w,
                child: trailing ?? const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}