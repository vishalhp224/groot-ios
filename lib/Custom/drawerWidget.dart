import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import '../utility/ColorCode.dart';
import '../utility/RouteInfo.dart';
import '../utility/Utils.dart';
import 'customText.dart';

class DrawerWidget extends StatefulWidget {
  const DrawerWidget({super.key, required this.onClick, required this.currentPosition});

  final Function onClick;
  final int currentPosition;

  @override
  State<DrawerWidget> createState() => _DrawerWidgetState();
}

class _DrawerWidgetState extends State<DrawerWidget> {
  int selectedPosition = 0;

  @override
  void initState() {
    selectedPosition = widget.currentPosition;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: 290.w,
      child: ClipPath(
        clipper: CurvedDrawerClipper(),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Utils.getColor(ColorCode.topBlue),
                Utils.getColor(ColorCode.primaryBlueDeep),
              ],
            ),
          ),
          padding: EdgeInsets.only(
            top: 40.h,
            bottom: 20.h,
            left: 20.w,
            right: 36.w,
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GetBuilder<HomeController>(
                  init: Get.isRegistered<HomeController>()
                      ? null
                      : HomeController(),
                  builder: (c) {
                    final String fullName = '${c.firstName} ${c.lastName}'
                        .trim();
                    final String displayName = fullName.isNotEmpty
                        ? fullName
                        : (c.userName.isNotEmpty ? c.userName : 'User');

                    /* final String imageUrl = c.userImage.trim();
                    final bool hasValidImage = imageUrl.isNotEmpty &&
                        imageUrl != 'null' &&
                        (imageUrl.startsWith('http://') ||
                            imageUrl.startsWith('https://'));*/

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 92.h,
                          width: 92.h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Padding(
                              padding: EdgeInsets.all(10.w),
                              child: Image.asset(
                                'Assets/DrawerLogo.webp',
                                width: 92.h,
                                height: 92.h,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.image_not_supported_rounded,
                                  size: 40.sp,
                                  color: Colors.grey,
                                ),
                              ),
                            ),

                            /* ClipOval(
                            child: hasValidImage
                                ? Image.network(
                              imageUrl,
                              width: 92.h,
                              height: 92.h,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  fallbackImage(),
                            )
                                : fallbackImage(),
                          ),*/
                          ),
                        ),
                        SizedBox(height: 10),
                        CustomText(
                          text: displayName,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16.sp,
                        ),
                      ],
                    );
                  },
                ),
                SizedBox(height: 6.h),
                Material(
                  color: ColorCode.whiteColor,
                  borderRadius: BorderRadius.circular(30.r),
                  elevation: 2,
                  shadowColor: Colors.black.withValues(alpha: 0.08),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30.r),
                    onTap: () {
                      Navigator.of(context).pop();
                      Get.toNamed(RouteInfo.myearnmoney);
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 8.h,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'Assets/Coin.webp',
                            width: 20.w,
                            height: 20.w,
                            fit: BoxFit.cover,
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: CustomText(
                              text: 'Life Time Earnings',
                              color: Colors.black87,
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildDrawerItem(
                        icon: Icons.home_rounded,
                        title: "Home".tr,
                        position: 0,
                        onTap: () => widget.onClick(0),
                      ),
                      _buildDrawerItem(
                        icon: Icons.credit_card_rounded,
                        title: "Manage Card".tr,
                        position: 1,
                        onTap: () => widget.onClick(1),
                      ),
                      _buildDrawerItem(
                        icon: Icons.grid_view_sharp,
                        title: "Manage Categories".tr,
                        position: 2,
                        onTap: () => widget.onClick(2),
                      ),
                      _buildDrawerItem(
                        icon: Icons.bar_chart_rounded,
                        title: "Create Goal".tr,
                        position: 3,
                        onTap: () => widget.onClick(3),
                      ),
                      _buildDrawerItem(
                        icon: Icons.donut_large_rounded,
                        title: "Analytics".tr,
                        position: 4,
                        onTap: () => widget.onClick(4),
                      ),
                      _buildDrawerItem(
                        icon: Icons.settings,
                        title: "Settings".tr,
                        position: 5,
                        onTap: () => widget.onClick(5),
                      ),
                      _buildDrawerItem(
                        icon: Icons.info_outline,
                        title: "About Us".tr,
                        position: 6,
                        onTap: () => widget.onClick(6),
                      ),
                      _buildDrawerItem(
                        icon: Icons.share_outlined,
                        title: "Share App".tr,
                        position: 7,
                        onTap: () => widget.onClick(7),
                      ),
                      _buildDrawerItem(
                        icon: Icons.assignment,
                        title: " Privacy Policy ".tr,
                        position: 8,
                        onTap: () => widget.onClick(8),
                      ),
                      _buildDrawerItem(
                        icon: Icons.gavel_rounded,
                        title: "Terms & Conditions".tr,
                        position: 9,
                        onTap: () => widget.onClick(9),
                      ),
                    ],
                  ),
                ),
                Center(
                  child: Container(
                    width: 220.w,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30.r),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30.r),
                        onTap: () => widget.onClick(10),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 12.h,
                            horizontal: 20.w,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                color: const Color(0xFFE53935),
                                size: 20.sp,
                              ),
                              SizedBox(width: 10.w),
                              CustomText(
                                text: "Logout",
                                color: const Color(0xFFE53935),
                                fontWeight: FontWeight.w600,
                                fontSize: 15.sp,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required int position,
    required VoidCallback onTap,
  })
  {
    bool isSelected = widget.currentPosition == position;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(25.r),
        onTap: () {
          setState(() {
            selectedPosition = position;
          });
          onTap();
        },
        child: Container(
          margin: EdgeInsets.symmetric(vertical: 3.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.22)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(25.r),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 21.sp),
              SizedBox(width: 14.w),
              Expanded(
                child: CustomText(
                  text: title,
                  color: ColorCode.whiteColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 15.sp,
                ),
              ),
              /* if (isSelected),*/
              /*    Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white,
                  size: 14.sp,
                ),*/
            ],
          ),
        ),
      ),
    );
  }
}

class CurvedDrawerClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();
    const double topCurveX = 120;
    const double topCurveY = 160;
    const double bottomCurveX = 120;
    const double bottomCurveY = 160;

    path.lineTo(size.width - topCurveX, 0);
    path.quadraticBezierTo(size.width, 0, size.width, topCurveY);
    path.lineTo(size.width, size.height - bottomCurveY);
    path.quadraticBezierTo(
      size.width,
      size.height,
      size.width - bottomCurveX,
      size.height,
    );
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
