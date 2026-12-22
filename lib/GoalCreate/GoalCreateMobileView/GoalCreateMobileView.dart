import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/GoalCreate/GoalCreateController.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';

const String _kFont = 'GTWalsheimPro';

TextStyle _ts(
    double size, {
      Color color = ColorCode.whiteColor,
      FontWeight weight = FontWeight.w500,
    }) =>
    TextStyle(
      fontFamily: _kFont,
      fontSize: size,
      color: color,
      fontWeight: weight,
    );

class GoalCreateMobileView extends GetView<GoalCreateController> {
  const GoalCreateMobileView({super.key});

  static const List<Map<String, dynamic>> _quickAmounts = [
    {'label': '25,000', 'value': 25000},
    {'label': '50,000 (50k)', 'value': 50000},
    {'label': '1,00,000 (1L)', 'value': 100000},
    {'label': '2,00,000 (2L)', 'value': 200000},
    {'label': '5,00,000 (5L)', 'value': 500000},
  ];

  static const List<Map<String, dynamic>> _quickDurations = [
    {'label': '1 Month', 'months': 1},
    {'label': '3 Months', 'months': 3},
    {'label': '6 Months', 'months': 6},
    {'label': '1 Year', 'months': 12},
    {'label': '2 Years', 'months': 24},
    {'label': '5 Years', 'months': 60},
  ];

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _addMonths(DateTime date, int monthsToAdd) {
    final int totalMonths = (date.year * 12 + (date.month - 1)) + monthsToAdd;
    final int year = totalMonths ~/ 12;
    final int month = (totalMonths % 12) + 1;
    final int lastDayOfTargetMonth = DateTime(year, month + 1, 0).day;
    final int day = min(date.day, lastDayOfTargetMonth);
    return DateTime(year, month, day);
  }

  static int _calculateDaysLeft(DateTime targetDate) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime target = _dateOnly(targetDate);
    final int diff = target.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }

  static int _calculateMonths(DateTime targetDate) {
    final DateTime now = DateTime.now();
    final int months =
        ((targetDate.year - now.year) * 12) + (targetDate.month - now.month);
    if (months <= 0) {
      return _calculateDaysLeft(targetDate) > 0 ? 1 : 0;
    }
    return months;
  }

  static double _calculateMonthlyTarget(double amount, int months) {
    if (amount <= 0) return 0;
    final int safeMonths = months <= 0 ? 1 : months;
    return (amount / safeMonths).roundToDouble();
  }

  static String _formatVal(num val) {
    final String str = val.round().toString();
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

  static String _formatShortDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static void showCreatedGoalDetailsDialog({
    required GoalCreateController controller,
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
        builder: (dialogContext) => Dialog(
          insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
            side: const BorderSide(
              color: ColorCode.circleButtonBackground,
              width: 1.2,
            ),
          ),
          backgroundColor: ColorCode.headerBackground,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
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
                            color: ColorCode.greenColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: ColorCode.greenColor,
                          size: 24.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Goal Created',
                              style: _ts(
                                18.sp,
                                color: ColorCode.whiteColor,
                                weight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'Review your goal summary below',
                              style: _ts(12.sp, color: ColorCode.textGrey),
                            ),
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
                        color: ColorCode.circleButtonBackground,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: _ts(
                            16.sp,
                            color: ColorCode.whiteColor,
                            weight: FontWeight.w700,
                          ),
                        ),
                        if (description.isNotEmpty) ...[
                          SizedBox(height: 4.h),
                          Text(
                            description,
                            style: _ts(
                              12.sp,
                              color: ColorCode.lightPurpleBlue,
                            ),
                          ),
                        ],
                        SizedBox(height: 14.h),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: ColorCode.circleButtonBackground,
                        ),
                        SizedBox(height: 14.h),
                        _summaryDetailRow(
                          'Goal Amount',
                          controller.formatMoney(targetAmount),
                          valueColor: ColorCode.whiteColor,
                        ),
                        SizedBox(height: 10.h),
                        _summaryDetailRow(
                          'Monthly Target',
                          '${controller.formatMoney(monthlyTarget)} / mo',
                          valueColor: ColorCode.greenColor,
                        ),
                        SizedBox(height: 10.h),
                        _summaryDetailRow(
                          'Target Date',
                          _formatShortDate(targetDate),
                          valueColor: ColorCode.whiteColor,
                        ),
                        SizedBox(height: 10.h),
                        _summaryDetailRow(
                          'Days Left',
                          '$daysLeft ${daysLeft == 1 ? "day" : "days"} left',
                          valueColor: ColorCode.cyanColor,
                        ),
                        SizedBox(height: 10.h),
                        _summaryDetailRow(
                          'Deduction Day',
                          'Day $deductionDay of every month',
                          valueColor: ColorCode.lightPurpleBlue,
                        ),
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
                              color: ColorCode.circleButtonBackground,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: Text(
                            'View Goals',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(
                              14.sp,
                              color: ColorCode.textGrey,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            Get.toNamed(
                              RouteInfo.deduction,
                              arguments: deductionArgs,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorCode.blue,
                            foregroundColor: ColorCode.whiteColor,
                            elevation: 0,
                            minimumSize: Size(0, 46.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: Text(
                            'Set Deduction',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(
                              14.sp,
                              color: ColorCode.whiteColor,
                              weight: FontWeight.w700,
                            ),
                          ),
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
    );
  }

  static Widget _summaryDetailRow(
      String label,
      String value, {
        Color valueColor = ColorCode.whiteColor,
      }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: _ts(
            12.sp,
            color: ColorCode.textGrey,
            weight: FontWeight.w500,
          ),
        ),
        SizedBox(width: 12.w),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _ts(
              13.sp,
              color: valueColor,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    final GoalCreateController c = Get.isRegistered<GoalCreateController>()
        ? Get.find<GoalCreateController>()
        : Get.put(GoalCreateController());

    return GetBuilder<GoalCreateController>(
      id: 'loading',
      builder: (_) => PopScope(
        canPop: !c.isLoading,
        child: Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          body: SafeArea(
            child: Stack(
              children: [
                AbsorbPointer(
                  absorbing: c.isLoading,
                  child: Column(
                    children: [
                      _buildTopBar(c),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                          child: Form(
                            key: c.formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                RepaintBoundary(
                                  child: _buildLivePreviewCard(c),
                                ),
                                SizedBox(height: 18.h),
                                const _FieldLabel(text: 'Goal Name *'),
                                TextFormField(
                                  enabled: !c.isLoading,
                                  maxLength: 15,
                                  controller: c.GoalNameController,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  cursorColor: ColorCode.greenColor,
                                  style: _ts(14.sp, weight: FontWeight.w600),
                                  decoration: _inputDecoration(
                                    hint: 'e.g., Emergency Vault, Europe Trip',
                                    icon: Icons.bookmark_outline_rounded,
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Please enter a goal name';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 12.h),
                                const _FieldLabel(text: 'Goal Description *'),
                                TextFormField(
                                  enabled: !c.isLoading,
                                  controller: c.DescriptionController,
                                  minLines: 1,
                                  maxLines: 3,
                                  textCapitalization:
                                  TextCapitalization.sentences,
                                  cursorColor: ColorCode.greenColor,
                                  style: _ts(14.sp),
                                  decoration: _inputDecoration(
                                    hint: 'e.g., Down payment by end of year',
                                    icon: Icons.notes_rounded,
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Please enter a description';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 16.h),
                                const _FieldLabel(text: 'Target Amount *'),
                                TextFormField(
                                  enabled: !c.isLoading,
                                  controller: c.targetAmountController,
                                  keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d*\.?\d{0,2}'),
                                    ),
                                    LengthLimitingTextInputFormatter(12),
                                  ],
                                  textInputAction: TextInputAction.next,
                                  cursorColor: ColorCode.greenColor,
                                  style: _ts(16.sp, weight: FontWeight.w700),
                                  decoration: _inputDecoration(
                                    hint: '100000',
                                    prefixText: '${c.currencySymbol} ',
                                  ),
                                  validator: (val) {
                                    final double? parsed =
                                    double.tryParse((val ?? '').trim());
                                    if (parsed == null || parsed <= 0) {
                                      return 'Enter a valid target amount';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 12.h),
                                _buildAmountChips(c),
                                SizedBox(height: 18.h),
                                const _FieldLabel(
                                  text: 'Monthly Deduction Day * (1 - 28)',
                                ),
                                TextFormField(
                                  enabled: !c.isLoading,
                                  controller: c.deductionDayController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(2),
                                  ],
                                  onChanged: (val) {
                                    final int d = int.tryParse(val) ?? 0;
                                    if (d > 28) {
                                      c.deductionDayController.text = '28';
                                      c.deductionDayController.selection =
                                      const TextSelection.collapsed(
                                        offset: 2,
                                      );
                                    }
                                  },
                                  cursorColor: ColorCode.greenColor,
                                  style: _ts(16.sp, weight: FontWeight.w700),
                                  decoration: _inputDecoration(
                                    hint: 'e.g., 5',
                                    icon: Icons.calendar_today_rounded,
                                  ),
                                  validator: (val) {
                                    final int? day =
                                    int.tryParse((val ?? '').trim());
                                    if (day == null || day < 1 || day > 28) {
                                      return 'Enter day (1-28)';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 10.h),
                                _buildDayChips(c),
                                SizedBox(height: 18.h),
                                GetBuilder<GoalCreateController>(
                                  id: 'date',
                                  builder: (_) =>
                                      _buildTargetDateSection(context, c),
                                ),
                                SizedBox(height: 22.h),
                                _buildBottomButtons(context, c),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (c.isLoading)
                  Positioned.fill(
                    child: Container(
                      color: ColorCode.backgroundColor.withValues(alpha: 0.55),
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: ColorCode.greenColor,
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

    Widget _buildTopBar(GoalCreateController c) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 15.h, 16.w, 10.h),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: c.isLoading
                ? null
                : () {
              HapticFeedback.selectionClick();
              Get.back();
            },
            child: Container(
              height: 40.h,
              width: 40.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ColorCode.white,
              ),
              child: Image.asset('Assets/Backicon.webp'),
            ),
          ),
          SizedBox(width: 40.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Savings Goal',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(17.sp, weight: FontWeight.w700),
                ),
                SizedBox(height: 1.h),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLivePreviewCard(GoalCreateController c) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorCode.fieldColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width:48.w,
                height:48.h,
                padding: EdgeInsets.all(4.w),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                color: ColorCode.transparent,
                ),
                child: Image.asset(
                  'Assets/Coin.webp',
                  width: 48.w,
                  height: 38.w,
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: c.GoalNameController,
                  builder: (_, val, _) {
                    final String title = val.text.trim().isNotEmpty
                        ? val.text.trim()
                        : 'Your Saving Goal';
                    return Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(16.sp, weight: FontWeight.w700),
                    );
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            'Target Amount',
            style: _ts(11.sp, color: ColorCode.textGrey),
          ),
          SizedBox(height: 2.h),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: c.targetAmountController,
            builder: (_, val, _) {
              final String rawAmt = val.text.trim();
              final String amountText = rawAmt.isNotEmpty
                  ? '${c.currencySymbol} $rawAmt'
                  : '${c.currencySymbol} 0';
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amountText,
                  style: _ts(
                    24.sp,
                    color: ColorCode.whiteColor,
                    weight: FontWeight.w800,
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: c.deductionDayController,
                builder: (_, val, _) {
                  final String dayText = val.text.trim().isNotEmpty
                      ? 'Day ${val.text.trim()} / mo'
                      : 'Monthly Day -';
                  return _PreviewPill(
                    icon: Icons.event_repeat_rounded,
                    text: dayText,
                  );
                },
              ),
              GetBuilder<GoalCreateController>(
                id: 'date',
                builder: (_) {
                  final String dateText = c.selectedTargetDate != null
                      ? _formatShortDate(c.selectedTargetDate!)
                      : 'Target Date -';
                  return _PreviewPill(
                    icon: Icons.calendar_today_rounded,
                    text: dateText,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmountChips(GoalCreateController c) {
    final String symbol = c.currencySymbol;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: c.targetAmountController,
      builder: (_, val, _) {
        final num amount = num.tryParse(val.text.trim()) ?? 0;
        return Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: _quickAmounts.map((item) {
            final int value = item['value'] as int;
            final String label = '$symbol ${item['label']}';
            return _presetChip(
              label: label,
              selected: amount == value,
              onTap: () {
                HapticFeedback.selectionClick();
                c.setQuickAmount(value);
              },
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildDayChips(GoalCreateController c) {
    return SizedBox(
      height: 40.h,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: c.deductionDayController,
        builder: (_, val, _) {
          final String current = val.text.trim();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: 28,
            separatorBuilder: (_, _) => SizedBox(width: 6.w),
            itemBuilder: (_, index) {
              final int day = index + 1;
              return Center(
                child: _presetChip(
                  label: 'Day $day',
                  selected: current == day.toString(),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    c.setQuickDeductionDay(day);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTargetDateSection(
      BuildContext context,
      GoalCreateController c,
      ) {
    final DateTime? targetDate = c.selectedTargetDate;
    final int totalDays =
    targetDate != null ? _calculateDaysLeft(targetDate) : 0;
    final int totalMonths =
    targetDate != null ? _calculateMonths(targetDate) : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: _FieldLabel(text: 'Target Completion Date *'),
            ),
            if (targetDate != null) ...[
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                margin: EdgeInsets.only(bottom: 6.h),
                decoration: BoxDecoration(
                  color: ColorCode.greenColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  '$totalMonths mo left ($totalDays days)',
                  style: _ts(
                    11.sp,
                    color: ColorCode.greenColor,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        Material(
          color: ColorCode.fieldColor,
          borderRadius: BorderRadius.circular(14.r),
          child: InkWell(
            onTap: c.isLoading
                ? null
                : () {
              HapticFeedback.selectionClick();
              c.pickTargetDate(context);
            },
            borderRadius: BorderRadius.circular(14.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: ColorCode.greenColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.calendar_month_rounded,
                      color: ColorCode.greenColor,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Target Date',
                          style: _ts(
                            11.sp,
                            color: ColorCode.textGrey,
                            weight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          targetDate != null
                              ? _formatShortDate(targetDate)
                              : 'Select Date',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(15.sp, weight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding:
                    EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: ColorCode.greenColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Change',
                          style: _ts(
                            11.sp,
                            color: ColorCode.whiteColor,
                            weight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.edit_calendar_rounded,
                          size: 13.sp,
                          color: ColorCode.greenColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: _quickDurations.map((item) {
            final int addMonths = item['months'] as int;
            return _presetChip(
              label: item['label'] as String,
              selected: targetDate != null && totalMonths == addMonths,
              onTap: () {
                HapticFeedback.selectionClick();
                final DateTime n = DateTime.now();
                c.selectedTargetDate =
                    _addMonths(DateTime(n.year, n.month, n.day), addMonths);
                c.update(['date']);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBottomButtons(BuildContext context, GoalCreateController c) {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: TextButton(
            onPressed: c.isLoading
                ? null
                : () {
              HapticFeedback.selectionClick();
              Get.back();
            },
            style: TextButton.styleFrom(
              backgroundColor: ColorCode.fieldColor,
              minimumSize: Size(0, 48.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
            ),
            child: Text(
              'Cancel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ts(
                14.sp,
                color: ColorCode.textGrey,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: c.isLoading
                ? null
                : () {
              HapticFeedback.lightImpact();
              c.createGoal(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorCode.greenColorGoal,
              disabledBackgroundColor:
              ColorCode.greenColorGoal.withValues(alpha: 0.7),
              disabledForegroundColor: ColorCode.whiteColor,
              elevation: 0,
              minimumSize: Size(0, 48.  h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
            ),
            child: c.isLoading
                ? SizedBox(
              height: 20.w,
              width: 20.w,
              child: const CircularProgressIndicator(
                color: ColorCode.whiteColor,
                strokeWidth: 2.2,
              ),
            )
                : GetBuilder<GoalCreateController>(
              id: 'date',
              builder: (_) {
                final int months = c.selectedTargetDate != null
                    ? _calculateMonths(c.selectedTargetDate!)
                    : 1;
                return ValueListenableBuilder<TextEditingValue>(
                  valueListenable: c.targetAmountController,
                  builder: (_, val, _) {
                    final double amt =
                        double.tryParse(val.text.trim()) ?? 0;
                    final double monthlyPace =
                    _calculateMonthlyTarget(amt, months);
                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        monthlyPace > 0
                            ? 'Create Goal • ${c.currencySymbol}${_formatVal(monthlyPace)}/mo'
                            : 'Create Goal',
                        maxLines: 1,
                        style: _ts(
                          14.sp,
                          color: ColorCode.whiteColor,
                          weight: FontWeight.w700,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }



  InputDecoration _inputDecoration({
    required String hint,
    IconData? icon,
    String? prefixText,
  }) {
    final OutlineInputBorder noBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14.r),
      borderSide: BorderSide.none,
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: _ts(
        13.sp,
        color: ColorCode.textGrey.withValues(alpha: 0.75),
        weight: FontWeight.w400,
      ),
      filled: true,
      fillColor: ColorCode.fieldColor,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      prefixIcon: icon != null
          ? Icon(icon, color: ColorCode.greenColor, size: 19.sp)
          : null,
      prefixText: prefixText,
      prefixStyle: _ts(
        16.sp,
        color: ColorCode.greenColor,
        weight: FontWeight.w700,
      ),
      counterStyle: _ts(11.sp, color: ColorCode.textGrey),
      border: noBorder,
      enabledBorder: noBorder,
      focusedBorder: noBorder,
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: const BorderSide(color: ColorCode.redColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: const BorderSide(color: ColorCode.redColor, width: 1.2),
      ),
      errorStyle: _ts(12.sp, color: ColorCode.redColor),
    );
  }

  Widget _presetChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected
              ? ColorCode.greenColor.withValues(alpha: 0.18)
              : ColorCode.fieldColor,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Text(
          label,
          style: _ts(
            12.sp,
            color: selected ? ColorCode.greenColor : ColorCode.textGrey,
            weight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Text(
        text,
        style: _ts(
          12.sp,
          color: ColorCode.textGrey,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PreviewPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PreviewPill({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: ColorCode.greenColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: ColorCode.greenColor, size: 12.sp),
          SizedBox(width: 5.w),
          Text(
            text,
            style: _ts(
              12.sp,
              color: ColorCode.whiteColor,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}