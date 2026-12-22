import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/NotificationScreen/NotificationController.dart';
import 'package:groot/utility/ColorCode.dart';

class NotificationMobileView extends GetView<NotificationController> {
  const NotificationMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<NotificationController>()) {
      Get.put(NotificationController());
    }

    return GetBuilder<NotificationController>(
      builder: (ctrl) {
        final List<dynamic> allItems = ctrl.notifications;
        final List<dynamic> unreadItems = allItems
            .where((e) => e is Map && e['isRead'] != true)
            .toList();
        final List<dynamic> visibleItems = ctrl.showUnreadOnly
            ? unreadItems
            : allItems;

        const List<String> months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        final DateTime now = DateTime.now();
        final DateTime todayDate = DateTime(now.year, now.month, now.day);
        final DateTime yesterdayDate = todayDate.subtract(
          const Duration(days: 1),
        );
        return Scaffold(
          backgroundColor:ColorCode.darkBlue,
          body: SizedBox(
            width: double.infinity,
            height: double.infinity,
           /* decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white24,
                  Colors.white38,
                  ColorCode.black2,
                  ColorCode.blackColor,
                ],
              ),
            ),*/
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 14.h),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Get.back();
                          },
                          child: Container(
                            width: 38.w,
                            height: 38.w,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                              height: 38,
                              width: 38,
                              decoration: BoxDecoration(
                                color: ColorCode.white,
                                shape: BoxShape.circle,
                              ),
                              child: Image.asset(
                                'Assets/Backicon.webp',
                                height: 40,
                                width: 40,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          'Notification center',
                          style: TextStyle(
                            fontFamily: 'GTWalsheimPro',
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            ctrl.markAllRead();
                          },
                          child: Container(
                            width: 38.w,
                            height: 38.w,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.done_all_rounded,
                              color: Colors.white.withValues(alpha: 0.85),
                              size: 18.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(3.w),
                    decoration: BoxDecoration(
                      color: ColorCode.black,
                      borderRadius: BorderRadius.circular(22.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            ctrl.setFilter(unreadOnly: true);
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 18.w,
                              vertical: 7.h,
                            ),
                            decoration: BoxDecoration(
                              color: ctrl.showUnreadOnly
                                  ? ColorCode.topBlue
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              'Unread (${unreadItems.length})',
                              style: TextStyle(
                                fontFamily: 'GTWalsheimPro',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: ctrl.showUnreadOnly
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => ctrl.setFilter(unreadOnly: false),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 20.w,
                              vertical: 7.h,
                            ),
                            decoration: BoxDecoration(
                              color: !ctrl.showUnreadOnly
                                  ? ColorCode.topBlue
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              'All (${allItems.length})',
                              style: TextStyle(
                                fontFamily: 'GTWalsheimPro',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: !ctrl.showUnreadOnly
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Expanded(
                    child: RefreshIndicator(
                      color: ColorCode.white,
                      backgroundColor: ColorCode.transparent,
                      onRefresh: () async {
                        ctrl.loadNotifications();
                      },
                      child: visibleItems.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              children: [
                                SizedBox(height: 180.h),
                                Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.notifications_off_outlined,
                                        color: Colors.white.withValues(
                                          alpha: 0.35,
                                        ),
                                        size: 42.sp,
                                      ),
                                      SizedBox(height: 12.h),
                                      Text(
                                        'There are no notifications to see',
                                        style: TextStyle(
                                          fontFamily: 'GTWalsheimPro',
                                          fontSize: 13.5.sp,
                                          color: Colors.white.withValues(
                                            alpha: 0.45,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: EdgeInsets.fromLTRB(
                                16.w,
                                2.h,
                                16.w,
                                28.h,
                              ),
                              itemCount: visibleItems.length + 1,
                              itemBuilder: (context, index) {
                                if (index == visibleItems.length) {
                                  return Padding(
                                    padding: EdgeInsets.only(top: 18.h),
                                    child: Center(
                                      child: Text(
                                        '',
                                        style: TextStyle(
                                          fontFamily: 'GTWalsheimPro',
                                          fontSize: 12.sp,
                                          color: Colors.white.withValues(
                                            alpha: 0.38,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                final raw = visibleItems[index];
                                if (raw is! Map) return const SizedBox.shrink();

                                final String id = (raw['id'] ?? '$index')
                                    .toString();
                                final String title = (raw['title'] ?? 'Groot')
                                    .toString()
                                    .trim();
                                final String body = (raw['body'] ?? '')
                                    .toString()
                                    .trim();
                                final String iso = (raw['timestamp'] ?? '')
                                    .toString()
                                    .trim();
                                final bool isUnread = raw['isRead'] != true;

                                final DateTime? dt = iso.isNotEmpty
                                    ? DateTime.tryParse(iso)?.toLocal()
                                    : null;

                                String groupLabel = 'Earlier';
                                String timeLabel = '';
                                if (dt != null) {
                                  final DateTime itemDay = DateTime(
                                    dt.year,
                                    dt.month,
                                    dt.day,
                                  );
                                  if (itemDay == todayDate) {
                                    groupLabel = 'Today';
                                  } else if (itemDay == yesterdayDate) {
                                    groupLabel = 'Yesterday';
                                  } else {
                                    groupLabel =
                                        '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
                                  }

                                  int hr = dt.hour % 12;
                                  if (hr == 0) hr = 12;
                                  final String min = dt.minute
                                      .toString()
                                      .padLeft(2, '0');
                                  final String ampm = dt.hour >= 12
                                      ? 'PM'
                                      : 'AM';
                                  timeLabel = '$hr:$min $ampm';
                                }

                                String prevGroupLabel = '';
                                if (index > 0 &&
                                    visibleItems[index - 1] is Map) {
                                  final prevIso =
                                      (visibleItems[index - 1]['timestamp'] ??
                                              '')
                                          .toString()
                                          .trim();
                                  final DateTime? prevDt = prevIso.isNotEmpty
                                      ? DateTime.tryParse(prevIso)?.toLocal()
                                      : null;
                                  if (prevDt != null) {
                                    final DateTime prevDay = DateTime(
                                      prevDt.year,
                                      prevDt.month,
                                      prevDt.day,
                                    );
                                    if (prevDay == todayDate) {
                                      prevGroupLabel = 'Today';
                                    } else if (prevDay == yesterdayDate) {
                                      prevGroupLabel = 'Yesterday';
                                    } else {
                                      prevGroupLabel =
                                          '${prevDt.day.toString().padLeft(2, '0')} ${months[prevDt.month - 1]} ${prevDt.year}';
                                    }
                                  } else {
                                    prevGroupLabel = 'Earlier';
                                  }
                                }

                                final bool showSectionHeader =
                                    index == 0 || groupLabel != prevGroupLabel;

                                final String lowerText = '$title $body'
                                    .toLowerCase();
                                IconData leadingIcon =
                                    Icons.notifications_none_rounded;
                                if (lowerText.contains('referral') ||
                                    lowerText.contains('joined')) {
                                  leadingIcon = Icons.person_add_alt_1_outlined;
                                } else if (lowerText.contains('bank') ||
                                    lowerText.contains('income') ||
                                    lowerText.contains('expense') ||
                                    lowerText.contains('transfer') ||
                                    lowerText.contains('account')) {
                                  leadingIcon =
                                      Icons.account_balance_wallet_outlined;
                                } else if (lowerText.contains('phone') ||
                                    lowerText.contains('call')) {
                                  leadingIcon = Icons.phone_in_talk_outlined;
                                }

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (showSectionHeader)
                                      Padding(
                                        padding: EdgeInsets.only(
                                          top: index == 0 ? 0 : 12.h,
                                          bottom: 10.h,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              groupLabel,
                                              style: TextStyle(
                                                fontFamily: 'GTWalsheimPro',
                                                fontSize: 14.sp,
                                                fontWeight: FontWeight.w500,
                                                color: ColorCode.white,
                                              ),
                                            ),
                                            if (index == 0 &&
                                                allItems.isNotEmpty)
                                              GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: () {
                                                  ctrl.clearAllNotifications();
                                                },
                                                child: Text(
                                                  'Delete all',
                                                  style: TextStyle(
                                                    fontFamily: 'GTWalsheimPro',
                                                    fontSize: 14.sp,
                                                    fontWeight: FontWeight.w600,
                                                    color: ColorCode.white,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    Dismissible(
                                      key: ValueKey('notif_item_$id'),
                                      direction: DismissDirection.endToStart,
                                      onDismissed: (_) =>
                                          ctrl.removeNotificationById(id),
                                      background: Container(
                                        margin: EdgeInsets.only(bottom: 10.h),
                                        alignment: Alignment.centerRight,
                                        child: Container(
                                          width: 50.w,
                                          height: double.infinity,
                                          decoration: BoxDecoration(
                                            color: ColorCode.whiteOpacity60,
                                            borderRadius: BorderRadius.circular(
                                              30.r,
                                            ),
                                            border: Border.all(
                                              color: ColorCode.transparent,
                                              width: 1,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.delete_outline_rounded,
                                            color: ColorCode.topBlue,
                                            size: 25.sp,
                                          ),
                                        ),
                                      ),
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          if (isUnread) {
                                            ctrl.markSingleAsRead(id);
                                          }
                                        },
                                        child: Container(
                                          width: double.infinity,
                                          margin: EdgeInsets.only(bottom: 10.h),
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8.w,
                                            vertical: 14.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: ColorCode.white,
                                            borderRadius: BorderRadius.circular(
                                              30.r,
                                            ),
                                            border: Border.all(
                                              color: ColorCode.white,
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Container(
                                                width: 40.w,
                                                height: 40.w,
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                    color: ColorCode.blackColor,
                                                    width: 1.w,
                                                  ),
                                                  color: ColorCode.whiteOpacity60,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        40.r,
                                                      ),
                                                ),
                                                child: Icon(
                                                  leadingIcon,
                                                 color: ColorCode.blackColor,
                                                  size: 19.sp,
                                                ),
                                              ),
                                              SizedBox(width: 12.w),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Expanded(
                                                           child: Text(
                                                            title,
                                                            maxLines: 2,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontFamily:
                                                                  'GTWalsheimPro',
                                                              fontSize: 14.sp,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color:
                                                                  ColorCode.darkNavy,
                                                            ),
                                                          ),
                                                        ),
                                                        if (timeLabel
                                                            .isNotEmpty) ...[
                                                          SizedBox(width: 8.w),
                                                          Text(
                                                            timeLabel,
                                                            style: TextStyle(
                                                              fontFamily:
                                                                  'GTWalsheimPro',
                                                              fontSize: 11.sp,
                                                              color: ColorCode.textGrey,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                    if (body.isNotEmpty) ...[
                                                      SizedBox(height: 4.h),
                                                      Text(
                                                        body,
                                                        maxLines: 3,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontFamily:
                                                              'GTWalsheimPro',
                                                          fontSize: 12.sp,
                                                          height: 1.35,
                                                          color: ColorCode.black50,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
