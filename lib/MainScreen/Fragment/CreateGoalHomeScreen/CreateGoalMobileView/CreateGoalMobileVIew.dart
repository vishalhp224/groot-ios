import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/Api/CreateGoalAPi.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/Api/DelGoalAPi.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/Api/GetGoalsAPi.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/CreateGoalController.dart';

import 'package:groot/Model/goalModel.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';

import '../../../../utility/Utils.dart';

const String _kFont = 'GTWalsheimPro';

class _Sz {
  static double get title => 15.sp;
  static double get appBar => 18.sp;
  static double get amount => 22.sp;
  static double get h2 => 16.sp;
  static double get body => 14.sp;
  static double get small => 12.sp;
  static double get caption => 10.sp;
  static double get tiny => 10.sp;
}

TextStyle _ts(
    double size, {
      Color color = ColorCode.whiteColor,
      FontWeight weight = FontWeight.w500,
      double? letterSpacing,
      double? height,
    }) =>
    TextStyle(
      fontFamily: _kFont,
      fontSize: size,
      color: color,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
    );

class CreateGoalView extends StatelessWidget {
  const CreateGoalView({super.key});

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  DateTime _addMonths(DateTime base, int months) {
    final int total = base.month - 1 + months;
    final int year = base.year + (total ~/ 12);
    final int month = (total % 12) + 1;
    final int lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, base.day > lastDay ? lastDay : base.day);
  }

  DateTime _parseFlexibleDate(dynamic rawDate, DateTime fallback) {
    if (rawDate == null) return _dateOnly(fallback);
    if (rawDate is DateTime) return _dateOnly(rawDate);

    final str = rawDate.toString().trim();
    if (str.isEmpty) return _dateOnly(fallback);

    final iso = DateTime.tryParse(str);
    if (iso != null) return _dateOnly(iso);

    final parts = str.split(RegExp(r'[-/]'));
    if (parts.length == 3) {
      final p0 = int.tryParse(parts[0]);
      final p1 = int.tryParse(parts[1]);
      final p2 = int.tryParse(parts[2]);
      if (p0 != null && p1 != null && p2 != null) {
        if (parts[0].length == 4) {
          return DateTime(p0, p1, p2);
        } else if (parts[2].length == 4) {
          return DateTime(p2, p1, p0);
        }
      }
    }
    return _dateOnly(fallback);
  }

  int _calculateDaysLeft(DateTime targetDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = _dateOnly(targetDate);
    final diff = target.difference(today).inDays;
    return diff > 0 ? diff : 0;
  }

  int _calculateMonths(DateTime targetDate) {
    final int days = _calculateDaysLeft(targetDate);
    if (days <= 0) return 1;
    return (days / 30.4375).round().clamp(1, 120);
  }

  double _calculateMonthlyTarget(double amount, int months) {
    if (amount <= 0 || months <= 0) return 0.0;
    return (amount / months).roundToDouble();
  }

  bool _isGoalCompleted(GoalModel goal) {
    return goal.isCompleted ||
        goal.status.trim().toLowerCase() == 'completed' ||
        (goal.targetAmount > 0 && goal.savedAmount >= goal.targetAmount);
  }

  double _goalProgress(GoalModel goal) {
    if (_isGoalCompleted(goal)) return 1.0;
    if (goal.targetAmount <= 0) return 0.0;
    return (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0);
  }

  int _goalPercentage(GoalModel goal) => (_goalProgress(goal) * 100).round();

  String _formatShortDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  Widget _scaled(BuildContext context, Widget child) =>
      _ClampedText(child: child);

  void _openRoute(String route, GoalModel goal, String tag) {
    final args = _buildGoalArguments(goal);
    debugPrint('[$tag] Route: $route');
    debugPrint('[$tag] Args: $args');
    Get.toNamed(route, arguments: args);
  }

  @override
  Widget build(BuildContext context) {
    final CreateGoalController controller =
    Get.isRegistered<CreateGoalController>()
        ? Get.find<CreateGoalController>()
        : Get.put(CreateGoalController());

    return _scaled(
      context,
      Scaffold(
        backgroundColor: ColorCode.darkBlue,
        appBar: CommonAppBar(
          title: 'Create Goals',
          centerTitle: true,
          showDrawer: true,
          actions: [
            IconButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                Get.toNamed(RouteInfo.newscreengoal);
              },
              icon: Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: ColorCode.whiteColor,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: ColorCode.cardPlum,
                  size: 22.sp,
                ),
              ),
              tooltip: 'Create New Goal',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            HapticFeedback.lightImpact();
            Get.toNamed(RouteInfo.newscreengoal);
          },
          backgroundColor: ColorCode.primaryColor,
          elevation: 4,
          highlightElevation: 6,
          icon: Icon(Icons.add_rounded,
              color: ColorCode.whiteColor, size: 22.sp),
          label: Text('New Goal',
              style: _ts(_Sz.body, weight: FontWeight.w700, letterSpacing: 0.2)),
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Responsive horizontal padding for phones vs tablets/wide screens
              final double horizontalPad = constraints.maxWidth > 680
                  ? (constraints.maxWidth - 640) / 2
                  : 16.w;

              return GetBuilder<CreateGoalController>(
                builder: (ctrl) {
                  if (ctrl.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: ColorCode.primaryColor,
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      try {
                        await getGoals(controller);
                      } catch (e) {
                        debugPrint('Refresh goals error: $e');
                      }
                    },
                    color: ColorCode.primaryColor,
                    backgroundColor: ColorCode.headerBackground,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                              horizontalPad, 16.h, horizontalPad, 0),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildOverallSummaryCard(ctrl),
                                SizedBox(height: 22.h),
                                Row(
                                  children: [
                                    Text('My Goals',
                                        style: _ts(_Sz.title,
                                            weight: FontWeight.w800,
                                            letterSpacing: -0.2)),
                                    SizedBox(width: 8.w),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 9.w, vertical: 2.h),
                                      decoration: BoxDecoration(
                                        color: ColorCode.primaryColor,
                                        borderRadius:
                                        BorderRadius.circular(12.r),
                                      ),
                                      child: Text('${ctrl.goalsList.length}',
                                          style: _ts(_Sz.small,
                                              weight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 14.h),
                              ],
                            ),
                          ),
                        ),
                        if (ctrl.goalsList.isEmpty)
                          SliverPadding(
                            padding:
                            EdgeInsets.symmetric(horizontal: horizontalPad),
                            sliver: SliverToBoxAdapter(
                              child: _buildEmptyState(context, ctrl),
                            ),
                          )
                        else
                          SliverPadding(
                            padding:
                            EdgeInsets.symmetric(horizontal: horizontalPad),
                            sliver: SliverList.separated(
                              itemCount: ctrl.goalsList.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: 14.h),
                              itemBuilder: (context, index) {
                                final goal = ctrl.goalsList[index];
                                return RepaintBoundary(
                                  child: _buildGoalCard(
                                      context, ctrl, goal, index),
                                );
                              },
                            ),
                          ),
                        SliverToBoxAdapter(child: SizedBox(height: 96.h)),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildOverallSummaryCard(CreateGoalController controller) {
    final double totalTarget =
    controller.goalsList.fold(0.0, (sum, g) => sum + g.targetAmount);
    final double totalSaved = controller.goalsList.fold(0.0, (sum, g) {
      if (_isGoalCompleted(g) && g.savedAmount < g.targetAmount) {
        return sum + g.targetAmount;
      }
      return sum + g.savedAmount;
    });
    final double totalProgress =
    totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;
    final double exactDeductedPct =
    totalTarget > 0 ? ((totalSaved / totalTarget) * 100).clamp(0.0, 100.0) : 0.0;
    final String formattedDeductedPct =
    controller.formatPercentage(exactDeductedPct);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.r),
        gradient: const LinearGradient(
          colors: [ColorCode.gredientBlue, ColorCode.gredientBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(5.w),
                decoration: BoxDecoration(
                  color: ColorCode.whiteColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(Icons.account_balance_wallet_sharp,
                    size: 15.sp, color: ColorCode.whiteColor),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'TOTAL SAVINGS PROGRESS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(_Sz.small,
                      weight: FontWeight.w700, letterSpacing: 0.3),
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: ColorCode.whiteColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: ColorCode.white),
                ),
                child: Text(
                  totalSaved > 0
                      ? '$formattedDeductedPct Deducted'
                      : '0% Saved',
                  style: _ts(_Sz.caption,
                      color: ColorCode.white, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              controller.formatMoney(totalSaved),
              style: _ts(_Sz.amount,
                  weight: FontWeight.w800, letterSpacing: -0.6),
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Target: ${controller.formatMoney(totalTarget)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _ts(_Sz.body,
                color: ColorCode.whiteColor.withValues(alpha: 0.75)),
          ),
          SizedBox(height: 16.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: Container(
              height: 8.h,
              color: ColorCode.whiteColor.withValues(alpha: 0.18),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: totalProgress),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, animatedValue, _) {
                  return LinearProgressIndicator(
                    value: animatedValue,
                    minHeight: 8.h,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        ColorCode.greenColor),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
            decoration: BoxDecoration(
              color: ColorCode.blackColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                  color: ColorCode.whiteColor.withValues(alpha: 0.10)),
            ),
            child: Row(
              children: [
                Icon(Icons.flag_rounded,
                    size: 14.sp, color: ColorCode.logoGradientStart),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    '${controller.goalsList.length} Active Goals',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(_Sz.small, weight: FontWeight.w600),
                  ),
                ),
                SizedBox(width: 8.w),
                Icon(Icons.trending_up_rounded,
                    size: 14.sp, color: ColorCode.white),
                SizedBox(width: 5.w),
                Flexible(
                  child: Text(
                    exactDeductedPct >= 100
                        ? 'Milestone Complete'
                        : totalSaved > 0
                        ? '$formattedDeductedPct Completed'
                        : 'On Track',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(_Sz.caption,
                        color: ColorCode.whitebackGround,
                        weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _buildGoalArguments(GoalModel goal) {
    final bool completed = _isGoalCompleted(goal);
    final DateTime cleanDate = _dateOnly(goal.targetDate);
    final int months = _calculateMonths(cleanDate);
    final double remaining = completed
        ? 0.0
        : (goal.remainingAmount > 0 ? goal.remainingAmount : goal.targetAmount);
    final double monthly =
    completed ? 0.0 : _calculateMonthlyTarget(remaining, months);
    final int deductionDay = cleanDate.day.clamp(1, 28);

    return {
      'goal': goal,
      'id': goal.id,
      'savingGoalId': goal.id,
      'name': goal.title,
      'title': goal.title,
      'description': goal.description,
      'desc': goal.description,
      'targetAmount': goal.targetAmount,
      'savedAmount': completed && goal.savedAmount < goal.targetAmount
          ? goal.targetAmount
          : goal.savedAmount,
      'targetDate': cleanDate.toIso8601String(),
      'totalMonths': months,
      'monthlyTargetAmount': monthly,
      'monthlyAmount': monthly,
      'monthlyTarget': monthly,
      'monthlyTargetPercentage':
      double.parse((100.0 / months).toStringAsFixed(2)),
      'deductionDay': deductionDay,
      'status': completed ? 'Completed' : goal.status,
      'isAutoSplit': false,
    };
  }

  Widget _smallBadge(String text, Color fg, Color bg, {IconData? icon}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.sp, color: fg),
            SizedBox(width: 3.w),
          ],
          Text(text,
              style: _ts(_Sz.tiny, color: fg, weight: FontWeight.w700)),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, Color iconColor,
      String label, Color textColor) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18.sp, color: iconColor),
          SizedBox(width: 8.w),
          Text(label, style: _ts(_Sz.body, color: textColor)),
        ],
      ),
    );
  }

/*
  Widget _buildGoalCard(
      BuildContext context,
      CreateGoalController controller,
      GoalModel goal,
      int index,
      )
  {
    final bool isCompleted = _isGoalCompleted(goal);
    final double progress = _goalProgress(goal);
    final DateTime cleanDate = _dateOnly(goal.targetDate);
    final int daysLeft = _calculateDaysLeft(cleanDate);
    final int months = _calculateMonths(cleanDate);
    final double remaining = isCompleted
        ? 0.0
        : (goal.remainingAmount > 0 ? goal.remainingAmount : goal.targetAmount);
    final double monthlyTarget =
    isCompleted ? 0.0 : _calculateMonthlyTarget(remaining, months);
    final double displayedSaved =
    isCompleted && goal.savedAmount < goal.targetAmount
        ? goal.targetAmount
        : goal.savedAmount;
    final String statusLabel = isCompleted ? 'Completed' : goal.status;

    // Automatic deduction percentage based on total amount & deducted amount
    final double deductedPctValue =
    controller.calculateGoalDeductedPercentage(goal);
    final String deductedPctLabel =
    controller.formatPercentage(deductedPctValue);

    // Monthly auto-deduction share percentage of total target amount
    final double monthlyPctOfTotal = (goal.targetAmount > 0 && monthlyTarget > 0)
        ? ((monthlyTarget / goal.targetAmount) * 100).clamp(0.0, 100.0)
        : 0.0;

    return Material(
      color: ColorCode.darkBlueColor,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isCompleted
                ? ColorCode.greenColor.withValues(alpha: 0.6)
                : ColorCode.textGrey.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: ColorCode.greenColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(
                    isCompleted ? Icons.check_circle_rounded : goal.icon,
                    color: ColorCode.greenColor,
                    size: 22.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(_Sz.h2, weight: FontWeight.w700)),
                      if (goal.description.isNotEmpty) ...[
                        SizedBox(height: 3.h),
                        Text(goal.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(_Sz.small, color: ColorCode.textGrey)),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 6.w),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 96.w),
                  child: Container(
                    padding:
                    EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: ColorCode.greenColor
                          .withValues(alpha: isCompleted ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                          color: ColorCode.greenColor.withValues(alpha: 0.5)),
                    ),
                    child: Text(statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _ts(_Sz.small,
                            color: ColorCode.greenColor,
                            weight: FontWeight.w700)),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded,
                      size: 20.sp, color: ColorCode.whiteColor),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  color: ColorCode.headerBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    side: const BorderSide(
                        color: ColorCode.circleButtonBackground),
                  ),
                  elevation: 3,
                  onSelected: (value) {
                    if (value == 'view') {
                      _openRoute(RouteInfo.goal, goal, 'VIEW DETAILS');
                    } else if (value == 'manage_deduction') {
                      _openRoute(RouteInfo.deduction, goal, 'MENU DEDUCTION');
                    } else if (value == 'delete') {
                      _showDeleteConfirmDialog(
                          context, controller, goal, index);
                    }
                  },
                  itemBuilder: (context) => [
                    _menuItem(
                        'view',
                        Icons.visibility_outlined,
                        ColorCode.whiteColor,
                        'View Details',
                        ColorCode.whiteColor),
                    _menuItem(
                        'manage_deduction',
                        Icons.tune_rounded,
                        ColorCode.greenColor,
                        'Manage Deduction',
                        ColorCode.whiteColor),
                    _menuItem('delete', Icons.delete_outline_rounded,
                        ColorCode.redColor, 'Delete Goal', ColorCode.redColor),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      text: controller.formatMoney(displayedSaved),
                      style: _ts(_Sz.body, weight: FontWeight.w700),
                      children: [
                        TextSpan(
                          text:
                          ' / ${controller.formatMoney(goal.targetAmount)}',
                          style: _ts(_Sz.small, color: ColorCode.textGrey),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                // Shows exact deducted percentage badge when any amount is deducted
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: displayedSaved > 0
                        ? ColorCode.greenColor.withValues(alpha: 0.16)
                        : ColorCode.circleButtonBackground,
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: displayedSaved > 0
                          ? ColorCode.greenColor.withValues(alpha: 0.45)
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    displayedSaved > 0
                        ? '$deductedPctLabel Deducted'
                        : '0%',
                    style: _ts(
                      _Sz.small,
                      color: displayedSaved > 0
                          ? ColorCode.greenColor
                          : ColorCode.textGrey,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(6.r),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, animatedProgress, _) {
                  return LinearProgressIndicator(
                    value: animatedProgress,
                    minHeight: 10.h,
                    backgroundColor: ColorCode.circleButtonBackground,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        ColorCode.greenColor),
                  );
                },
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today_rounded,
                              size: 13.sp, color: ColorCode.textGrey),
                          SizedBox(width: 5.w),
                          Text(_formatShortDate(cleanDate),
                              style:
                              _ts(_Sz.caption, color: ColorCode.textGrey)),
                        ],
                      ),
                      _smallBadge(
                        isCompleted ? 'Completed' : '${daysLeft}d left',
                        isCompleted
                            ? ColorCode.greenColor
                            : ColorCode.whiteColor,
                        isCompleted
                            ? ColorCode.greenColor.withValues(alpha: 0.18)
                            : ColorCode.circleButtonBackground,
                      ),
                      if (!isCompleted && monthlyTarget > 0)
                        _smallBadge(
                          '${controller.formatMoney(monthlyTarget)}/mo (${controller.formatPercentage(monthlyPctOfTotal)})',
                          ColorCode.greenColor,
                          ColorCode.greenColor.withValues(alpha: 0.12),
                          icon: Icons.autorenew_rounded,
                        ),
                      if (displayedSaved > 0)
                        _smallBadge(
                          '$deductedPctLabel of total',
                          ColorCode.cyanColor,
                          ColorCode.cyanColor.withValues(alpha: 0.14),
                          icon: Icons.pie_chart_outline_rounded,
                        ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => _openRoute(RouteInfo.goal, goal, 'VIEW BUTTON'),
                  borderRadius: BorderRadius.circular(8.r),
                  child: Padding(
                    padding:
                    EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
                    child: Row(
                      children: [
                        Text('View',
                            style: _ts(_Sz.caption, weight: FontWeight.w700)),
                        SizedBox(width: 2.w),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 10.sp, color: ColorCode.primaryColor),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            const Divider(height: 1, color: ColorCode.dividerColor),
            SizedBox(height: 10.h),
            Material(
              color: ColorCode.white14Color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10.r),
              child: InkWell(
                borderRadius: BorderRadius.circular(10.r),
                onTap: () => _openRoute(
                    RouteInfo.deduction, goal, 'MANAGE DEDUCTION BTN'),
                child: Container(
                  height: 40.h,
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.tune_rounded,
                          size: 15.sp, color: ColorCode.whiteColor),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          'Manage Deduction Amount',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(_Sz.small, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
*/
  Widget _buildGoalCard(
      BuildContext context,
      CreateGoalController controller,
      GoalModel goal,
      int index,
      ) {
    final bool isCompleted = _isGoalCompleted(goal);
    final DateTime cleanDate = _dateOnly(goal.targetDate);
    final int daysLeft = _calculateDaysLeft(cleanDate);
    final int months = _calculateMonths(cleanDate);

    final double displayedSaved =
    isCompleted && goal.savedAmount < goal.targetAmount
        ? goal.targetAmount
        : goal.savedAmount;

    final double remaining = isCompleted
        ? 0.0
        : (goal.targetAmount - displayedSaved).clamp(0.0, goal.targetAmount);

    final double progress = goal.targetAmount > 0
        ? (displayedSaved / goal.targetAmount).clamp(0.0, 1.0)
        : 0.0;

    final double completedPct = (progress * 100).clamp(0.0, 100.0);
    final double remainingPct = (100.0 - completedPct).clamp(0.0, 100.0);

    final String completedPctLabel = controller.formatPercentage(completedPct);
    final String remainingPctLabel = controller.formatPercentage(remainingPct);

    final double monthlyTarget =
    isCompleted ? 0.0 : _calculateMonthlyTarget(remaining, months);

    final String statusLabel = isCompleted ? 'Completed' : goal.status;

    return Material(
      color: ColorCode.darkBlueColor,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isCompleted
                ? ColorCode.greenColor.withValues(alpha: 0.6)
                : ColorCode.textGrey.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: ColorCode.greenColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(
                    isCompleted ? Icons.check_circle_rounded : goal.icon,
                    color: ColorCode.greenColor,
                    size: 22.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(_Sz.h2, weight: FontWeight.w700)),
                      if (goal.description.isNotEmpty) ...[
                        SizedBox(height: 3.h),
                        Text(goal.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(_Sz.small, color: ColorCode.textGrey)),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 6.w),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 96.w),
                  child: Container(
                    padding:
                    EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: ColorCode.greenColor
                          .withValues(alpha: isCompleted ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                          color: ColorCode.greenColor.withValues(alpha: 0.5)),
                    ),
                    child: Text(statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _ts(_Sz.small,
                            color: ColorCode.greenColor,
                            weight: FontWeight.w700)),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded,
                      size: 20.sp, color: ColorCode.whiteColor),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  color: ColorCode.headerBackground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    side: const BorderSide(
                        color: ColorCode.circleButtonBackground),
                  ),
                  elevation: 3,
                  onSelected: (value) {
                    if (value == 'view') {
                      _openRoute(RouteInfo.goal, goal, 'VIEW DETAILS');
                    } else if (value == 'manage_deduction') {
                      _openRoute(RouteInfo.deduction, goal, 'MENU DEDUCTION');
                    } else if (value == 'delete') {
                      _showDeleteConfirmDialog(
                          context, controller, goal, index);
                    }
                  },
                  itemBuilder: (context) => [
                    _menuItem(
                        'view',
                        Icons.visibility_outlined,
                        ColorCode.whiteColor,
                        'View Details',
                        ColorCode.whiteColor),
                    _menuItem(
                        'manage_deduction',
                        Icons.tune_rounded,
                        ColorCode.greenColor,
                        'Manage Deduction',
                        ColorCode.whiteColor),
                    _menuItem('delete', Icons.delete_outline_rounded,
                        ColorCode.redColor, 'Delete Goal', ColorCode.redColor),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12.h),

            // Saved vs Total Amount Row
            Row(
              children: [
                Expanded(
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      text: controller.formatMoney(displayedSaved),
                      style: _ts(_Sz.body, weight: FontWeight.w700),
                      children: [
                        TextSpan(
                          text:
                          ' / ${controller.formatMoney(goal.targetAmount)}',
                          style: _ts(_Sz.small, color: ColorCode.textGrey),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isCompleted && remaining > 0) ...[
                  SizedBox(width: 8.w),
                  Text(
                    'Left: ${controller.formatMoney(remaining)}',
                    style: _ts(_Sz.caption,
                        color: ColorCode.textGrey, weight: FontWeight.w600),
                  ),
                ],
              ],
            ),
            SizedBox(height: 8.h),

            // Completed % vs Remaining % labels directly above Progress Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7.w,
                      height: 7.w,
                      decoration: const BoxDecoration(
                        color: ColorCode.greenColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Text(
                      '$completedPctLabel Completed',
                      style: _ts(_Sz.caption,
                          color: ColorCode.greenColor,
                          weight: FontWeight.w700),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7.w,
                      height: 7.w,
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? ColorCode.greenColor
                            : ColorCode.textGrey,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 5.w),
                    Text(
                      isCompleted
                          ? '0% Remaining'
                          : '$remainingPctLabel Remaining',
                      style: _ts(
                        _Sz.caption,
                        color: isCompleted
                            ? ColorCode.textGrey
                            : ColorCode.lightPurpleBlue,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 6.h),

            // Smooth Animated Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6.r),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, animatedProgress, _) {
                  return LinearProgressIndicator(
                    value: animatedProgress,
                    minHeight: 10.h,
                    backgroundColor: ColorCode.circleButtonBackground,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        ColorCode.greenColor),
                  );
                },
              ),
            ),
            SizedBox(height: 10.h),

            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today_rounded,
                              size: 13.sp, color: ColorCode.textGrey),
                          SizedBox(width: 5.w),
                          Text(_formatShortDate(cleanDate),
                              style:
                              _ts(_Sz.caption, color: ColorCode.textGrey)),
                        ],
                      ),
                      _smallBadge(
                        isCompleted ? 'Completed' : '${daysLeft}d left',
                        isCompleted
                            ? ColorCode.greenColor
                            : ColorCode.whiteColor,
                        isCompleted
                            ? ColorCode.greenColor.withValues(alpha: 0.18)
                            : ColorCode.circleButtonBackground,
                      ),
                      if (!isCompleted && monthlyTarget > 0)
                        _smallBadge(
                          '${controller.formatMoney(monthlyTarget)}/mo',
                          ColorCode.greenColor,
                          ColorCode.greenColor.withValues(alpha: 0.12),
                          icon: Icons.autorenew_rounded,
                        ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => _openRoute(RouteInfo.goal, goal, 'VIEW BUTTON'),
                  borderRadius: BorderRadius.circular(8.r),
                  child: Padding(
                    padding:
                    EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
                    child: Row(
                      children: [
                        Text('View',
                            style: _ts(_Sz.caption, weight: FontWeight.w700)),
                        SizedBox(width: 2.w),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 10.sp, color: ColorCode.primaryColor),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            const Divider(height: 1, color: ColorCode.dividerColor),
            SizedBox(height: 10.h),
            Material(
              color: ColorCode.white14Color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10.r),
              child: InkWell(
                borderRadius: BorderRadius.circular(10.r),
                onTap: () => _openRoute(
                    RouteInfo.deduction, goal, 'MANAGE DEDUCTION BTN'),
                child: Container(
                  height: 40.h,
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.tune_rounded,
                          size: 15.sp, color: ColorCode.whiteColor),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          'Manage Deduction Amount',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(_Sz.small, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildEmptyState(
      BuildContext context, CreateGoalController controller) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 36.h, horizontal: 20.w),
      decoration: BoxDecoration(
        color: ColorCode.darkBlueColor,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: ColorCode.circleButtonBackground),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: const BoxDecoration(
              color: ColorCode.whitebackGround,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.track_changes_rounded,
                size: 44.sp, color: ColorCode.topBlue),
          ),
          SizedBox(height: 16.h),
          Text('No Goals Created Yet',
              textAlign: TextAlign.center,
              style: _ts(_Sz.h2, weight: FontWeight.w700)),
          SizedBox(height: 6.h),
          Text(
            'Set your financial milestones and watch your progress grow.',
            textAlign: TextAlign.center,
            style: _ts(_Sz.body, color: ColorCode.textGrey),
          ),
          SizedBox(height: 20.h),
        ],
      ),
    );
  }

  void _showCreatedGoalDetailsDialog({
    required CreateGoalController controller,
    required String title,
    required String description,
    required double targetAmount,
    required DateTime targetDate,
    required int daysLeft,
    required double monthlyTarget,
    required int deductionDay,
    required Map<String, dynamic> deductionArgs,
  }) {
    Get.dialog(
      barrierDismissible: true,
      Builder(
        builder: (dialogContext) => _scaled(
          dialogContext,
          Dialog(
            insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24.r),
              side: const BorderSide(
                  color: ColorCode.circleButtonBackground, width: 1.2),
            ),
            backgroundColor: ColorCode.headerBackground,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(20.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44.w,
                          height: 44.w,
                          decoration: BoxDecoration(
                            color: ColorCode.greenColor.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: ColorCode.greenColor
                                    .withValues(alpha: 0.45)),
                          ),
                          child: Icon(Icons.check_rounded,
                              color: ColorCode.greenColor, size: 24.sp),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Goal Created',
                                  style: _ts(_Sz.appBar,
                                      weight: FontWeight.w700)),
                              SizedBox(height: 2.h),
                              Text('Review your goal summary below',
                                  style: _ts(_Sz.small,
                                      color: ColorCode.textGrey)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 18.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: ColorCode.darkBlueColor,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(
                            color: ColorCode.circleButtonBackground),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: _ts(_Sz.h2, weight: FontWeight.w700)),
                          if (description.isNotEmpty) ...[
                            SizedBox(height: 4.h),
                            Text(description,
                                style: _ts(_Sz.small,
                                    color: ColorCode.lightPurpleBlue)),
                          ],
                          SizedBox(height: 14.h),
                          const Divider(
                              height: 1,
                              thickness: 1,
                              color: ColorCode.circleButtonBackground),
                          SizedBox(height: 14.h),
                          _summaryDetailRow('Goal Amount',
                              controller.formatMoney(targetAmount),
                              valueColor: ColorCode.whiteColor),
                          SizedBox(height: 10.h),
                          _summaryDetailRow('Monthly Target',
                              '${controller.formatMoney(monthlyTarget)} / mo',
                              valueColor: ColorCode.greenColor),
                          SizedBox(height: 10.h),
                          _summaryDetailRow(
                              'Target Date', _formatShortDate(targetDate),
                              valueColor: ColorCode.whiteColor),
                          SizedBox(height: 10.h),
                          _summaryDetailRow('Days Left',
                              '$daysLeft ${daysLeft == 1 ? "day" : "days"} left',
                              valueColor: ColorCode.cyanColor),
                          SizedBox(height: 10.h),
                          _summaryDetailRow('Deduction Day',
                              'Day $deductionDay of every month',
                              valueColor: ColorCode.lightPurpleBlue),
                        ],
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: ColorCode.darkBlueColor,
                              minimumSize: Size(0, 46.h),
                              side: const BorderSide(
                                  color: ColorCode.circleButtonBackground),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14.r)),
                            ),
                            child: Text('View Goals',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _ts(_Sz.body,
                                    color: ColorCode.textGrey,
                                    weight: FontWeight.w600)),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              Get.toNamed(RouteInfo.deduction,
                                  arguments: deductionArgs);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ColorCode.blue,
                              foregroundColor: ColorCode.whiteColor,
                              elevation: 0,
                              minimumSize: Size(0, 46.h),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14.r)),
                            ),
                            child: Text('Set Deduction',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _ts(_Sz.body, weight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryDetailRow(String label, String value,
      {Color valueColor = ColorCode.whiteColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(label, style: _ts(_Sz.small, color: ColorCode.textGrey)),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            softWrap: true,
            style: _ts(_Sz.body, color: valueColor, weight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Text(label, style: _ts(_Sz.small, weight: FontWeight.w700)),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    IconData? icon,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: _ts(_Sz.body, color: ColorCode.textGrey),
      prefixIcon: icon != null
          ? Icon(icon, color: ColorCode.greenColor, size: 19.sp)
          : null,
      prefixText: prefixText,
      prefixStyle: _ts(_Sz.h2,
          color: ColorCode.greenColor, weight: FontWeight.w700),
      filled: true,
      fillColor: ColorCode.fieldColor,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: ColorCode.circleButtonBackground),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: ColorCode.circleButtonBackground),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: ColorCode.greenColor, width: 1.5),
      ),
    );
  }

  Widget _presetChip(String label, VoidCallback onTap, bool isSelected) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected
              ? ColorCode.greenColor.withValues(alpha: 0.18)
              : ColorCode.fieldColor,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isSelected
                ? ColorCode.greenColor
                : ColorCode.circleButtonBackground,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: _ts(_Sz.caption,
              color: isSelected ? ColorCode.greenColor : ColorCode.textGrey,
              weight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _chipRow(List<Widget> chips) {
    final List<Widget> spaced = [];
    for (int i = 0; i < chips.length; i++) {
      if (i > 0) spaced.add(SizedBox(width: 6.w));
      spaced.add(chips[i]);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(children: spaced),
    );
  }

  Widget _closeButton(VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.all(6.w),
        decoration: const BoxDecoration(
          color: ColorCode.circleButtonBackground,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.close_rounded,
            size: 18.sp, color: ColorCode.whiteColor),
      ),
    );
  }

  Widget _spinner({Color color = ColorCode.whiteColor}) => SizedBox(
    width: 18.w,
    height: 18.w,
    child: CircularProgressIndicator(color: color, strokeWidth: 2),
  );

  void _openDatePickerSheet(
      BuildContext context,
      CreateGoalController controller,
      StateSetter setParentDialogState,
      ) {
    final sheetNow = DateTime.now();
    final sheetToday = DateTime(sheetNow.year, sheetNow.month, sheetNow.day);
    final DateTime lastAllowed = sheetToday.add(const Duration(days: 365 * 10));

    DateTime tempSelected = controller.selectedTargetDate.isAfter(sheetToday)
        ? _dateOnly(controller.selectedTargetDate)
        : sheetToday.add(const Duration(days: 90));
    if (tempSelected.isAfter(lastAllowed)) tempSelected = lastAllowed;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return _scaled(
          sheetContext,
          StatefulBuilder(
            builder: (context, setSheetState) {
              final int days = _calculateDaysLeft(tempSelected);
              final int months = _calculateMonths(tempSelected);
              final String dateStr = _formatShortDate(tempSelected);

              Widget preset(String label, int addMonths) {
                return _presetChip(label, () {
                  HapticFeedback.selectionClick();
                  setSheetState(() {
                    tempSelected = _addMonths(sheetToday, addMonths);
                  });
                }, months == addMonths);
              }

              return Container(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                decoration: BoxDecoration(
                  color: ColorCode.headerBackground,
                  borderRadius:
                  BorderRadius.vertical(top: Radius.circular(28.r)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: ColorCode.circleButtonBackground,
                          borderRadius: BorderRadius.circular(3.r),
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Select Target Date',
                              style: _ts(_Sz.appBar, weight: FontWeight.w700)),
                          _closeButton(() => Navigator.pop(sheetContext)),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 14.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color: ColorCode.greenColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                              color:
                              ColorCode.greenColor.withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.event_available_rounded,
                                color: ColorCode.greenColor, size: 20.sp),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(dateStr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _ts(_Sz.h2, weight: FontWeight.w800)),
                            ),
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 8.w, vertical: 3.h),
                              decoration: BoxDecoration(
                                color: ColorCode.fieldColor,
                                borderRadius: BorderRadius.circular(8.r),
                                border: Border.all(
                                    color: ColorCode.greenColor
                                        .withValues(alpha: 0.6)),
                              ),
                              child: Text('$months mo left ($days days)',
                                  style: _ts(_Sz.caption,
                                      color: ColorCode.greenColor,
                                      weight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _chipRow([
                        preset('3 Months', 3),
                        preset('6 Months', 6),
                        preset('1 Year', 12),
                        preset('2 Years', 24),
                        preset('5 Years', 60),
                      ]),
                      SizedBox(height: 10.h),
                      Theme(
                        data: Theme.of(context).copyWith(
                          textTheme: Theme.of(context)
                              .textTheme
                              .apply(fontFamily: _kFont),
                          colorScheme: const ColorScheme.dark(
                            primary: ColorCode.greenColor,
                            onPrimary: ColorCode.whiteColor,
                            surface: ColorCode.headerBackground,
                            onSurface: ColorCode.whiteColor,
                          ),
                        ),
                        child: SizedBox(
                          height: 300,
                          child: CalendarDatePicker(
                            initialDate: tempSelected.isBefore(sheetToday)
                                ? sheetToday
                                : tempSelected,
                            firstDate: sheetToday,
                            lastDate: lastAllowed,
                            onDateChanged: (DateTime newDate) {
                              HapticFeedback.selectionClick();
                              setSheetState(() {
                                tempSelected = newDate;
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      SizedBox(
                        width: double.infinity,
                        height: 48.h,
                        child: ElevatedButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            setParentDialogState(() {
                              controller.selectedTargetDate = tempSelected;
                            });
                            Navigator.pop(sheetContext);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorCode.greenColorGoal,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r)),
                          ),
                          child: Text('Confirm Target Date',
                              style: _ts(_Sz.h2, weight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showCreateGoalDialog(
      BuildContext context,
      CreateGoalController controller,
      ) {
    controller.resetCreateGoalForm();
    bool isLoading = false;
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (controller.selectedTargetDate.isBefore(today)) {
      controller.selectedTargetDate = today.add(const Duration(days: 90));
    }
    Get.dialog(
      barrierDismissible: false,
      StatefulBuilder(
        builder: (context, setDialogState) {
          final int totalDays = _calculateDaysLeft(controller.selectedTargetDate);
          final int totalMonths = _calculateMonths(controller.selectedTargetDate);

          String formatVal(num val) {
            final str = val.round().toString();
            if (str.length <= 3) return str;
            String res = '';
            int cnt = 0;
            for (int i = str.length - 1; i >= 0; i--) {
              if (cnt == 3 || (cnt > 3 && (cnt - 3) % 2 == 0)) {
                res = ',$res';
              }
              res = str[i] + res;
              cnt++;
            }
            return res;
          }

          final String symbol = controller.currencySymbol;
          Widget amountRow() {
            return ListenableBuilder(
              listenable: controller.newGoalTargetController,
              builder: (_, _) {
                final num amount = num.tryParse(
                    controller.newGoalTargetController.text.trim()) ??
                    0;
                Widget chip(String label, int value) {
                  return _presetChip(label, () {
                    HapticFeedback.selectionClick();
                    controller.newGoalTargetController.text = value.toString();
                  }, amount == value);
                }

                return _chipRow([
                  chip('$symbol 25,000', 25000),
                  chip('$symbol 50,000 (50k)', 50000),
                  chip('$symbol 1,00,000 (1L)', 100000),
                  chip('$symbol 2,00,000 (2L)', 200000),
                  chip('$symbol 5,00,000 (5L)', 500000),
                ]);
              },
            );
          }

          Widget dayChips() {
            return SizedBox(
              height: 40,
              child: ListenableBuilder(
                listenable: controller.deductionDayController,
                builder: (_, _) {
                  final String current =
                  controller.deductionDayController.text.trim();
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: 28,
                    separatorBuilder: (_, _) => SizedBox(width: 6.w),
                    itemBuilder: (_, index) {
                      final int day = index + 1;
                      return Center(
                        child: _presetChip('Day $day', () {
                          HapticFeedback.selectionClick();
                          controller.deductionDayController.text =
                              day.toString();
                        }, current == day.toString()),
                      );
                    },
                  );
                },
              ),
            );
          }

          Widget dateChip(String label, int addMonths) {
            return _presetChip(label, () {
              HapticFeedback.selectionClick();
              final DateTime n = DateTime.now();
              setDialogState(() {
                controller.selectedTargetDate =
                    _addMonths(DateTime(n.year, n.month, n.day), addMonths);
              });
            }, totalMonths == addMonths);
          }

          Future<void> submit() async {
            HapticFeedback.lightImpact();

            final String name = controller.newGoalTitleController.text.trim();
            final String desc = controller.newGoalDescController.text.trim();
            final num targetAmt =
                num.tryParse(controller.newGoalTargetController.text.trim()) ??
                    0;

            final DateTime chosenTargetDate =
            _dateOnly(controller.selectedTargetDate);

            final String formattedDate =
                '${chosenTargetDate.day.toString().padLeft(2, '0')}-${chosenTargetDate.month.toString().padLeft(2, '0')}-${chosenTargetDate.year}';

            final int deductionDay =
                int.tryParse(controller.deductionDayController.text.trim()) ??
                    5;
            if (name.isEmpty || targetAmt <= 0) {
              Utils.showToast(
                  'Please enter goal name and target amount', context);
              return;
            }

            if (deductionDay < 1 || deductionDay > 28) {
              Utils.showToast(
                  'Please enter a valid deduction day (1-28)', context);
              return;
            }

            if (context.mounted) {
              setDialogState(() => isLoading = true);
            }

            try {
              final Map<String, dynamic>? response = await CreateGoalApi(
                context,
                controller,
                goalName: name,
                description: desc,
                targetAmount: targetAmt,
                deductionDay: deductionDay,
                targetDate: formattedDate,
              );

              if (response != null) {
                final dynamic rawData = response['data'] ?? response;
                final Map<String, dynamic> data = (rawData is Map)
                    ? Map<String, dynamic>.from(rawData)
                    : <String, dynamic>{};

                final String newId =
                (data['id'] ?? data['_id'] ?? data['savingGoalId'] ?? '')
                    .toString()
                    .trim();

                final String finalTitle =
                (data['name'] ?? data['goalName'] ?? data['title'] ?? name)
                    .toString()
                    .trim();
                final String finalDesc =
                (data['description'] ?? data['desc'] ?? desc)
                    .toString()
                    .trim();
                final double finalAmount =
                    double.tryParse((data['targetAmount'] ?? '').toString()) ??
                        targetAmt.toDouble();
                final double finalSaved = double.tryParse(
                  (data['savedAmount'] ?? data['currentAmount'] ?? '0')
                      .toString(),
                ) ??
                    0.0;
                final DateTime finalTargetDate =
                _parseFlexibleDate(data['targetDate'], chosenTargetDate);
                final String finalStatus =
                (data['status'] ?? controller.selectedStatus)
                    .toString()
                    .trim();

                final int calculatedMonths = _calculateMonths(finalTargetDate);
                final int daysLeft = _calculateDaysLeft(finalTargetDate);
                final double calculatedMonthly =
                _calculateMonthlyTarget(finalAmount, calculatedMonths);

                final double? apiMonthly = double.tryParse(
                    (data['monthlyTargetAmount'] ?? '').toString());
                final double finalMonthlyTarget =
                (apiMonthly != null && apiMonthly > 0)
                    ? apiMonthly.roundToDouble()
                    : calculatedMonthly;

                final double? apiPercentage = double.tryParse(
                    (data['monthlyTargetPercentage'] ?? '').toString());
                final double finalPercentage =
                (apiPercentage != null && apiPercentage > 0)
                    ? apiPercentage
                    : double.parse(
                    (100.0 / calculatedMonths).toStringAsFixed(2));

                final int? apiDeductionDay =
                int.tryParse((data['deductionDay'] ?? '').toString());
                final int finalDeductionDay =
                (apiDeductionDay != null && apiDeductionDay > 0)
                    ? apiDeductionDay
                    : deductionDay;

                final int? apiTotalMonths =
                int.tryParse((data['totalMonths'] ?? '').toString());
                final int finalTotalMonths =
                (apiTotalMonths != null && apiTotalMonths > 0)
                    ? apiTotalMonths
                    : calculatedMonths;

                controller.createNewGoal(
                  id: newId.isNotEmpty ? newId : null,
                  title: finalTitle,
                  desc: finalDesc,
                  amount: finalAmount,
                  targetDate: finalTargetDate,
                  status: finalStatus,
                  closeDialog: true,
                );

                int createdIdx = newId.isNotEmpty
                    ? controller.goalsList.indexWhere((g) => g.id == newId)
                    : -1;
                if (createdIdx == -1 && controller.goalsList.isNotEmpty) {
                  createdIdx = controller.goalsList.lastIndexWhere(
                        (g) =>
                    g.title == finalTitle && g.targetAmount == finalAmount,
                  );
                }
                if (createdIdx != -1) {
                  final createdGoal = controller.goalsList.removeAt(createdIdx);
                  createdGoal.title = finalTitle;
                  createdGoal.description = finalDesc;
                  createdGoal.targetAmount = finalAmount;
                  createdGoal.savedAmount = finalSaved;
                  createdGoal.targetDate = finalTargetDate;
                  createdGoal.status = finalStatus;
                  controller.goalsList.insert(0, createdGoal);
                  controller.update();
                }

                final Map<String, dynamic> deductionArgs = {
                  'savingGoalId': newId,
                  'id': newId,
                  'name': finalTitle,
                  'title': finalTitle,
                  'description': finalDesc,
                  'desc': finalDesc,
                  'targetAmount': finalAmount,
                  'savedAmount': finalSaved,
                  'monthlyTargetAmount': finalMonthlyTarget,
                  'monthlyAmount': finalMonthlyTarget,
                  'monthlyTarget': finalMonthlyTarget,
                  'monthlyTargetPercentage': finalPercentage,
                  'deductionDay': finalDeductionDay,
                  'totalMonths': finalTotalMonths,
                  'targetDate': finalTargetDate.toIso8601String(),
                  'status': finalStatus,
                  'isAutoSplit': data['isAutoSplit'] ?? false,
                  'data': data,
                };

                _showCreatedGoalDetailsDialog(
                  controller: controller,
                  title: finalTitle,
                  description: finalDesc,
                  targetAmount: finalAmount,
                  targetDate: finalTargetDate,
                  daysLeft: daysLeft,
                  monthlyTarget: finalMonthlyTarget,
                  deductionDay: finalDeductionDay,
                  deductionArgs: deductionArgs,
                );
              }
            } catch (e) {
              debugPrint('Error creating goal: $e');
              if (context.mounted) {
                Utils.showToast(
                    'Something went wrong. Please try again.', context);
              }
            } finally {
              if (context.mounted) {
                setDialogState(() => isLoading = false);
              }
            }
          }

          final double screenHeight = MediaQuery.sizeOf(context).height;

          return _scaled(
            context,
            PopScope(
              canPop: !isLoading,
              child: Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  side: const BorderSide(
                      color: ColorCode.circleButtonBackground),
                ),
                backgroundColor: ColorCode.headerBackground,
                clipBehavior: Clip.antiAlias,
                insetPadding:
                EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 520,
                    maxHeight: screenHeight * 0.90,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AbsorbPointer(
                        absorbing: isLoading,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                              horizontal: 20.w, vertical: 20.h),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(10.w),
                                    decoration: BoxDecoration(
                                      color: ColorCode.greenColor
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(14.r),
                                      border: Border.all(
                                          color: ColorCode.whiteColor
                                              .withValues(alpha: 0.5)),
                                    ),
                                    child: Icon(Icons.savings_rounded,
                                        color: ColorCode.whiteColor,
                                        size: 24.sp),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text('Create Savings Goal',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _ts(_Sz.appBar,
                                                weight: FontWeight.w700)),
                                        SizedBox(height: 2.h),
                                        Text(
                                          'Set target, date & monthly schedule',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: _ts(_Sz.caption,
                                              color: ColorCode.textGrey),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  _closeButton(isLoading
                                      ? null
                                      : () {
                                    HapticFeedback.selectionClick();
                                    Get.back();
                                  }),
                                ],
                              ),
                              SizedBox(height: 20.h),
                              _fieldLabel('Goal Name *'),
                              TextField(
                                enabled: !isLoading,
                                controller: controller.newGoalTitleController,
                                textCapitalization: TextCapitalization.words,
                                cursorColor: ColorCode.greenColor,
                                style: _ts(_Sz.body, weight: FontWeight.w600),
                                decoration: _inputDecoration(
                                  hint:
                                  'e.g., Emergency Vault, New Car, Vacation',
                                  icon: Icons.bookmark_outline_rounded,
                                ),
                              ),
                              SizedBox(height: 16.h),
                              _fieldLabel('Goal Description (Optional)'),
                              TextField(
                                enabled: !isLoading,
                                controller: controller.newGoalDescController,
                                maxLines: 2,
                                textCapitalization:
                                TextCapitalization.sentences,
                                cursorColor: ColorCode.greenColor,
                                style: _ts(_Sz.body),
                                decoration: _inputDecoration(
                                  hint: 'e.g., Down payment by end of year',
                                  icon: Icons.notes_rounded,
                                ),
                              ),
                              SizedBox(height: 10.h),
                              _fieldLabel('Taget AMount *'),
                              TextField(
                                enabled: !isLoading,
                                controller: controller.newGoalTargetController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(12),
                                ],
                                cursorColor: ColorCode.greenColor,
                                style: _ts(_Sz.h2, weight: FontWeight.w700),
                                decoration: _inputDecoration(
                                  hint: '100000',
                                  prefixText: '$symbol ',
                                ),
                              ),
                              SizedBox(height: 18.h),
                              amountRow(),
                              SizedBox(height: 18.h),
                              _fieldLabel('Monthly Deduction Day * (1 - 28)'),
                              TextField(
                                enabled: !isLoading,
                                controller: controller.deductionDayController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(2),
                                ],
                                onChanged: (val) {
                                  final d = int.tryParse(val) ?? 0;
                                  if (d > 28) {
                                    controller.deductionDayController.text =
                                    '28';
                                    controller.deductionDayController
                                        .selection =
                                    const TextSelection.collapsed(
                                        offset: 2);
                                  }
                                },
                                cursorColor: ColorCode.greenColor,
                                style: _ts(_Sz.h2, weight: FontWeight.w700),
                                decoration: _inputDecoration(
                                  hint: 'e.g., 5',
                                  icon: Icons.calendar_today_rounded,
                                ),
                              ),
                              SizedBox(height: 10.h),
                              dayChips(),
                              SizedBox(height: 18.h),
                              Row(
                                children: [
                                  Expanded(
                                    child:
                                    _fieldLabel('Target Completion Date *'),
                                  ),
                                  SizedBox(width: 8.w),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 8.w, vertical: 3.h),
                                    margin: EdgeInsets.only(bottom: 6.h),
                                    decoration: BoxDecoration(
                                      color: ColorCode.greenColor
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8.r),
                                      border: Border.all(
                                          color: ColorCode.greenColor
                                              .withValues(alpha: 0.6)),
                                    ),
                                    child: Text(
                                      '$totalMonths mo left ($totalDays days)',
                                      style: _ts(_Sz.caption,
                                          color: ColorCode.greenColor,
                                          weight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              Material(
                                color: ColorCode.fieldColor,
                                borderRadius: BorderRadius.circular(14.r),
                                child: InkWell(
                                  onTap: isLoading
                                      ? null
                                      : () {
                                    HapticFeedback.selectionClick();
                                    _openDatePickerSheet(context,
                                        controller, setDialogState);
                                  },
                                  borderRadius: BorderRadius.circular(14.r),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 14.w, vertical: 12.h),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14.r),
                                      border: Border.all(
                                          color: ColorCode
                                              .circleButtonBackground),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: EdgeInsets.all(8.w),
                                          decoration: BoxDecoration(
                                            color: ColorCode.greenColor
                                                .withValues(alpha: 0.15),
                                            borderRadius:
                                            BorderRadius.circular(10.r),
                                          ),
                                          child: Icon(
                                              Icons.calendar_month_rounded,
                                              color: ColorCode.greenColor,
                                              size: 20.sp),
                                        ),
                                        SizedBox(width: 12.w),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                            children: [
                                              Text('Target Date',
                                                  style: _ts(_Sz.caption,
                                                      color: ColorCode.textGrey,
                                                      weight: FontWeight.w600)),
                                              SizedBox(height: 2.h),
                                              Text(
                                                _formatShortDate(controller
                                                    .selectedTargetDate),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: _ts(_Sz.h2,
                                                    weight: FontWeight.w800),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 10.w, vertical: 6.h),
                                          decoration: BoxDecoration(
                                            color: ColorCode
                                                .circleButtonBackground,
                                            borderRadius:
                                            BorderRadius.circular(8.r),
                                            border: Border.all(
                                                color: ColorCode.white14Color
                                                    .withValues(alpha: 0.5)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text('Change',
                                                  style: _ts(_Sz.small,
                                                      color: ColorCode
                                                          .white14Color,
                                                      weight: FontWeight.w700)),
                                              SizedBox(width: 4.w),
                                              Icon(Icons.edit_calendar_rounded,
                                                  size: 13.sp,
                                                  color: ColorCode.greenColor),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: 8.h),
                              _chipRow([
                                dateChip('1 Month', 1),
                                dateChip('3 Months', 3),
                                dateChip('6 Months', 6),
                                dateChip('1 Year', 12),
                                dateChip('2 Years', 24),
                                dateChip('5 Years', 60),
                              ]),
                              SizedBox(height: 18.h),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 1,
                                    child: OutlinedButton(
                                      onPressed: isLoading
                                          ? null
                                          : () {
                                        HapticFeedback.selectionClick();
                                        Get.back();
                                      },
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: Size(0, 48.h),
                                        side: const BorderSide(
                                            color: ColorCode
                                                .circleButtonBackground),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(14.r)),
                                      ),
                                      child: Text('Cancel',
                                          style: _ts(_Sz.body,
                                              color: ColorCode.textGrey,
                                              weight: FontWeight.w600)),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    flex: 2,
                                    child: ElevatedButton(
                                      onPressed: isLoading ? null : submit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                        ColorCode.greenColorGoal,
                                        disabledBackgroundColor: ColorCode
                                            .greenColorGoal
                                            .withValues(alpha: 0.7),
                                        disabledForegroundColor:
                                        ColorCode.whiteColor,
                                        elevation: 0,
                                        minimumSize: Size(0, 48.h),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(14.r)),
                                      ),
                                      child: isLoading
                                          ? _spinner()
                                          : ListenableBuilder(
                                        listenable: controller
                                            .newGoalTargetController,
                                        builder: (_, _) {
                                          final num amt = num.tryParse(
                                              controller
                                                  .newGoalTargetController
                                                  .text
                                                  .trim()) ??
                                              0;
                                          final double monthlyPace =
                                          _calculateMonthlyTarget(
                                              amt.toDouble(),
                                              totalMonths);
                                          return FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              monthlyPace > 0
                                                  ? 'Create Goal • $symbol${formatVal(monthlyPace)}/mo'
                                                  : 'Create Goal',
                                              maxLines: 1,
                                              style: _ts(_Sz.body,
                                                  weight:
                                                  FontWeight.w700),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isLoading)
                        Positioned.fill(
                          child: Container(
                            color: ColorCode.backgroundColor
                                .withValues(alpha: 0.55),
                            child: const Center(
                              child: CircularProgressIndicator(
                                  color: ColorCode.greenColor),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDeleteConfirmDialog(
      BuildContext context,
      CreateGoalController controller,
      GoalModel goal,
      int index,
      ) {
    bool isDeleting = false;

    Get.dialog(
      barrierDismissible: false,
      StatefulBuilder(
        builder: (context, setDialogState) {
          return _scaled(
            context,
            PopScope(
              canPop: !isDeleting,
              child: Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22.r),
                  side: const BorderSide(
                      color: ColorCode.circleButtonBackground),
                ),
                backgroundColor: ColorCode.headerBackground,
                clipBehavior: Clip.antiAlias,
                insetPadding:
                EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AbsorbPointer(
                        absorbing: isDeleting,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(22.w),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: EdgeInsets.all(14.w),
                                decoration: BoxDecoration(
                                  color:
                                  ColorCode.redColor.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.delete_outline_rounded,
                                    color: ColorCode.redColor, size: 36.sp),
                              ),
                              SizedBox(height: 16.h),
                              Text(
                                'Delete "${goal.title}"?',
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: _ts(_Sz.h2, weight: FontWeight.w800),
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                'Are you sure you want to delete this goal?',
                                textAlign: TextAlign.center,
                                style: _ts(_Sz.body,
                                    color: ColorCode.textGrey, height: 1.4),
                              ),
                              SizedBox(height: 22.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed:
                                      isDeleting ? null : () => Get.back(),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: Size(0, 46.h),
                                        side: const BorderSide(
                                            color: ColorCode
                                                .circleButtonBackground),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(12.r)),
                                      ),
                                      child: Text('Cancel',
                                          style: _ts(_Sz.body,
                                              color: ColorCode.textGrey,
                                              weight: FontWeight.w600)),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: isDeleting
                                          ? null
                                          : () async {
                                        setDialogState(
                                                () => isDeleting = true);
                                        try {
                                          final bool isSuccess =
                                          await deleteGoalApi(
                                            context,
                                            controller,
                                            goal.id,
                                          );
                                          if (isSuccess) {
                                            controller.goalsList
                                                .removeWhere((g) =>
                                            g.id == goal.id);
                                            controller.update();
                                            Get.back();
                                          } else if (context.mounted) {
                                            setDialogState(
                                                    () => isDeleting = false);
                                          }
                                        } catch (e) {
                                          debugPrint(
                                              'Delete goal error: $e');
                                          if (context.mounted) {
                                            setDialogState(
                                                    () => isDeleting = false);
                                          }
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: ColorCode.redColor,
                                        disabledBackgroundColor: ColorCode
                                            .redColor
                                            .withValues(alpha: 0.7),
                                        disabledForegroundColor:
                                        ColorCode.whiteColor,
                                        elevation: 0,
                                        minimumSize: Size(0, 46.h),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(12.r)),
                                      ),
                                      child: isDeleting
                                          ? _spinner()
                                          : Text('Delete',
                                          style: _ts(_Sz.body,
                                              weight: FontWeight.w700)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isDeleting)
                        Positioned.fill(
                          child: Container(
                            color: ColorCode.backgroundColor
                                .withValues(alpha: 0.55),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: ColorCode.redColor,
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
        },
      ),
    );
  }
}

class _ClampedText extends StatelessWidget {
  final Widget child;

  const _ClampedText({required this.child});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.85,
      maxScaleFactor: 1.15,
      child: child,
    );
  }
}