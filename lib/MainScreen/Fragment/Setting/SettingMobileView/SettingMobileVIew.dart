import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/MainScreen/Fragment/Setting/SettingController.dart';
import 'package:groot/utility/ColorCode.dart';

class SettingMobileView extends StatelessWidget {
  const SettingMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(SettingsController());
    return Scaffold(
      appBar: const CommonAppBar(
        title: 'Settings',
        centerTitle: true,
        showDrawer: true,
      ),
      backgroundColor: ColorCode.backgroundColor,
      body: SafeArea(
        top: false,
        bottom: false,
        child: GetBuilder<SettingsController>(
          builder: (ctrl) {
            return ListView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              children: [
                // ── Account Section ──────────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(left: 6.w, bottom: 8.h),
                  child: Text(
                    'ACCOUNT',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () {
                          ctrl.openEditNameDialog(context);
                        },
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(16.r),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 14.h,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40.w,
                                height: 40.w,
                                decoration: const BoxDecoration(
                                  color: ColorCode.circleButtonBackground,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.person_outline_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              SizedBox(width: 14.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'User Name',
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontSize: 12.sp,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      ctrl.userName.isNotEmpty
                                          ? ctrl.userName
                                          : 'Tap to enter name',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.5.sp,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.all(7.w),
                                decoration: BoxDecoration(
                                  color: ColorCode.primaryColor.withValues(
                                    alpha: 0.16,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.edit_outlined,
                                  color: ColorCode.primaryColor,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(
                        color: ColorCode.white14Color,
                        height: 1,
                        thickness: 1,
                        indent: 70,
                        endIndent: 16,
                      ),
                      // Email Address
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 14.h,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: const BoxDecoration(
                                color: ColorCode.circleButtonBackground,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.email_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Email Address',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    ctrl.userEmail,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9.w,
                                vertical: 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    color: Colors.white54,
                                    size: 13.sp,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    'Current',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(
                        color: ColorCode.white14Color,
                        height: 1,
                        thickness: 1,
                        indent: 70,
                        endIndent: 16,
                      ),
                      // Change Password
                      InkWell(
                        onTap: () => ctrl.openChangePasswordDialog(context),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(16.r),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 14.h,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40.w,
                                height: 40.w,
                                decoration: const BoxDecoration(
                                  color: ColorCode.circleButtonBackground,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.lock_reset_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              SizedBox(width: 14.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Change Password',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.5.sp,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      'Reset via email OTP verification',
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontSize: 12.sp,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white54,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 22.h),

                // ── Card Section ─────────────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(left: 6.w, bottom: 8.h),
                  child: Text(
                    'PREFERENCES',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16.r),
                    clipBehavior: Clip.antiAlias,
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                      ),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 4.h,
                        ),
                        leading: Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: const BoxDecoration(
                            color: ColorCode.circleButtonBackground,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.credit_card_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          'Card Setting',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.5.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          'Card limits and configuration',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12.sp,
                          ),
                        ),
                        iconColor: Colors.white,
                        collapsedIconColor: Colors.white54,
                        childrenPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
                        children: [
                          InkWell(
                            onTap: () => ctrl.openMaxCardLimitDialog(context),
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 12.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(8.w),
                                    decoration: BoxDecoration(
                                      color: ColorCode.primaryColor.withValues(
                                        alpha: 0.16,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.layers_outlined,
                                      color: ColorCode.pinkColor,
                                      size: 18,
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Max card create limit',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14.5.sp,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        SizedBox(height: 2.h),
                                        Text(
                                          'Current limit: ${ctrl.maxCardLimit} cards',
                                          style: TextStyle(
                                            color: Colors.white54,
                                            fontSize: 12.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white54,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 22.h),

                // ── Notifications Section ────────────────────────────────
                Padding(
                  padding: EdgeInsets.only(left: 6.w, bottom: 8.h),
                  child: Text(
                    'NOTIFICATIONS',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Primary Notification
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: const BoxDecoration(
                                color: ColorCode.circleButtonBackground,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Notification',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5.sp,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    'Receive app alerts & updates',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: ctrl.isNotificationEnabled,
                              onChanged: ctrl.toggleNotification,
                              activeThumbColor: Colors.white,
                              activeTrackColor: ColorCode.primaryColor,
                              inactiveThumbColor: Colors.white70,
                              inactiveTrackColor:
                              ColorCode.circleButtonBackground,
                            ),
                          ],
                        ),
                      ),
                      const Divider(
                        color: ColorCode.white14Color,
                        height: 1,
                        thickness: 1,
                        indent: 70,
                        endIndent: 16,
                      ),
                      // Secondary Notification
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: const BoxDecoration(
                                color: ColorCode.circleButtonBackground,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.notifications_active_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Secondary Notification',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5.sp,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    'Additional reminder alerts',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: ctrl.isSecondaryNotificationEnabled,
                              onChanged: ctrl.toggleSecondaryNotification,
                              activeThumbColor: Colors.white,
                              activeTrackColor: ColorCode.primaryColor,
                              inactiveThumbColor: Colors.white70,
                              inactiveTrackColor:
                              ColorCode.circleButtonBackground,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24.h),
              ],
            );
          },
        ),
      ),
    );
  }
}