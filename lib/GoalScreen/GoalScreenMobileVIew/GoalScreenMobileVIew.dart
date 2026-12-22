import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:groot/GoalScreen/GoalScreenController.dart';
import 'package:groot/utility/ColorCode.dart';

class GoalMobileVIew extends GetView<GoalController> {
  const GoalMobileVIew({super.key});

  static const double _maxContentWidth = 600;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<GoalController>(
      init: Get.isRegistered<GoalController>() ? null : GoalController(),
      builder: (controller) {
        final bool hasNoGoal = controller.goalsList.isEmpty &&
            controller.selectedGoal == null &&
            controller.savingGoalId.isEmpty;

        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          appBar: buildAppBar(context, controller),
          body:
 SafeArea(
            top: true,
            child: hasNoGoal
                ? buildEmptyState(context, controller)
                : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: _maxContentWidth,
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      buildCircularIndicator(controller, context),
                      const SizedBox(height: 28),
                      buildTargetMetricsRow(controller),
                      const SizedBox(height: 24),
                      buildTrackInfoCard(controller, context),
                      const SizedBox(height: 42),
                    ],
                  ),
                ),
              ),
            ),
          ),

        );
      },
    );
  }

  PreferredSizeWidget buildAppBar(
      BuildContext context,
      GoalController controller,
      ) {
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      backgroundColor: ColorCode.headerBackground,
      leading: Center(
        child: Container(
          height: 38,
          width: 38,
          margin: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            color: ColorCode.circleButtonBackground,
            shape: BoxShape.circle,
            border: Border.all(color: ColorCode.dividerColor),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Get.back();
                }
              },
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 15,
                color: ColorCode.whiteColor,
              ),
            ),
          ),
        ),
      ),
      title: Text(
        controller.goalTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: ColorCode.whiteColor,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: const [],
    );
  }

  Widget buildCircularIndicator(
      GoalController controller,
      BuildContext context,
      ) {
    final Size screen = MediaQuery.sizeOf(context);

    final double circleSize = math
        .min(math.min(screen.width - 56, 300.0), screen.height * 0.45)
        .clamp(200.0, 300.0)
        .toDouble();
    final double inner = circleSize * 0.68;

    return Center(
      child: SizedBox(
        width: circleSize,
        height: circleSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(circleSize, circleSize),
              painter: _GoalProgressPainter(
                progress: controller.progressRatio,
                trackColor: ColorCode.circleButtonBackground,
                progressColor: ColorCode.greenColor,
                strokeWidth: 9.0,
              ),
            ),
            SizedBox(
              width: inner,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  buildMapIcon(controller),
                  const SizedBox(height: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      controller.formatMoney(controller.savedAmount),
                      maxLines: 1,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: ColorCode.whiteColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'of ${controller.formatMoney(controller.targetAmount)}',
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: ColorCode.textGrey,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ColorCode.greenColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: ColorCode.greenColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${controller.savedPercentage}% completed',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ColorCode.greenColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildMapIcon(GoalController controller) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: ColorCode.primaryColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Icon(
          controller.currentGoal?.icon ?? Icons.map_outlined,
          color: ColorCode.primaryColor,
          size: 26,
        ),
      ),
    );
  }

  Widget buildTargetMetricsRow(GoalController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: ColorCode.darkBlueColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ColorCode.circleButtonBackground),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                const Icon(
                  Icons.bookmark_border,
                  size: 20,
                  color: ColorCode.greenColor,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Target amount',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: ColorCode.textGrey),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '${controller.formatMoney(controller.remainingAmount)} left',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ColorCode.whiteColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 56,
            color: ColorCode.circleButtonBackground,
          ),
          Expanded(
            child: Column(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 19,
                  color: ColorCode.greenColor,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Target date',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: ColorCode.textGrey),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '${controller.daysLeft} days left',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ColorCode.whiteColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTrackInfoCard(GoalController controller, BuildContext context) {
    final String descText = controller.description.isNotEmpty
        ? controller.description
        : (controller.currentGoal?.description.isNotEmpty == true
        ? controller.currentGoal!.description
        : 'Nice work so far! At this rate you should reach your goal by the target date.');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ColorCode.darkBlueColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ColorCode.circleButtonBackground),
        boxShadow: [
          BoxShadow(
            color: ColorCode.blackColor.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => controller.toggleCardExpanded(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          controller.onTrackTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: ColorCode.whiteColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ColorCode.greenColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: ColorCode.greenColor.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          '${controller.savedPercentage}%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: ColorCode.greenColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  controller.isCardExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: ColorCode.textGrey,
                ),
              ],
            ),
          ),
          if (controller.isCardExpanded) ...[
            const SizedBox(height: 8),
            Text(
              descText,
              softWrap: true,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: ColorCode.textGrey,
              ),
            ),
            const SizedBox(height: 18),
            const Divider(height: 1, color: ColorCode.dividerColor),
            const SizedBox(height: 14),
            buildDetailRow(
              'Deposited',
              controller.formatMoney(controller.savedAmount),
            ),
            const SizedBox(height: 10),
            buildDetailRow(
              'Progress',
              '${controller.savedPercentage}% (${controller.formatMoney(controller.remainingAmount)} left)',
            ),
            const SizedBox(height: 10),
            buildDetailRow(
              'Monthly Deduction',
              '${controller.formatMoney(controller.monthlyTargetAmount)} (${controller.monthlyTargetPercentage.toStringAsFixed(2)}%/mo)',
            ),
            const SizedBox(height: 10),
            buildDetailRow(
              'Deduction Schedule',
              '${controller.deductionSchedule} • ${controller.totalMonths} ${controller.totalMonths == 1 ? 'month' : 'months'}',
            ),
            const SizedBox(height: 10),
            buildDetailRow('Status', controller.status),
          ],
        ],
      ),
    );
  }

  Widget buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          flex: 2,
          child: Text(
            label,
            softWrap: true,
            style: const TextStyle(
              fontSize: 13,
              color: ColorCode.textGrey,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            softWrap: true,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: ColorCode.whiteColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget buildEmptyState(BuildContext context, GoalController controller) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              decoration: BoxDecoration(
                color: ColorCode.darkBlueColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: ColorCode.circleButtonBackground),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: ColorCode.primaryColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.flag_outlined,
                      size: 44,
                      color: ColorCode.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No Goals Found',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: ColorCode.whiteColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create your first goal to start tracking progress.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: ColorCode.textGrey),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void showUpdateGoalDialog(BuildContext context, GoalController controller) {
    controller.prepareEditGoalForm();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: ColorCode.circleButtonBackground),
        ),
        backgroundColor: ColorCode.headerBackground,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: MediaQuery.sizeOf(context).height * 0.90,
          ),
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Edit Goal Details',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ColorCode.whiteColor,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Get.back(),
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: ColorCode.whiteColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _fieldLabel('Goal Name *'),
                    TextField(
                      controller: controller.goalTitleController,
                      cursorColor: ColorCode.greenColor,
                      style: const TextStyle(color: ColorCode.whiteColor),
                      decoration: _inputDecoration('Goal Name'),
                    ),
                    const SizedBox(height: 12),
                    _fieldLabel('Description'),
                    TextField(
                      controller: controller.goalDescController,
                      maxLines: 2,
                      cursorColor: ColorCode.greenColor,
                      style: const TextStyle(color: ColorCode.whiteColor),
                      decoration: _inputDecoration('Description'),
                    ),
                    const SizedBox(height: 12),
                    _fieldLabel('Target Amount *'),
                    TextField(
                      controller: controller.goalTargetController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      cursorColor: ColorCode.greenColor,
                      style: const TextStyle(color: ColorCode.whiteColor),
                      decoration: _inputDecoration(
                        'Target Amount',
                        prefix: '${controller.currencySymbol} ',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _fieldLabel('Target Date'),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: controller.selectedTargetDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365 * 10),
                          ),
                          builder: (ctx, child) => Theme(
                            data: Theme.of(ctx).copyWith(
                              colorScheme: const ColorScheme.dark(
                                primary: ColorCode.greenColor,
                                onPrimary: ColorCode.whiteColor,
                                surface: ColorCode.headerBackground,
                                onSurface: ColorCode.whiteColor,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setDialogState(
                                () => controller.selectedTargetDate = picked,
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: ColorCode.fieldColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: ColorCode.circleButtonBackground,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${controller.selectedTargetDate.day}/${controller.selectedTargetDate.month}/${controller.selectedTargetDate.year}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: ColorCode.whiteColor,
                              ),
                            ),
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: ColorCode.greenColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Get.back(),
                            style: _outlinedButtonStyle(),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(color: ColorCode.textGrey),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => controller.updateCurrentGoal(),
                            style: _elevatedButtonStyle(),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Save Changes',
                                style: TextStyle(color: ColorCode.whiteColor),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void showAddFundDialog(BuildContext context, GoalController controller) {
    controller.addFundInputController.clear();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: ColorCode.circleButtonBackground),
        ),
        backgroundColor: ColorCode.headerBackground,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: MediaQuery.sizeOf(context).height * 0.90,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Add Funds to ${controller.goalTitle}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: ColorCode.whiteColor,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: ColorCode.whiteColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter the deposit amount:',
                  style: TextStyle(fontSize: 13, color: ColorCode.textGrey),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller.addFundInputController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  autofocus: true,
                  cursorColor: ColorCode.greenColor,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: ColorCode.whiteColor,
                  ),
                  decoration: InputDecoration(
                    prefixText: '${controller.currencySymbol} ',
                    prefixStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: ColorCode.greenColor,
                    ),
                    hintText: '0',
                    hintStyle: const TextStyle(color: ColorCode.textGrey),
                    filled: true,
                    fillColor: ColorCode.fieldColor,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: ColorCode.circleButtonBackground,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: ColorCode.circleButtonBackground,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: ColorCode.greenColor,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(),
                        style: _outlinedButtonStyle(),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: ColorCode.textGrey),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final val = double.tryParse(
                            controller.addFundInputController.text,
                          );
                          if (val != null && val > 0) controller.addFund(val);
                        },
                        style: _elevatedButtonStyle(),
                        child: const Text(
                          'Deposit',
                          style: TextStyle(color: ColorCode.whiteColor),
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
    );
  }

  ButtonStyle _outlinedButtonStyle() {
    return OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 13),
      side: const BorderSide(color: ColorCode.circleButtonBackground),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  ButtonStyle _elevatedButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: ColorCode.greenColorGoal,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: ColorCode.whiteColor,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, {String? prefix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: ColorCode.textGrey),
      prefixText: prefix,
      prefixStyle: const TextStyle(
        fontWeight: FontWeight.bold,
        color: ColorCode.greenColor,
      ),
      filled: true,
      fillColor: ColorCode.fieldColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ColorCode.circleButtonBackground),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ColorCode.circleButtonBackground),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ColorCode.greenColor, width: 2),
      ),
    );
  }
}

class _GoalProgressPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  _GoalProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = progressColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const double startAngle = -math.pi / 2.5;
    final double sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GoalProgressPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
