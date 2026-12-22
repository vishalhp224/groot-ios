import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/Custom/drawerWidget.dart';
import 'package:groot/MainScreen/mainscreenController.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';

import '../MyeaarnMoneyController.dart';

class MyearnMoneyMobileView extends StatefulWidget {
  const MyearnMoneyMobileView({super.key});

  @override
  State<MyearnMoneyMobileView> createState() => _MyearnMoneyMobileViewState();
}

class _MyearnMoneyMobileViewState extends State<MyearnMoneyMobileView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final MyEarnMoneyController _controller;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MyEarnMoneyController>()) {
      _controller = Get.find<MyEarnMoneyController>();
    } else {
      _controller = Get.put(MyEarnMoneyController());
    }
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color accentColor,
    required String title,
    required dynamic count,
  }) {
    final String displayCount = '${count ?? 0}';
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: ColorCode.darkBlueColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: ColorCode.whiteColor.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 30.w,
              width: 30.w,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Icon(
                icon,
                color: accentColor,
                size: 15.sp,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        displayCount,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ColorCode.whiteColor,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ColorCode.whiteColor.withValues(alpha: 0.7),
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatReferralDate(String rawDate) {
    if (rawDate.isEmpty) return '';
    final DateTime? dt = DateTime.tryParse(rawDate)?.toLocal();
    if (dt == null) return rawDate;
    const List<String> months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final String day = dt.day.toString().padLeft(2, '0');
    return '$day ${months[dt.month - 1]} ${dt.year}';
  }

  Widget _buildReferredUserCard(dynamic rawUser) {
    String email = '';
    String rawName = '';
    String rawDate = '';
    String rawStatus = '';
    int rewardPoints = 0;

    Map<String, dynamic>? userMap;
    if (rawUser is Map) {
      userMap = Map<String, dynamic>.from(rawUser);
    } else if (rawUser != null) {
      try {
        final dynamic json = rawUser.toJson();
        if (json is Map) {
          userMap = Map<String, dynamic>.from(json);
        }
      } catch (_) {
        // Fallback if toJson() is not defined on ReferredUserModel
      }
    }

    if (userMap != null) {
      final Map<String, dynamic> receiver = userMap['receiver'] is Map
          ? Map<String, dynamic>.from(userMap['receiver'] as Map)
          : <String, dynamic>{};

      email = (receiver['email'] ?? userMap['email'] ?? '').toString().trim();
      rawName = (receiver['name'] ??
          receiver['fullName'] ??
          userMap['name'] ??
          userMap['userName'] ??
          '')
          .toString()
          .trim();
      rawDate =
          (userMap['rewardedAt'] ?? userMap['createdAt'] ?? '').toString().trim();
      rawStatus = (userMap['status'] ?? '').toString().trim();
      rewardPoints = int.tryParse(
        '${receiver['rewardPoints'] ?? userMap['rewardPoints'] ?? userMap['points'] ?? 0}',
      ) ??
          0;
    } else if (rawUser != null) {
      try {
        email = (rawUser.email ?? '').toString().trim();
      } catch (_) {}
      try {
        rawName = (rawUser.name ?? '').toString().trim();
      } catch (_) {}
      try {
        rawDate = (rawUser.rewardedAt ?? '').toString().trim();
      } catch (_) {}
      try {
        rawStatus = (rawUser.status ?? '').toString().trim();
      } catch (_) {}
      try {
        rewardPoints = int.tryParse('${rawUser.rewardPoints ?? 0}') ?? 0;
      } catch (_) {}
    }

    final String displayName =
    rawName.isNotEmpty ? rawName : (email.isNotEmpty ? email : 'User');
    final String formattedDate = _formatReferralDate(rawDate);

    final bool isCompleted = rawStatus.toUpperCase() == 'COMPLETED';
    final String statusLabel = isCompleted
        ? 'Completed'
        : (rawStatus.isNotEmpty ? rawStatus : 'Pending');
    final Color statusColor =
    isCompleted ? const Color(0xFF22C55E) : const Color(0xFFF59E0B);

    final String initial =
    displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 18.h),
      decoration: BoxDecoration(
        color: ColorCode.darkBlueColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: ColorCode.whiteColor.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20.r,
            backgroundColor: ColorCode.topBlue.withValues(alpha: 0.22),
            child: Text(
              initial,
              style: TextStyle(
                color: ColorCode.whiteColor,
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ColorCode.whiteColor,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (formattedDate.isNotEmpty || rewardPoints > 0) ...[
                  SizedBox(height: 3.h),
                  Text(
                    [
                      if (formattedDate.isNotEmpty) formattedDate,
                      if (rewardPoints > 0) '+$rewardPoints pts',
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ColorCode.whiteColor.withValues(alpha: 0.65),
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.schedule_rounded,
                  size: 13.sp,
                  color: statusColor,
                ),
                SizedBox(width: 4.w),
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.85,
      maxScaleFactor: 1.15,
      child: GetBuilder<MyEarnMoneyController>(
        init: _controller,
        global: false,
        builder: (controller) {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: ColorCode.darkNavy,
            drawer: DrawerWidget(
              currentPosition: -1,
              onClick: (position) {
                _scaffoldKey.currentState?.closeDrawer();
                Get.back();
                if (Get.isRegistered<MainScreenController>()) {}
              },
            ),
            appBar: CommonAppBar(
              title: 'My Earn Money',
              centerTitle: true,
              showDrawer: false,
              backgroundColor: ColorCode.topBlue,
              showBottomBorder: false,
              leading: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Get.toNamed(RouteInfo.mainScreenView),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: ColorCode.whitebackGround,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'Assets/Backicon.webp',
                            width: 40,
                            height: 40,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            body: SafeArea(
              top: false,
              child: RefreshIndicator(
                onRefresh: () => controller.fetchReferredUsers(),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 22.h),
                        decoration: BoxDecoration(
                          color: ColorCode.topBlue,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(40.r),
                            bottomRight: Radius.circular(40.r),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        SizedBox(width: 4.w),
                                        Text(
                                          controller.totalBalance.toString(),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 28.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                              ],
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              'Total Available points',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ColorCode.whiteColor,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Container(
                        width: double.infinity,
                        margin: EdgeInsets.only(top: 16.h),
                        padding: EdgeInsets.fromLTRB(
                          20.w,
                          20.w,
                          20.w,
                          20.w + bottomInset,
                        ),
                        decoration: BoxDecoration(
                          color: ColorCode.darkNavy,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(28.r),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _buildStatCard(
                                  icon: Icons.group_add_rounded,
                                  accentColor: ColorCode.topBlue,
                                  title: 'Total Referred',
                                  count: controller.totalReferredUsers,
                                ),
                                SizedBox(width: 12.w),
                                _buildStatCard(
                                  icon: Icons.verified_rounded,
                                  accentColor: const Color(0xFF22C55E),
                                  title: 'Completed Refer',
                                  count: controller.completedReferredUsers,
                                ),
                              ],
                            ),
                            SizedBox(height: 20.h),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Referred Users',
                                  style: TextStyle(
                                    color: ColorCode.whiteColor,
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ColorCode.darkBlueColor,
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  child: Text(
                                    '${controller.referredUsers.length} users',
                                    style: TextStyle(
                                      color: ColorCode.whiteColor
                                          .withValues(alpha: 0.75),
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12.h),
                            if (controller.isLoadingData &&
                                controller.referredUsers.isEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 36.h),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: ColorCode.topBlue,
                                  ),
                                ),
                              )
                            else if (controller.referredUsers.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16.w,
                                  vertical: 28.h,
                                ),
                                decoration: BoxDecoration(
                                  color: ColorCode.darkBlueColor,
                                  borderRadius: BorderRadius.circular(14.r),
                                  border: Border.all(
                                    color: ColorCode.whiteColor
                                        .withValues(alpha: 0.06),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.people_outline_rounded,
                                      size: 34.sp,
                                      color: ColorCode.whiteColor
                                          .withValues(alpha: 0.45),
                                    ),
                                    SizedBox(height: 8.h),
                                    Text(
                                      'No referred users yet',
                                      style: TextStyle(
                                        color: ColorCode.whiteColor
                                            .withValues(alpha: 0.75),
                                        fontSize: 13.5.sp,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              for (int i = 0;
                              i < controller.referredUsers.length;
                              i++) ...[
                                _buildReferredUserCard(
                                  controller.referredUsers[i],
                                ),
                                if (i < controller.referredUsers.length - 1)
                                  SizedBox(height: 10.h),
                              ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}