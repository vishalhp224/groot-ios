import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/DeductionAmountScreen/DeductionController.dart';
import 'package:groot/Model/DedctionModel.dart';
import 'package:groot/utility/ColorCode.dart';

class DeductionMobileView extends StatefulWidget {
  const DeductionMobileView({super.key});

  @override
  State<DeductionMobileView> createState() => _DeductionMobileViewState();
}

class _DeductionMobileViewState extends State<DeductionMobileView> {
  static const double _maxContentWidth = 640;
  static const List<int> _presetPercentages = [0, 15, 25, 50];
  static const List<Color> _cardTintColors = [
    ColorCode.blue,
    ColorCode.greenColor,
    ColorCode.cardPurple,
    ColorCode.orangeColor,
  ];
  static const List<Color> _segmentColors = [
    ColorCode.blue,
    ColorCode.greenColor,
    ColorCode.cyanColor,
    ColorCode.pinkColor,
  ];
  static const List<IconData> _randomCardIcons = [
    Icons.credit_card_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.savings_rounded,
    Icons.account_balance_rounded,
    Icons.payments_rounded,
    Icons.diamond_rounded,
    Icons.bolt_rounded,
    Icons.star_rounded,
    Icons.flight_takeoff_rounded,
    Icons.shopping_bag_rounded,
    Icons.shield_rounded,
    Icons.rocket_launch_rounded,
  ];

  final Random _random = Random();
  final Map<String, IconData> _cardIconCache = {};

  IconData _getRandomCardIcon(CardDeductionModel card) {
    return _cardIconCache.putIfAbsent(card.id, () {
      final usedIcons = _cardIconCache.values.toSet();
      final availableIcons = _randomCardIcons
          .where((icon) => !usedIcons.contains(icon))
          .toList();
      final pool =
      availableIcons.isNotEmpty ? availableIcons : _randomCardIcons;
      return pool[_random.nextInt(pool.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.85,
      maxScaleFactor: 1.15,
      child: GetBuilder<DeductionController>(
        // Fallback only if pushed without DeductionBinding
        init: Get.isRegistered<DeductionController>()
            ? null
            : DeductionController(),
        builder: (ctrl) {
          return PopScope(
            canPop: !ctrl.isSaving,
            child: Scaffold(
              backgroundColor: ColorCode.backgroundColor,
              appBar: CommonAppBar(
                title: 'Deduction Rule',
                centerTitle: true,
                showDrawer: false,
                backgroundColor: ColorCode.headerBackground,
                showBottomBorder: false,
                leading: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Center(
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: ctrl.isSaving
                            ? null
                            : () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Get.back();
                          }
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: ColorCode.whiteColor,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'Assets/Backicon.webp',
                              width: 40,
                              height: 40,
                              cacheWidth: 120,
                              cacheHeight: 120,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 16,
                                color: ColorCode.blacktextColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              body: ctrl.isLoading
                  ? const Center(
                child: CircularProgressIndicator(
                  valueColor:
                  AlwaysStoppedAnimation<Color>(ColorCode.blue),
                ),
              )
                  : AbsorbPointer(
                absorbing: ctrl.isSaving,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double hPad = max(
                      16.0,
                      (constraints.maxWidth - _maxContentWidth) / 2,
                    );

                    return Column(
                      children: [
                        RepaintBoundary(
                          child: _buildHeader(ctrl, hPad),
                        ),
                        Expanded(
                          child: CustomScrollView(
                            scrollCacheExtent: ScrollCacheExtent.pixels(400), physics: const BouncingScrollPhysics(),
                            slivers: [
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                    hPad, 20, hPad, 0),
                                sliver: SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      _buildSectionLabel('Split Mode'),
                                      const SizedBox(height: 12),
                                      _buildSplitModeSelector(ctrl),
                                      const SizedBox(height: 22),
                                      if (ctrl.isAutoMode)
                                        _buildAutoSplitHeader(ctrl)
                                      else
                                        _buildCustomSplitHeader(),
                                      const SizedBox(height: 12),
                                    ],
                                  ),
                                ),
                              ),
                              if (ctrl.isAutoMode && ctrl.cards.isEmpty)
                                SliverPadding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: hPad),
                                  sliver: SliverToBoxAdapter(
                                    child: _buildEmptyCardsState(),
                                  ),
                                )
                              else
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                      hPad, 0, hPad, 24),
                                  sliver: SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                          (context, index) {
                                        final card = ctrl.cards[index];
                                        return KeyedSubtree(
                                          key: ValueKey(card.id),
                                          child: RepaintBoundary(
                                            child: Padding(
                                              padding: EdgeInsets.only(
                                                bottom: index <
                                                    ctrl.cards
                                                        .length -
                                                        1
                                                    ? 12
                                                    : 0,
                                              ),
                                              child: ctrl.isAutoMode
                                                  ? _buildAutoCardItem(
                                                  ctrl, card, index)
                                                  : _buildCustomCardItem(
                                                ctrl,
                                                card,
                                                index,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      childCount: ctrl.cards.length,
                                      addAutomaticKeepAlives: false,
                                      addRepaintBoundaries: true,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        RepaintBoundary(
                          child: _buildBottomBar(context, ctrl, hPad),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(DeductionController ctrl, double hPad) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: ColorCode.headerBackground,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 22),
        child: _buildHeroFundCard(ctrl),
      ),
    );
  }

  Widget _buildHeroFundCard(DeductionController ctrl) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: Color(0xFFE6EEFB),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.account_balance_wallet_outlined,
            size: 24,
            color: ColorCode.blue,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ctrl.fundTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: ColorCode.whiteColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                ctrl.fundSubtitle,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: ColorCode.lightPurpleBlue,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _buildHeroBadge(ctrl.monthsLeftBadge),
                  _buildHeroBadge(ctrl.deductionSchedule),
                  if (ctrl.monthlyTargetPercentage > 0)
                    _buildHeroBadge(
                      '${ctrl.monthlyTargetPercentage.toStringAsFixed(1)}%/mo',
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 115),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'MONTHLY TARGET',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: ColorCode.lightPurpleBlue,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  ctrl.formatMoney(ctrl.monthlyTarget),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ColorCode.greenColor,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                '/ month',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: ColorCode.lightPurpleBlue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ColorCode.circleButtonBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: ColorCode.whiteColor,
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: ColorCode.whiteColor,
      ),
    );
  }

  Widget _buildSplitModeSelector(DeductionController ctrl) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildModeCard(
              title: 'Auto-Split Equally',
              subtitle:
              'App divides ${ctrl.formatMoney(ctrl.monthlyTarget)} equally among active cards on the 25th. Zero math.',
              icon: Icons.bolt_rounded,
              isSelected: ctrl.isAutoMode,
              onTap: ctrl.isSaving
                  ? null
                  : () => ctrl.switchSplitMode(SplitMode.autoSplit),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildModeCard(
              title: 'Custom % Split',
              subtitle: 'Choose what % each custom card contributes monthly.',
              icon: Icons.view_column_rounded,
              isSelected: ctrl.isCustomMode,
              onTap: ctrl.isSaving
                  ? null
                  : () => ctrl.switchSplitMode(SplitMode.customSplit),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: isSelected ? ColorCode.blue : ColorCode.fieldColor,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 140),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? ColorCode.whiteColor.withValues(alpha: 0.2)
                          : ColorCode.circleButtonBackground,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: ColorCode.whiteColor),
                  ),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? ColorCode.whiteColor
                            : ColorCode.lightPurpleBlue,
                        width: 1.5,
                      ),
                      color: isSelected
                          ? ColorCode.whiteColor
                          : Colors.transparent,
                    ),
                    child: isSelected
                        ? const Icon(
                      Icons.check,
                      size: 12,
                      color: ColorCode.blue,
                    )
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ColorCode.whiteColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? ColorCode.whiteColor.withValues(alpha: 0.8)
                      : ColorCode.lightPurpleBlue,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAutoSplitHeader(DeductionController ctrl) {
    return Row(
      children: [
        const Expanded(
          flex: 4,
          child: Text(
            'Active Custom Cards',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: ColorCode.whiteColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        if (ctrl.hasCards)
          Flexible(
            flex: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: ColorCode.fieldColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '${ctrl.activeCardCount} Cards • ${ctrl.equalPercentagePerCard}% • ${ctrl.formatMoney(ctrl.equalAmountPerCard)}/mo each',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: ColorCode.greenColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCustomSplitHeader() {
    return _buildSectionLabel('Custom Cards');
  }

  Widget _buildEmptyCardsState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: ColorCode.fieldColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: Text(
          'No Cards Found in SharedPreferences.\nPlease Save Your Cards First',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: ColorCode.lightPurpleBlue,
          ),
        ),
      ),
    );
  }

  Widget _buildAutoCardItem(
      DeductionController ctrl,
      CardDeductionModel card,
      int index,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: ColorCode.whiteColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildCardIcon(card, index),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: ColorCode.blacktextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${ctrl.equalPercentagePerCard}% of target',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: ColorCode.lightPurpleBlue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${ctrl.formatMoney(ctrl.equalAmountPerCard)}/mo',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ColorCode.greenColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomCardItem(
      DeductionController ctrl,
      CardDeductionModel card,
      int index,
      ) {
    final double monthlyAmount = ctrl.calculateCardMonthlyAmount(card);
    return Material(
      color: ColorCode.whiteColor,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                _buildCardIcon(card, index),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.name,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: ColorCode.blacktextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Available: ${ctrl.formatMoney(card.savedAmount)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ColorCode.lightPurpleBlue,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: ColorCode.lightGreyColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: ctrl.isSaving
                                ? null
                                : () => ctrl.decrementPercentage(card.id, 5),
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(20),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Icon(
                                Icons.remove,
                                size: 16,
                                color: ColorCode.blacktextColor,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '${card.percentage}%',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: ColorCode.blacktextColor,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: ctrl.isSaving
                                ? null
                                : () => ctrl.incrementPercentage(card.id, 5),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(20),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: const BoxDecoration(
                                color: ColorCode.blue,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add,
                                size: 14,
                                color: ColorCode.whiteColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '~ ${ctrl.formatMoney(monthlyAmount)} / mo',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ColorCode.greenColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: _presetPercentages.map((presetVal) {
                final isChipSelected = card.percentage == presetVal;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      onTap: ctrl.isSaving
                          ? null
                          : () => ctrl.setCardPercentage(card.id, presetVal),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isChipSelected
                              ? ColorCode.blue
                              : ColorCode.lightGreyColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$presetVal%',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isChipSelected
                                ? ColorCode.whiteColor
                                : ColorCode.blacktextColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardIcon(CardDeductionModel card, int index) {
    final tint = _cardTintColors[index % _cardTintColors.length];

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(_getRandomCardIcon(card), size: 22, color: tint),
    );
  }

  Widget _buildBottomBar(
      BuildContext context,
      DeductionController ctrl,
      double hPad,
      ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        hPad,
        16,
        hPad,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: ColorCode.headerBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ctrl.isCustomMode) ...[
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: ctrl.isReadyToSave
                        ? ColorCode.statusSuccess
                        : ColorCode.statusWarning,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    ctrl.statusSummaryText,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ColorCode.whiteColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildSegmentedProgressBar(ctrl),
            const SizedBox(height: 14),
          ],
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: ctrl.isSaving ? null : () => ctrl.saveDeductionPlan(),
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorCode.blue,
                disabledBackgroundColor: ColorCode.blue.withValues(alpha: 0.6),
                disabledForegroundColor: ColorCode.whiteColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: ctrl.isSaving
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: ColorCode.whiteColor,
                ),
              )
                  : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Save Deduction Plan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: ColorCode.whiteColor,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.check,
                    size: 18,
                    color: ColorCode.whiteColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedProgressBar(DeductionController ctrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 6,
        color: ColorCode.circleButtonBackground,
        child: Row(
          children: [
            for (int i = 0; i < ctrl.cards.length; i++)
              if (ctrl.cards[i].percentage > 0)
                Expanded(
                  flex: ctrl.cards[i].percentage,
                  child: Container(
                    color: _segmentColors[i % _segmentColors.length],
                    margin: const EdgeInsets.only(right: 1.5),
                  ),
                ),
            if (ctrl.totalAssignedPercentage < 100)
              Expanded(
                flex: 100 - ctrl.totalAssignedPercentage,
                child: Container(color: ColorCode.circleButtonBackground),
              ),
          ],
        ),
      ),
    );
  }
}