import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/MainScreen/Fragment/Graph/GraphController.dart';
import 'package:groot/Model/ChartModel.dart';
import 'package:groot/utility/ColorCode.dart';

const String _kFont = 'GTWalsheimPro';

class _Sz {
  static double get appBar => 18.sp;
  static double get amount => 22.sp;
  static double get h2 => 16.sp;
  static double get body => 14.sp;
  static double get small => 12.sp;
  static double get icon => 16.sp;
}

TextStyle _ts(
    double size, {
      Color color = Colors.white,
      FontWeight weight = FontWeight.w500,
      double? letterSpacing,
    }) =>
    TextStyle(
      fontFamily: _kFont,
      fontSize: size,
      color: color,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );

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

String _cardId(dynamic c) {
  try {
    if (c is Map) {
      return (c['id'] ?? c['cardId'] ?? c['_id'] ?? '').toString().trim();
    }
  } catch (_) {}
  dynamic v;
  try {
    v = c.id;
  } catch (_) {}
  if (v == null) {
    try {
      v = c.cardId;
    } catch (_) {}
  }
  return (v ?? '').toString().trim();
}

String _cardName(dynamic c) {
  try {
    if (c is Map) {
      return (c['cardName'] ??
          c['title'] ??
          c['name'] ??
          c['bank_name'] ??
          'Card')
          .toString();
    }
  } catch (_) {}
  dynamic v;
  try {
    v = c.cardName;
  } catch (_) {}
  if (v == null) {
    try {
      v = c.name;
    } catch (_) {}
  }
  if (v == null) {
    try {
      v = c.title;
    } catch (_) {}
  }
  return (v ?? 'Card').toString();
}

class GraphMobileView extends GetView<GraphController> {
  const GraphMobileView({super.key});

  static const double _maxContentWidth = 640; // tablets / landscape

  @override
  Widget build(BuildContext context) {
    return GetBuilder<GraphController>(
      init: Get.isRegistered<GraphController>() ? null : GraphController(),
      builder: (controller) {
        final isExpense = controller.selectedType == 'Expense';
        final activeTotal =
        isExpense ? controller.totalExpense : controller.totalIncome;

        return _ClampedText(
          child: Scaffold(
            backgroundColor: ColorCode.blackColor,
            appBar: CommonAppBar(
              title: 'Analytics',
              centerTitle: true,
              showDrawer: true,
              actions: [
                Center(child: _buildPeriodDropdown(controller)),
              ],
            ),
            body: SafeArea(
              top: false,
              bottom: true,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double hPad = max(
                    16.w,
                    (constraints.maxWidth - _maxContentWidth) / 2,
                  );
                  final double chartSize = min(
                    min(230.w, 320.0),
                    constraints.maxWidth - (hPad * 2),
                  ).clamp(150.0, 320.0);

                  return Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 12.h, hPad, 12.h),
                        child: _buildCardSelectorRow(context, controller),
                      ),
                      Expanded(
                        child: controller.isLoading
                            ? _buildLoadingIndicator()
                            : CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                  hPad, 12.h, hPad, 0),
                              sliver: SliverToBoxAdapter(
                                child: Column(
                                  children: [
                                    _buildIncomeExpenseToggles(
                                        controller),
                                    SizedBox(height: 28.h),
                                    _DoughnutChartWidget(
                                      items: controller.categories,
                                      totalAmount: activeTotal,
                                      centerTitle:
                                      controller.selectedType,
                                      centerAmount: controller
                                          .formatAmount(activeTotal),
                                      size: chartSize,
                                      strokeWidth: chartSize * 32 / 230,
                                    ),
                                    SizedBox(height: 28.h),
                                    if (controller.categories.isEmpty)
                                      _buildEmptyState()
                                    else
                                      _buildLegend(controller),
                                    SizedBox(height: 24.h),
                                  ],
                                ),
                              ),
                            ),
                            SliverPadding(
                              padding:
                              EdgeInsets.symmetric(horizontal: hPad),
                              sliver: _buildCategoryList(controller),
                            ),
                            SliverToBoxAdapter(
                                child: SizedBox(height: 28.h)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(
            color: ColorCode.redColor,
            strokeWidth: 3,
          ),
          SizedBox(height: 16.h),
          Text('Loading graph data...',
              style: _ts(_Sz.body, color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Column(
        children: [
          Icon(Icons.pie_chart_outline_rounded,
              color: Colors.white24, size: 40.sp),
          SizedBox(height: 8.h),
          Text('No data for this period',
              style: _ts(_Sz.body, color: Colors.white54)),
        ],
      ),
    );
  }

  Widget _buildCardSelectorRow(
      BuildContext context, GraphController controller) {
    return Row(
      children: [
        Icon(Icons.credit_card_rounded, color: Colors.white70, size: _Sz.icon),
        SizedBox(width: 6.w),
        Expanded(
          child: Text('Select Card',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ts(_Sz.body, color: Colors.white70)),
        ),
        SizedBox(width: 8.w),
        _buildCardDropdown(context, controller),
      ],
    );
  }

  static const List<List<String>> _periods = [
    ['TODAY', 'Today'],
    ['Week', 'Week'],
    ['ONE_MONTH', 'Month'],
    ['THREE_MONTHS', 'Three Month'],
    ['SIX_MONTHS', 'Six Month'],
    ['ALL', 'All'],
  ];

  String _periodLabel(String value) {
    for (final p in _periods) {
      if (p[0] == value) return p[1];
    }
    return value;
  }

  Widget _buildPeriodDropdown(GraphController controller) {
    return PopupMenuButton<String>(
      enabled: !controller.isLoading,
      initialValue: controller.selectedPeriod,
      onSelected: controller.selectPeriod,
      color: ColorCode.darkNavyColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      itemBuilder: (context) => _periods
          .map((p) => PopupMenuItem<String>(
        value: p[0],
        child: Text(p[1], style: _ts(_Sz.body)),
      ))
          .toList(),
      child: Container(
        height: 36.h,
        constraints: BoxConstraints(minWidth: 84.w, maxWidth: 130.w),
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.r),
          color: ColorCode.darkNavy,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                _periodLabel(controller.selectedPeriod),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _ts(_Sz.small, weight: FontWeight.w600),
              ),
            ),
            SizedBox(width: 4.w),
            Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 16.sp),
          ],
        ),
      ),
    );
  }

  Widget _buildCardDropdown(BuildContext context, GraphController controller) {
    final List<DropdownMenuItem<String>> dropdownItems = [
      DropdownMenuItem<String>(
        value: 'OverAll',
        child: Row(
          children: [
            Icon(Icons.credit_card_rounded,
                color: ColorCode.redColor, size: _Sz.icon),
            SizedBox(width: 8.w),
            Expanded(
              child: Text('OverAll',
                  overflow: TextOverflow.ellipsis,
                  style: _ts(_Sz.body,
                      color: ColorCode.whiteColor, weight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    ];

    final seenIds = <String>{'OverAll', 'all', 'allOver'};
    for (final card in controller.cards) {
      final String id = _cardId(card);
      if (id.isEmpty || seenIds.contains(id)) continue;
      seenIds.add(id);

      dropdownItems.add(
        DropdownMenuItem<String>(
          value: id,
          child: Row(
            children: [
              Icon(Icons.credit_card, color: ColorCode.topBlue, size: _Sz.icon),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(_cardName(card),
                    overflow: TextOverflow.ellipsis,
                    style: _ts(_Sz.body, color: ColorCode.whiteColor)),
              ),
            ],
          ),
        ),
      );
    }

    final bool valueExists =
    dropdownItems.any((item) => item.value == controller.selectedCardId);
    final String safeValue = valueExists ? controller.selectedCardId : 'OverAll';

    return Container(
      width: 150.w,
      height: 40.h,
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      decoration: BoxDecoration(
        color: ColorCode.darkNavyColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          menuMaxHeight: 280.h,
          dropdownColor: ColorCode.darkBlue,
          value: safeValue,
          icon: Icon(Icons.keyboard_arrow_down,
              color: ColorCode.whiteColor, size: 18.sp),
          style: _ts(_Sz.body, color: ColorCode.whiteColor),
          items: dropdownItems,
          onChanged: controller.isLoading
              ? null
              : (value) {
            if (value == null || value == controller.selectedCardId) {
              return;
            }

            if (value == 'OverAll') {
              controller.selectCard(
                selectedCardId: 'OverAll',
                selectedCardName: 'OverAll',
              );
              return;
            }

            dynamic selectedCard;
            try {
              selectedCard = controller.cards
                  .firstWhere((c) => _cardId(c) == value);
            } catch (_) {
              selectedCard = null;
            }

            if (selectedCard != null) {
              controller.selectCard(
                selectedCardId: value,
                selectedCardName: _cardName(selectedCard),
              );
            }
          },
        ),
      ),
    );
  }

  // ───────────── TOGGLES ─────────────
  Widget _toggleButton({
    required String label,
    required String amount,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: BoxConstraints(minHeight: 64.h),
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: selected ? activeColor : ColorCode.darkNavy,
            borderRadius: BorderRadius.circular(28.r),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _ts(_Sz.body,
                      color: selected ? Colors.white : Colors.white70,
                      weight: FontWeight.w600)),
              SizedBox(height: 4.h),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(amount,
                    maxLines: 1, style: _ts(_Sz.h2, weight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncomeExpenseToggles(GraphController controller) {
    final isExpense = controller.selectedType == 'Expense';
    return Row(
      children: [
        _toggleButton(
          label: 'Income',
          amount: controller.formatAmount(controller.totalIncome),
          selected: !isExpense,
          activeColor: ColorCode.topBlue,
          onTap: () => controller.selectType('Income'),
        ),
        SizedBox(width: 14.w),
        _toggleButton(
          label: 'Expense',
          amount: controller.formatAmount(controller.totalExpense),
          selected: isExpense,
          activeColor: ColorCode.redColor,
          onTap: () => controller.selectType('Expense'),
        ),
      ],
    );
  }

  Widget _buildLegend(GraphController controller) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16.w,
      runSpacing: 10.h,
      children: controller.categories.map((item) {
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 150.w),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12.w,
                height: 12.w,
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(3.r),
                ),
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(_Sz.small)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryList(GraphController controller) {
    final activeTotal = controller.selectedType == 'Expense'
        ? controller.totalExpense
        : controller.totalIncome;
    final bool isIncome = controller.selectedType == 'Income';
    final List<GraphCategoryItem> items = controller.categories;

    return SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        final item = items[index];
        final double rawPercentage =
        activeTotal > 0 ? (item.amount / activeTotal) * 100 : 0.0;
        final double percentage = rawPercentage.isFinite ? rawPercentage : 0.0;
        final String percentText = percentage.toStringAsFixed(
            percentage.truncateToDouble() == percentage
                ? 0
                : (percentage >= 10 ? 1 : 2));

        return RepaintBoundary(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 13.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: item.iconBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item.icon, color: item.iconColor, size: 22.sp),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _ts(_Sz.h2,
                                    color: ColorCode.blacktextColor,
                                    weight: FontWeight.bold)),
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                controller.formatAmount(item.amount),
                                maxLines: 1,
                                style: _ts(_Sz.body,
                                    color: isIncome
                                        ? ColorCode.greenColor
                                        : ColorCode.redColor,
                                    weight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4.r),
                              child: Container(
                                height: 5.h,
                                color: const Color(0xFFEDF2F7),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor:
                                  (percentage / 100).clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: item.color,
                                      borderRadius: BorderRadius.circular(4.r),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Text('$percentText%',
                              style: _ts(_Sz.small,
                                  color: ColorCode.blackColor,
                                  weight: FontWeight.bold)),
                        ],
                      ),
                    ],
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

// ─────────────────────────────────────────────────────────────
//  DOUGHNUT CHART
// ─────────────────────────────────────────────────────────────
int _itemsSignature(List<GraphCategoryItem> items) =>
    Object.hashAll(items.map((e) => Object.hash(e.amount, e.color)));

class _DoughnutChartWidget extends StatefulWidget {
  final List<GraphCategoryItem> items;
  final double totalAmount;
  final String centerTitle;
  final String centerAmount;
  final double size;
  final double strokeWidth;

  const _DoughnutChartWidget({
    required this.items,
    required this.totalAmount,
    required this.centerTitle,
    required this.centerAmount,
    this.size = 230,
    this.strokeWidth = 32,
  });

  @override
  State<_DoughnutChartWidget> createState() => _DoughnutChartWidgetState();
}

class _DoughnutChartWidgetState extends State<_DoughnutChartWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late int _signature;

  @override
  void initState() {
    super.initState();
    _signature = _itemsSignature(widget.items);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _DoughnutChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int newSignature = _itemsSignature(widget.items);
    // signature also catches lists that were changed in place
    if (oldWidget.totalAmount != widget.totalAmount ||
        _signature != newSignature ||
        oldWidget.centerAmount != widget.centerAmount ||
        oldWidget.centerTitle != widget.centerTitle) {
      _signature = newSignature;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // text never changes during the animation → built once, reused each frame
    final double innerWidth =
    max(40.0, widget.size - (widget.strokeWidth * 2) - 8);
    final Widget centerText = SizedBox(
      width: innerWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(widget.centerTitle,
                maxLines: 1,
                style: _ts(_Sz.appBar,
                    weight: FontWeight.w600, letterSpacing: 0.2)),
          ),
          SizedBox(height: 6.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(widget.centerAmount,
                maxLines: 1,
                style: _ts(_Sz.amount,
                    weight: FontWeight.bold, letterSpacing: 0.5)),
          ),
        ],
      ),
    );

    return Center(
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _animation,
            child: centerText,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size(widget.size, widget.size),
                    painter: _DoughnutChartPainter(
                      items: widget.items,
                      signature: _signature,
                      totalAmount: widget.totalAmount,
                      strokeWidth: widget.strokeWidth,
                      progress: _animation.value,
                    ),
                  ),
                  child!,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DoughnutChartPainter extends CustomPainter {
  final List<GraphCategoryItem> items;
  final int signature;
  final double totalAmount;
  final double strokeWidth;
  final double progress;

  _DoughnutChartPainter({
    required this.items,
    required this.signature,
    required this.totalAmount,
    required this.strokeWidth,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final backgroundPaint = Paint()
      ..color = ColorCode.darkNavy
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, backgroundPaint);

    final activeItems = items.where((e) => e.amount > 0).toList();
    if (totalAmount <= 0 ||
        totalAmount.isNaN ||
        totalAmount.isInfinite ||
        activeItems.isEmpty) {
      return;
    }

    if (activeItems.length == 1) {
      final singlePaint = Paint()
        ..color = activeItems.first.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, -pi / 2, 2 * pi * progress, false, singlePaint);
      return;
    }

    const double gapAngle = 0.04;
    final double totalGap = gapAngle * activeItems.length;
    final double availableSweep = (2 * pi - totalGap) * progress;

    double currentAngle = -pi / 2;

    for (final item in activeItems) {
      final double sweepFraction = (item.amount / totalAmount);

      final double sweep = max(0.03, sweepFraction * availableSweep);

      final slicePaint = Paint()
        ..color = item.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, currentAngle, sweep, false, slicePaint);
      currentAngle += sweep + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DoughnutChartPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.totalAmount != totalAmount ||
        oldDelegate.signature != signature ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}