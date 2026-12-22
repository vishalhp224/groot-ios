import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/Slanted_container.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardController.dart';
import 'package:groot/utility/ColorCode.dart';

const String _kFont = 'GTWalsheimPro';

class _Sz {
  static double get title => 20.sp;
  static double get appBar => 18.sp;
  static double get cardAmount => 22.sp;
  static double get h2 => 16.sp;
  static double get body => 14.sp;
  static double get small => 12.sp;
  static double get icon => 24.sp;
}

class _Sp {
  static double get cardW => 210.w;
  static double get cardH => 200.h;
}

TextStyle _ts(
    double size, {
      Color color = Colors.white,
      FontWeight weight = FontWeight.w500,
    }) =>
    TextStyle(
      fontFamily: _kFont,
      fontSize: size,
      color: color,
      fontWeight: weight,
    );

int _maxCardLimit() {
  try {
    final dynamic v = GetStorage().read('maxCardLimit');
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 5;
  } catch (_) {
    return 5;
  }
}

String _currencySymbol() {
  try {
    final s = GetStorage();
    return (s.read('currencySymbol') ?? s.read('currency') ?? '₹')
        .toString()
        .trim();
  } catch (_) {
    return '₹';
  }
}

String _cardIdOf(Map<String, dynamic> card, String fallback) {
  final String resolved = (card['cardId'] ??
      card['id'] ??
      card['_id'] ??
      card['card_id'] ??
      card['CardId'] ??
      card['cardID'] ??
      '')
      .toString()
      .trim();
  return resolved.isEmpty ? fallback : resolved;
}

String _amountOf(Map<String, dynamic> card) {
  final String clean =
  (card['availableAmount'] ?? card['amount'] ?? card['balance'] ?? '0')
      .toString()
      .replaceAll(RegExp(r'[^0-9.-]'), '')
      .trim();
  return (double.tryParse(clean) ?? 0.0).toStringAsFixed(2);
}

bool _isDefaultCard(Map<String, dynamic> card, int index) {
  final dynamic rawDefault = card['isDefault'] ??
      card['is_default'] ??
      card['default'] ??
      card['isDefaultCard'] ??
      card['is_default_card'];
  final String titleLower =
  (card['cardName'] ?? card['title'] ?? card['name'] ?? '')
      .toString()
      .toLowerCase()
      .trim();
  return index == 0 ||
      rawDefault == true ||
      rawDefault == 1 ||
      rawDefault?.toString().toLowerCase() == 'true' ||
      rawDefault?.toString() == '1' ||
      titleLower == 'default card' ||
      titleLower == 'default' ||
      card['type']?.toString().toLowerCase() == 'default' ||
      card['cardType']?.toString().toLowerCase() == 'default';
}

class ManageCardMobileView extends StatelessWidget {
  const ManageCardMobileView({super.key});

  void _openCreateCardDialog(
      BuildContext context,
      ManageCardController controller,
      ) {
    final int maxLimit = _maxCardLimit();
    final int totalCards =
        controller.balanceCards.length + controller.hiddenCards.length;
    if (totalCards >= maxLimit) {
      Get.snackbar(
        'Card Limit Reached',
        'You cannot create more than $maxLimit cards. Please increase the limit in Settings.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.7),
        colorText: Colors.white,
        margin: EdgeInsets.all(25.w),
        borderRadius: 12.r,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.white),
      );
      return;
    }

    controller.cardNameController.clear();
    controller.creditLimitController.clear();
    controller.debitLimitController.clear();
    bool hasCreditLimit = false;
    bool hasDebitLimit = false;
    bool isHide = false;

    Widget buildYesNoButton({
      required String label,
      required bool isSelected,
      required VoidCallback onTap,
    }) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF4285F4) : Colors.white12,
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Text(
            label,
            style: _ts(
              _Sz.small,
              color: isSelected ? Colors.white : Colors.white60,
              weight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      );
    }

    InputDecoration fieldDecoration(String hint, {bool withCounter = false}) {
      return InputDecoration(
        counterStyle:
        withCounter ? _ts(_Sz.small, color: ColorCode.whiteColor) : null,
        hintText: hint,
        hintStyle: _ts(_Sz.body, color: Colors.white38),
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
      );
    }

    Widget limitSection({
      required String label,
      required bool enabled,
      required TextEditingController textController,
      required String hint,
      required VoidCallback onYes,
      required VoidCallback onNo,
    }) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: _ts(
                    _Sz.body,
                    color: ColorCode.whiteColor,
                    weight: FontWeight.w600,
                  ),
                ),
                Row(
                  children: [
                    buildYesNoButton(
                      label: 'Yes',
                      isSelected: enabled,
                      onTap: onYes,
                    ),
                    SizedBox(width: 8.w),
                    buildYesNoButton(
                      label: 'No',
                      isSelected: !enabled,
                      onTap: onNo,
                    ),
                  ],
                ),
              ],
            ),
            if (enabled) ...[
              SizedBox(height: 12.h),
              TextField(
                controller: textController,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: _ts(_Sz.body, color: ColorCode.whiteColor),
                decoration: fieldDecoration(hint),
              ),
            ],
          ],
        ),
      );
    }

    Get.dialog(
      Dialog(
        backgroundColor: ColorCode.fieldColor,
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(20.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create New Card',
                      style: _ts(
                        _Sz.h2,
                        color: ColorCode.whiteColor,
                        weight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    TextField(
                      controller: controller.cardNameController,
                      keyboardType: TextInputType.text,
                      maxLength: 15,
                      style: _ts(_Sz.body, color: ColorCode.whiteColor),
                      textCapitalization: TextCapitalization.words,
                      decoration: fieldDecoration(
                        'Enter card name',
                        withCounter: true,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    limitSection(
                      label: 'Credit Limit',
                      enabled: hasCreditLimit,
                      textController: controller.creditLimitController,
                      hint: 'Enter card Credit limit',
                      onYes: () => setDialogState(() => hasCreditLimit = true),
                      onNo: () => setDialogState(() {
                        hasCreditLimit = false;
                        controller.creditLimitController.clear();
                      }),
                    ),
                    SizedBox(height: 16.h),
                    limitSection(
                      label: 'Debit Limit',
                      enabled: hasDebitLimit,
                      textController: controller.debitLimitController,
                      hint: 'Enter card Debit limit',
                      onYes: () => setDialogState(() => hasDebitLimit = true),
                      onNo: () => setDialogState(() {
                        hasDebitLimit = false;
                        controller.debitLimitController.clear();
                      }),
                    ),
                    SizedBox(height: 16.h),
                    Container(
                      padding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  isHide
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: ColorCode.whiteColor,
                                  size: 20.sp,
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hide Card',
                                        style: _ts(
                                          _Sz.body,
                                          color: ColorCode.whiteColor,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        isHide
                                            ? 'Enabled (Hidden)'
                                            : 'Disabled (Visible)',
                                        style: _ts(
                                          _Sz.small,
                                          color: Colors.white38,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: isHide,
                            activeThumbColor: const Color(0xFF4285F4),
                            activeTrackColor:
                            const Color(0xFF4285F4).withValues(alpha: 0.4),
                            inactiveThumbColor: Colors.white60,
                            inactiveTrackColor: Colors.white12,
                            onChanged: (bool value) {
                              setDialogState(() => isHide = value);
                            },
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(),
                          child: Text(
                            'Cancel',
                            style: _ts(_Sz.body, color: Colors.white60),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        GetBuilder<ManageCardController>(
                          builder: (ctrl) {
                            return ElevatedButton(
                              onPressed: ctrl.isLoading
                                  ? null
                                  : () async {
                                final int currentLimit = _maxCardLimit();
                                final int currentTotal =
                                    ctrl.balanceCards.length +
                                        ctrl.hiddenCards.length;
                                if (currentTotal >= currentLimit) {
                                  Get.back();
                                  Get.snackbar(
                                    'Limit Reached',
                                    'Maximum limit of $currentLimit cards reached.',
                                    snackPosition: SnackPosition.TOP,
                                    backgroundColor: Colors.redAccent
                                        .withValues(alpha: 0.9),
                                    colorText: Colors.white,
                                  );
                                  return;
                                }

                                final String nameText =
                                ctrl.cardNameController.text.trim();
                                if (nameText.isEmpty) {
                                  ctrl.showMessage(
                                    'Please enter a card name',
                                    context,
                                  );
                                  return;
                                }

                                double creditLimit = 0.0;
                                if (hasCreditLimit) {
                                  final double? parsedCredit =
                                  double.tryParse(
                                    ctrl.creditLimitController.text
                                        .trim(),
                                  );
                                  if (parsedCredit == null ||
                                      parsedCredit <= 0) {
                                    ctrl.showMessage(
                                      'Please enter a valid credit limit greater than 0',
                                      context,
                                    );
                                    return;
                                  }
                                  creditLimit = parsedCredit;
                                }

                                double debitLimit = 0.0;
                                if (hasDebitLimit) {
                                  final double? parsedDebit =
                                  double.tryParse(
                                    ctrl.debitLimitController.text.trim(),
                                  );
                                  if (parsedDebit == null ||
                                      parsedDebit <= 0) {
                                    ctrl.showMessage(
                                      'Please enter a valid debit limit greater than 0',
                                      context,
                                    );
                                    return;
                                  }
                                  debitLimit = parsedDebit;
                                }

                                await ctrl.addNewCard(
                                  nameText,
                                  creditLimit: creditLimit,
                                  debitLimit: debitLimit,
                                  isHide: isHide,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4285F4),
                                foregroundColor: Colors.white,
                                minimumSize: Size(120.w, 44.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                              ),
                              child: ctrl.isLoading
                                  ? SizedBox(
                                height: 20.w,
                                width: 20.w,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : Text(
                                'Create Card',
                                style: _ts(
                                  _Sz.body,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

/*
  Widget _buildTotalAmountCard(
      ManageCardController controller,
      String currency,
      )
  {
    final int totalCount =
        controller.balanceCards.length + controller.hiddenCards.length;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              ColorCode.circleButtonBackground,
              ColorCode.fieldColor,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Balance',
                  style: _ts(
                    _Sz.body,
                    color: Colors.white70,
                    weight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding:
                  EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: ColorCode.white14Color,
                    borderRadius: BorderRadius.circular(50.r),
                  ),
                  child: Text(
                    '$totalCount ${totalCount == 1 ? 'Card' : 'Cards'}',
                    style: _ts(_Sz.small, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  '$currency ${controller.totalCardsAmount.toStringAsFixed(2)}',
                  style: _ts(26.sp, weight: FontWeight.bold),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding:
                    EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Active (${controller.balanceCards.length})',
                          style: _ts(_Sz.small, color: Colors.white60),
                        ),
                        SizedBox(height: 2.h),
                        FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$currency ${controller.activeCardsTotalAmount.toStringAsFixed(2)}',
                            style: _ts(
                              _Sz.body,
                              color: ColorCode.greenColor,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Container(
                    padding:
                    EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hidden (${controller.hiddenCards.length})',
                          style: _ts(_Sz.small, color: Colors.white60),
                        ),
                        SizedBox(height: 2.h),
                        FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$currency ${controller.hiddenCardsTotalAmount.toStringAsFixed(2)}',
                            style: _ts(
                              _Sz.body,
                              color: Colors.white,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
*/

  Widget _sectionHeader(String title, int count, {String? amountText}) {
    return Row(
      children: [
        Text(title, style: _ts(_Sz.title, weight: FontWeight.w600)),
        SizedBox(width: 6.w),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: ColorCode.white14Color,
            borderRadius: BorderRadius.circular(50.r),
          ),
          child: Text('$count', style: _ts(_Sz.small, weight: FontWeight.w600)),
        ),
        if (amountText != null) ...[
          const Spacer(),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                amountText,
                style: _ts(
                  _Sz.body,
                  color: Colors.white70,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCardFace({
    required String title,
    required String amountText,
    required Color cardColor,
    required double titleMaxWidth,
    required bool showActions,
    required double width,
    required double height,
    bool compact = false,
    VoidCallback? onAmountTap,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    return RepaintBoundary(
      child: ClipPath(
        clipper: BalanceCardClipper(),
        child: Container(
          width: width,
          height: height,
          color: cardColor,
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: compact ? 50.w : 70.w,
                    height: 5.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 10.w : 16.w,
                    vertical: 10.h,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: titleMaxWidth),
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(compact ? _Sz.body : _Sz.h2),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onAmountTap,
                        child: SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              amountText,
                              textAlign: TextAlign.center,
                              style: _ts(
                                compact ? _Sz.h2 : _Sz.cardAmount,
                                weight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 12.h : 20.h),
                      if (showActions)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onEdit,
                              child: Container(
                                width: 42.w,
                                height: 42.w,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: ColorCode.white14Color,
                                  shape: BoxShape.circle,
                                  boxShadow: [BoxShadow(color: ColorCode.white)],
                                ),
                                child: Icon(
                                  Icons.mode_edit_outlined,
                                  color: cardColor,
                                  size: 18.sp,
                                ),
                              ),
                            ),
                            SizedBox(width: compact ? 6.w : 16.w),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onDelete,
                              child: Container(
                                width: 42.w,
                                height: 42.w,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: ColorCode.white,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.delete_outlined,
                                  color: cardColor,
                                  size: 18.sp,
                                  shadows: [
                                    BoxShadow(
                                      color: ColorCode.white,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        SizedBox(height: 42.w),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveCard(
      BuildContext context,
      ManageCardController controller,
      int index,
      List<Color> palette,
      String currency,
      ) {
    final Map<String, dynamic> card = controller.balanceCards[index];
    final String cardId = _cardIdOf(card, 'card_$index');
    final bool isDefaultCard = _isDefaultCard(card, index);
    final Color cardColor = palette[index % palette.length];
    card['color'] = cardColor;

    final String amount = _amountOf(card);
    final String cardTitle = (card['cardName'] ??
        card['title'] ??
        card['name'] ??
        (isDefaultCard ? 'Default Card' : 'My Card'))
        .toString();

    void deleteCard() {
      controller.openDeleteCardDialog(
        context: context,
        cardId: cardId,
        cardTitle: cardTitle,
        isDefaultCard: isDefaultCard,
      );
    }

    return KeyedSubtree(
      key: ValueKey('balance_page_$cardId'),
      child: AnimatedBuilder(
        animation: controller.pageController,
        builder: (context, child) {
          double scale = 1.0;
          try {
            final pc = controller.pageController;
            if (pc.hasClients &&
                pc.positions.length == 1 &&
                pc.position.haveDimensions) {
              final double page = pc.page ?? index.toDouble();
              scale = 1.0 - ((page - index).abs().clamp(0.0, 1.0) * 0.08);
            }
          } catch (_) {
            scale = 1.0;
          }
          return Center(child: Transform.scale(scale: scale, child: child));
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: () {
            if (isDefaultCard) return;
            deleteCard();
          },
          child: _buildCardFace(
            title: cardTitle,
            amountText: '$currency $amount',
            cardColor: cardColor,
            titleMaxWidth: isDefaultCard ? 180.w : 140.w,
            showActions: !isDefaultCard,
            width: _Sp.cardW,
            height: _Sp.cardH,
            onAmountTap: () {
              controller.prepareTransactionBody(index);
              controller.openMoneyBottomSheet(index);
            },
            onEdit: () => controller.openUpdateCardDialog(
              index: index,
              card: controller.balanceCards[index],
            ),
            onDelete: deleteCard,
          ),
        ),
      ),
    );
  }

  Widget _buildHiddenCard(
      BuildContext context,
      ManageCardController controller,
      int index,
      List<Color> palette,
      String currency,
      ) {
    final Map<String, dynamic> card = controller.hiddenCards[index];
    final String cardId = _cardIdOf(card, 'hidden_$index');
    final String cardTitle =
    (card['cardName'] ?? card['title'] ?? card['name'] ?? 'Hidden Card')
        .toString();
    final Color cardColor = palette[(index + 7) % palette.length];
    card['color'] = cardColor;
    final String amount = _amountOf(card);

    void deleteCard() {
      controller.openDeleteCardDialog(
        context: context,
        cardId: cardId,
        cardTitle: cardTitle,
        isDefaultCard: false,
      );
    }

    return KeyedSubtree(
      key: ValueKey('hidden_card_$cardId'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: deleteCard,
        child: _buildCardFace(
          title: cardTitle,
          amountText: '$currency $amount',
          cardColor: cardColor,
          titleMaxWidth: 140.w,
          showActions: true,
          width: _Sp.cardW,
          height: _Sp.cardH,
          onEdit: () => controller.openUpdateCardDialog(
            index: index,
            card: controller.hiddenCards[index],
          ),
          onDelete: deleteCard,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ManageCardController controller =
    Get.isRegistered<ManageCardController>()
        ? Get.find<ManageCardController>()
        : Get.put(ManageCardController());

    final List<Color> cardPalette = [
      ColorCode.topBlue,
      ColorCode.cardCyan,
      ColorCode.lightPurpleBlue,
      ColorCode.greenColor,
      ColorCode.pinkColor,
      ColorCode.orangeColor,
      ColorCode.redColor,
      ColorCode.primaryColor,
      ColorCode.cardPurple,
      ColorCode.cardAmber,
      ColorCode.cardCoral,
      ColorCode.cardCyan,
      ColorCode.cardEmerald,
      ColorCode.cardObsidian,
      ColorCode.cardRoyalBlue,
      ColorCode.cardElectricIndigo,
      ColorCode.cardAmber,
      ColorCode.cardViolet,
      ColorCode.cardEmerald,
      ColorCode.cardCrimson,
      ColorCode.cardOceanCyan,
      ColorCode.cardCopper,
      ColorCode.cardPlum,
      ColorCode.cardDeepTeal,
      ColorCode.cardTitanium,
    ];

    final String currency = _currencySymbol();

    return GetBuilder<ManageCardController>(
      init: controller,
      builder: (controller) {
        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          appBar: CommonAppBar(
            title: 'Manage Cards',
            showDrawer: true,
            actions: [
              Center(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20.r),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openCreateCardDialog(context, controller),
                    child: Container(
                      width: 35.w,
                      height: 35.w,
                      decoration: BoxDecoration(
                        color: ColorCode.whiteColor,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        color: ColorCode.blue,
                        size: 22.sp,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              SafeArea(
                top: true,
                bottom: false,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: _sectionHeader(
                            'Active Cards',
                            controller.balanceCards.length,
                            amountText:
                            '$currency ${controller.activeCardsTotalAmount.toStringAsFixed(2)}',
                          ),
                        ),
                        SizedBox(height: 12.h),
                        SizedBox(
                          width: double.infinity,
                          height: _Sp.cardH,
                          child: controller.balanceCards.isEmpty
                              ? Center(
                            child: Text(
                              'No active cards',
                              style: _ts(
                                _Sz.body,
                                color: Colors.white54,
                              ),
                            ),
                          )
                              : PageView.builder(
                            controller: controller.pageController,
                            pageSnapping: true,
                            onPageChanged: (index) {
                              controller.onCardChanged(index);
                            },
                            itemCount: controller.balanceCards.length,
                            itemBuilder: (context, index) =>
                                _buildActiveCard(
                                  context,
                                  controller,
                                  index,
                                  cardPalette,
                                  currency,
                                ),
                          ),
                        ),
                        SizedBox(height: 20.h),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: _sectionHeader(
                            'Hidden Cards',
                            controller.hiddenCards.length,
                            amountText:
                            '$currency ${controller.hiddenCardsTotalAmount.toStringAsFixed(2)}',
                          ),
                        ),
                        SizedBox(height: 12.h),
                        if (controller.hiddenCards.isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.w),
                            child: Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(vertical: 24.h),
                              decoration: BoxDecoration(
                                color: ColorCode.circleButtonBackground
                                    .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.visibility_off_outlined,
                                      color: Colors.white38,
                                      size: 32.sp,
                                    ),
                                    SizedBox(height: 8.h),
                                    Text(
                                      'No hidden cards',
                                      style: _ts(
                                        _Sz.body,
                                        color: Colors.white54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final double sidePad =
                              controller.hiddenCards.length == 1
                                  ? ((constraints.maxWidth - _Sp.cardW) / 2)
                                  .clamp(0.0, double.infinity)
                                  : 16.w;
                              return SizedBox(
                                width: double.infinity,
                                height: _Sp.cardH,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  padding:
                                  EdgeInsets.symmetric(horizontal: sidePad),
                                  itemCount: controller.hiddenCards.length,
                                  separatorBuilder: (_, _) =>
                                      SizedBox(width: 14.w),
                                  itemBuilder: (context, index) =>
                                      _buildHiddenCard(
                                        context,
                                        controller,
                                        index,
                                        cardPalette,
                                        currency,
                                      ),
                                ),
                              );
                            },
                          ),
                        SizedBox(height: 28.h),
                      ],
                    ),
                  ),
                ),
              ),
              if (controller.isLoading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.45),
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.all(20.w),
                        decoration: BoxDecoration(
                          color: ColorCode.circleButtonBackground,
                          borderRadius: BorderRadius.circular(16.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: CircularProgressIndicator(
                          color: ColorCode.blue,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}