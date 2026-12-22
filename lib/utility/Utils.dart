
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'ColorCode.dart';
import 'RouteInfo.dart';

class Utils {
  static final TextEditingController remarkController =
  TextEditingController();

  // Format date: dd-MM-yyyy
  static String dateFormat(DateTime date) {
    return DateFormat('dd-MM-yyyy').format(date);
  }

  // Format date and time
  static String dateandtimeFormat(String date) {
    final DateTime dateTime = DateFormat('yyyy-MM-dd HH:mm').parse(date);
    return DateFormat('yyyy-MM-dd hh:mm a').format(dateTime);
  }

  // Get month name
  static String getMonthName(int month) {
    if (month < 1 || month > 12) return '';
    return DateFormat('MMMM').format(DateTime(2000, month));
  }

  // Show a toast/snackbar.
  // Use Utils.showToast('Message', context)
  // or Utils.showToast('Message')
  static Future<void> showToast(
      String msg, [
        BuildContext? context,
        bool? isError,
      ]) async
  {
    // 1. Smart styling detection based on message content
    final lower = msg.toLowerCase();
    final bool isDelete = lower.contains('delete') || lower.contains('remove');
    final bool isFailure = isError == true ||
        lower.contains('error') ||
        lower.contains('failed') ||
        lower.contains('fail') ||
        lower.contains('wrong');
    final bool isSuccess = isError == false ||
        lower.contains('success') ||
        lower.contains('done') ||
        lower.contains('saved') ||
        lower.contains('created') ||
        lower.contains('added');

    Color accentColor = ColorCode.greenColor;
    IconData iconData = Icons.check_circle_rounded;
    String title = 'Success';

    if (isDelete) {
      accentColor = ColorCode.redColor;
      iconData = Icons.delete_outline_rounded;
      title = 'Deleted';
    } else if (isFailure) {
      accentColor = ColorCode.redColor;
      iconData = Icons.error_outline_rounded;
      title = 'Alert';
    } else if (isSuccess) {
      accentColor = ColorCode.greenColor;
      iconData = Icons.check_circle_rounded;
      title = 'Success';
    } else {
      accentColor = ColorCode.blue;
      iconData = Icons.info_outline_rounded;
      title = 'Notice';
    }

    // 2. High-end modern toast widget
    final Widget toastWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ColorCode.darkNavyColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon Badge with soft glow background
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              iconData,
              color: accentColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Title & Message Text
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  msg,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // 3. Show via ScaffoldMessenger if context is valid, otherwise use GetX
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          elevation: 0,
          backgroundColor: Colors.transparent,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          padding: EdgeInsets.zero,
          duration: const Duration(seconds: 2),
          content: toastWidget,
        ),
      );
    } else {
      Get.closeCurrentSnackbar();
      Get.rawSnackbar(
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        borderRadius: 14,
        backgroundColor: Colors.transparent,
        barBlur: 0,
        padding: EdgeInsets.zero,
        duration: const Duration(seconds: 2),
        messageText: toastWidget,
      );
    }
  }

  static void showCustomToast(
      String message,
      BuildContext context,
      ) {
    showToast(message, context);
  }

  static String dateRangeCalculator(int deductingHours) {
    final DateTime currentDateTime = DateTime.now();
    final DateTime previousDateTime = currentDateTime.subtract(
      Duration(hours: deductingHours),
    );

    final DateFormat formatter = DateFormat('yyyy-MM-dd HH:mm:ss');

    return '${formatter.format(currentDateTime)},'
        '${formatter.format(previousDateTime)}';
  }

  // Check internet connection
  static Future<bool> checkInternet() async {
    try {
      final List<InternetAddress> result =
      await InternetAddress.lookup('google.com');

      return result.isNotEmpty &&
          result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    }
  }


  // get a platform
  static String get currentPlatform {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return 'fuchsia';
    }
  }


  static Color getColor(Object color) {
    if (color is Color) {
      return color;
    }

    if (color is String) {
      String hexColor = color
          .replaceAll('#', '')
          .replaceAll('0x', '');

      if (hexColor.length == 6) {
        hexColor = 'FF$hexColor';
      }

      return Color(int.parse(hexColor, radix: 16));
    }

    return ColorCode.blackColor;
  }

  // Header text style
  static TextStyle headerStyle() {
    return TextStyle(
      color: ColorCode.whiteColor,
      decoration: TextDecoration.none,
      fontSize: 25.sp,
      fontFamily: 'Gilroy_bold',
    );
  }

  // Header text style with custom color
  static TextStyle headersignin(String color) {
    return TextStyle(
      color: getColor(color),
      decoration: TextDecoration.none,
      fontSize: 25.sp,
      fontFamily: 'Gilroy_bold',
    );
  }

  // Subheader text style
  static TextStyle subheader(String color) {
    return TextStyle(
      color: getColor(color),
      decoration: TextDecoration.none,
      fontSize: 15.sp,
      fontFamily: 'Gilroy_medium',
    );
  }

  // Bold subheader text style
  static TextStyle subheaderwithbold(String color) {
    return TextStyle(
      color: getColor(color),
      decoration: TextDecoration.none,
      fontSize: 15.sp,
      fontFamily: 'Gilroy_semi_bold',
    );
  }

  // Text field heading
  static Container textFieldheader(String title) {
    return Container(
      padding: EdgeInsets.only(left: 5.w),
      child: Text(
        title,
        style: TextStyle(
          color: ColorCode.textGrey,
          decoration: TextDecoration.none,
          fontSize: 15.sp,
          fontFamily: 'Gilroy_bold',
        ),
      ),
    );
  }

  // Clickable text
  static Material textWithclick(String text, String color) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {},
        child: Text(
          text,
          style: TextStyle(
            color: getColor(color),
            decoration: TextDecoration.none,
            fontSize: 15.sp,
            fontFamily: 'Gilroy_semi_bold',
          ),
        ),
      ),
    );
  }

  // App bar with drawer button
  static PreferredSize customAppBar(
      String title,
      GlobalKey<ScaffoldState> scaffoldKey,
      )
  {
    return PreferredSize(
      preferredSize: Size.fromHeight(kToolbarHeight + 10.h),
      child: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          title,
          style: TextStyle(
            color: ColorCode.whiteColor,
            fontSize: 19.sp,
            fontFamily: 'Gilroy_semi_bold',
          ),
        ),
        leading: Builder(
          builder: (context) {
            return IconButton(
              onPressed: () {
                scaffoldKey.currentState?.openDrawer();
              },
              icon: Icon(
                Icons.menu,
                color: ColorCode.whiteColor,
                size: 28.sp,
              ),
            );
          },
        ),
      ),
    );
  }

  // Close drawer
  static void drawerMenuClose(
      GlobalKey<ScaffoldState> scaffoldKey,
      ) {
    scaffoldKey.currentState?.closeDrawer();
  }

  // App bar with back button
  static AppBar customAppBarWithBack(
      String title,
      String subtitle,
      ) {
    return AppBar(
      centerTitle: true,
      backgroundColor: ColorCode.blue,
      leading: IconButton(
        onPressed: () {
          Get.back();
        },
        icon: const Icon(
          Icons.arrow_back_ios_new,
          size: 22,
          color: Colors.white,
        ),
      ),
      title: subtitle.isNotEmpty
          ? Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: ColorCode.whiteColor,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              fontFamily: 'Gilroy_semi_bold',
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            subtitle,
            style: TextStyle(
              color: ColorCode.whiteColor,
              fontSize: 11.sp,
              fontFamily: 'Gilroy_medium',
            ),
          ),
        ],
      )
          : Text(
        title,
        style: TextStyle(
          color: ColorCode.whiteColor,
          fontSize: 19.sp,
          fontWeight: FontWeight.bold,
          fontFamily: 'Gilroy_semi_bold',
        ),
      ),
    );
  }



  // No internet bottom sheet
  static void noInternetBottomsheet() {
    Get.bottomSheet(
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: ColorCode.darkNavyColor,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20.r),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 45.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: ColorCode.textGrey,
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            SizedBox(height: 20.h),
            Icon(
              Icons.wifi_off_rounded,
              size: 55.sp,
              color: ColorCode.redColor,
            ),
            SizedBox(height: 12.h),
            Text(
              'No Internet',
              style: TextStyle(
                color: ColorCode.whiteColor,
                fontSize: 20.sp,
                fontFamily: 'Gilroy_bold',
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Check your network connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ColorCode.textGrey,
                fontSize: 14.sp,
                fontFamily: 'Gilroy_medium',
              ),
            ),
            SizedBox(height: 20.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorCode.redColor,
                  foregroundColor: ColorCode.whiteColor,
                ),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
      isDismissible: false,
      isScrollControlled: true,
      enableDrag: true,
    );
  }

  // Logout confirmation bottom sheet
  static void logoutBottomsheet() {
    Get.bottomSheet(
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: ColorCode.darkNavyColor,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20.r),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 45.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: ColorCode.textGrey,
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            SizedBox(height: 20.h),
            Icon(
              Icons.logout_rounded,
              size: 45.sp,
              color: ColorCode.redColor,
            ),
            SizedBox(height: 12.h),
            Text(
              'lbl_logout'.tr,
              style: TextStyle(
                color: ColorCode.whiteColor,
                fontSize: 20.sp,
                fontFamily: 'Gilroy_bold',
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              'msg_logout_msg'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ColorCode.textGrey,
                fontSize: 15.sp,
                fontFamily: 'Gilroy_medium',
              ),
            ),
            SizedBox(height: 20.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(),
                    child: Text('lbl_cancel'.tr),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Get.back();
                      Get.offAllNamed(RouteInfo.login);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorCode.redColor,
                      foregroundColor: ColorCode.whiteColor,
                    ),
                    child: Text('lbl_logout'.tr),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      isDismissible: false,
      isScrollControlled: true,
      enableDrag: true,
    );
  }
}
