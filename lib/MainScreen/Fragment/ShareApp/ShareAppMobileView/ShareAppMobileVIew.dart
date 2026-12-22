import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/MainScreen/Fragment/ShareApp/ShareAppController.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';

class ShareAppMobileView extends GetView<ShareAppController> {
  const ShareAppMobileView({super.key});

  Widget _buildSocialIcon({
    required String assetPath,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        height: 40.h,
        width: 40.w,
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: assetPath.trim().isNotEmpty
            ? Image.asset(
          assetPath,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) =>
          const Icon(Icons.image_not_supported_outlined),
        )
            : const Icon(Icons.image_not_supported_outlined),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ShareAppController>(
      builder: (controller) {
        final String displayCode = controller.referralCode.isNotEmpty
            ? controller.referralCode
            : '...';
        final String displayLink = controller.inviteUrl;

        return Scaffold(
          appBar: const CommonAppBar(
            title: 'Life Time Earnings',
            centerTitle: true,
            showDrawer: true,
          ),
          backgroundColor: ColorCode.backgroundColor,
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 15.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: 10.h),
                        Center(
                          child: Image.asset(
                            'Assets/RefCartoon.webp',
                            width: 200.w,
                            fit: BoxFit.cover,
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          'Invite and Earn Money!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ColorCode.whiteColor,
                            fontSize: 23.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          'It\'s more fun when your friends join you.\nInvite your friends to the app now and get 100 points ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ColorCode.whiteColor.withValues(alpha: 0.9),
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Referral Code',
                              style: TextStyle(
                                color: ColorCode.whiteColor,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Container(
                              height: 50.h,
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              decoration: BoxDecoration(
                                color: ColorCode.darkBlueColor,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayCode,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: ColorCode.whiteColor,
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: controller.copyReferralCode,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12.w,
                                        vertical: 7.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.transparent,
                                        borderRadius:
                                        BorderRadius.circular(8.r),
                                      ),
                                      child: Icon(
                                        Icons.copy,
                                        size: 24.sp,
                                        color: ColorCode.whiteColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 10.h),
                            Text(
                              'Your Referral Link',
                              style: TextStyle(
                                color: ColorCode.whiteColor,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Container(
                              height: 50.h,
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              decoration: BoxDecoration(
                                color: ColorCode.darkBlueColor,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayLink,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: ColorCode.whiteColor
                                            .withValues(alpha: 0.9),
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: controller.copyReferralLink,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12.w,
                                        vertical: 7.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.transparent,
                                        borderRadius:
                                        BorderRadius.circular(8.r),
                                      ),
                                      child: Icon(
                                        Icons.copy,
                                        size: 24.sp,
                                        color: ColorCode.whiteColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 16.h),
                            Center(
                              child: Text(
                                'Share by',
                                style: TextStyle(
                                  color: ColorCode.whiteColor,
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            SizedBox(height: 15.h),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const NeverScrollableScrollPhysics(),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(width: 15.w),
                                  _buildSocialIcon(
                                    assetPath: 'Assets/communication.webp',
                                    onTap: () => controller.shareViaSMS(),
                                  ),
                                  SizedBox(width: 15.w),
                                  _buildSocialIcon(
                                    assetPath: 'Assets/whatsapp.webp',
                                    onTap: () => controller.shareToWhatsApp(),
                                  ),
                                  SizedBox(width: 15.w),
                                  _buildSocialIcon(
                                    assetPath: 'Assets/Telegram.webp',
                                    onTap: () => controller.shareToTelegram(),
                                  ),
                                  SizedBox(width: 15.w),
                                  _buildSocialIcon(
                                    assetPath: 'Assets/instagram.webp',
                                    onTap: () => controller.shareToInstagram(),
                                  ),
                                  SizedBox(width: 10.w),
                                  _buildSocialIcon(
                                    assetPath: 'Assets/linkedin.webp',
                                    onTap: () => controller.shareToLinkedIn(),
                                  ),
                                  SizedBox(width: 15.w),
                                  _buildSocialIcon(
                                    assetPath: 'Assets/snapchat.webp',
                                    onTap: () => controller.shareToSnapchat(),
                                  ),

                                  ]
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 0.w,
                      right: 0.w,
                      bottom: 1.h,
                      top: 8.h,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: ElevatedButton(
                        onPressed: () {
                          Get.toNamed(RouteInfo.myearnmoney);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorCode.topBlue,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          'MY EARNED MONEY',
                          style: TextStyle(
                            color: ColorCode.whiteColor,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}