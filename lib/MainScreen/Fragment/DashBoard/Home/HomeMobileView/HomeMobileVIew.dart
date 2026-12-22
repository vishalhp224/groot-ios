import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:groot/utility/RouteInfo.dart';
import '../../../../../utility/ColorCode.dart';
import '../../../../mainscreenController.dart';
import '../HomeAPi/DelTransaction.dart';
import '../HomeAPi/GetCards.dart';
import '../HomeAPi/GetTodayTransaction.dart';
import '../HomeController.dart';
import '../Slanted_container.dart';

const String _kFont = 'GTWalsheimPro';

class _Sz {
  static double get title => 20.sp;
  static double get cardAmount => 22.sp;
  static double get h2 => 16.sp;
  static double get body => 14.sp;
  static double get small => 12.sp;
  static double get caption => 11.sp;
  static double get tiny => 10.sp;
  static double get icon => 24.sp;
}

class _Sp {
  static double get screenH => 20.w;
  static double get itemGap => 10.h;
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

String _currencySymbol() {
  final s = GetStorage();
  return (s.read('currencySymbol') ??
      s.read('currency') ??
      s.read('userCurrencySymbol') ??
      s.read('selectedCurrency') ??
      '₹')
      .toString()
      .trim();
}

bool _isLikelyId(String val) {
  if (val.isEmpty) return false;
  final t = val.trim();
  if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(t)) return true;
  if (RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
      .hasMatch(t)) {
    return true;
  }
  if (RegExp(r'^\d+$').hasMatch(t)) return true;
  if (t.length >= 16 &&
      !t.contains(' ') &&
      RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(t)) {
    return true;
  }
  return false;
}

class _TxData {
  final bool isIncome, isOnline, hasInvoice;
  final String category, description, displayDate, displayTime;
  final String rawInvoice, transactionId;
  final double amount;
  const _TxData({
    required this.isIncome,
    required this.isOnline,
    required this.hasInvoice,
    required this.category,
    required this.description,
    required this.displayDate,
    required this.displayTime,
    required this.rawInvoice,
    required this.transactionId,
    required this.amount,
  });
}

DateTime? _parseFlexibleDateTime(dynamic val) {
  if (val == null) return null;
  if (val is DateTime) return val.isUtc ? val.toLocal() : val;
  if (val is int) {
    final int ms = val < 100000000000 ? val * 1000 : val;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
  }
  final String str = val.toString().trim();
  if (str.isEmpty || str.toLowerCase() == 'null') return null;

  final DateTime? iso = DateTime.tryParse(str);
  if (iso != null) {
    return iso.isUtc ? iso.toLocal() : iso;
  }

  final RegExp dmyRegex = RegExp(
    r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})(?:[T\s]+(\d{1,2}):(\d{2})(?::(\d{2}))?)?',
  );
  final Match? match = dmyRegex.firstMatch(str);
  if (match != null) {
    final int? day = int.tryParse(match.group(1)!);
    final int? month = int.tryParse(match.group(2)!);
    final int? year = int.tryParse(match.group(3)!);
    final int hour = int.tryParse(match.group(4) ?? '0') ?? 0;
    final int minute = int.tryParse(match.group(5) ?? '0') ?? 0;
    final int second = int.tryParse(match.group(6) ?? '0') ?? 0;
    if (day != null &&
        month != null &&
        year != null &&
        month >= 1 &&
        month <= 12 &&
        day >= 1 &&
        day <= 31) {
      return DateTime(year, month, day, hour, minute, second);
    }
  }

  final int? epoch = int.tryParse(str);
  if (epoch != null) {
    final int ms = epoch < 100000000000 ? epoch * 1000 : epoch;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
  }

  return null;
}

DateTime? _extractTxDateTime(Map item) {
  return _parseFlexibleDateTime(item['localTimeZone']) ??
      _parseFlexibleDateTime(item['createdAt']) ??
      _parseFlexibleDateTime(item['dateOfTransaction']) ??
      _parseFlexibleDateTime(item['dateOfTranaction']) ??
      _parseFlexibleDateTime(item['date']);
}

List<dynamic> _getTodayTransactions(HomeController controller) {
  return controller.transactions.whereType<Map>().toList();
}

String? _findCategoryNameById(HomeController controller, String id) {
  if (id.isEmpty) return null;
  String? searchList(dynamic list) {
    if (list is List) {
      for (final cat in list) {
        if (cat is Map) {
          final catId = (cat['id'] ??
              cat['_id'] ??
              cat['categoryId'] ??
              cat['category_id'])
              ?.toString()
              .trim();
          if (catId != null && catId == id) {
            final name = (cat['name'] ??
                cat['categoryName'] ??
                cat['title'] ??
                cat['label'])
                ?.toString()
                .trim();
            if (name != null && name.isNotEmpty && !_isLikelyId(name)) {
              return name;
            }
          }
        }
      }
    }
    return null;
  }

  try {
    final dynamic ctrl = controller;
    final String? matched = searchList(ctrl.categories) ??
        searchList(ctrl.categoryList) ??
        searchList(ctrl.allCategories) ??
        searchList(ctrl.expenseCategories) ??
        searchList(ctrl.incomeCategories) ??
        searchList(ctrl.expenseCategoryList) ??
        searchList(ctrl.incomeCategoryList);
    if (matched != null) return matched;
  } catch (_) {}
  try {
    final s = GetStorage();
    final storageCats = s.read('categories') ??
        s.read('categoryList') ??
        s.read('allCategories') ??
        s.read('expenseCategories') ??
        s.read('incomeCategories');
    final String? matched = searchList(storageCats);
    if (matched != null) return matched;
  } catch (_) {}
  return null;
}

_TxData _parseTransaction(HomeController controller, Map item) {
  final String type = (item['type'] ?? item['transactionType'] ?? '')
      .toString()
      .toLowerCase()
      .trim();
  final bool isIncome = type == 'income' ||
      type == 'credit' ||
      type == 'cr' ||
      item['isIncome'] == true ||
      item['isCredit'] == true;

  String rawDesc = (item['description'] ??
      item['desc'] ??
      item['transactionDescription'] ??
      item['transaction_description'] ??
      item['notes'] ??
      item['note'] ??
      item['remark'] ??
      item['remarks'] ??
      item['details'] ??
      item['narration'] ??
      item['comment'] ??
      '')
      .toString()
      .trim();
  final String lowerDesc = rawDesc.toLowerCase();
  if (lowerDesc == 'null' ||
      lowerDesc == '.' ||
      lowerDesc == 'credit transaction' ||
      lowerDesc == 'debit transaction') {
    rawDesc = '';
  }

  final String rawTitle = (item['title'] ?? item['name'] ?? '').toString().trim();
  final String lowerTitle = rawTitle.toLowerCase();
  final bool isValidTitle = rawTitle.isNotEmpty &&
      lowerTitle != 'null' &&
      lowerTitle != 'credit transaction' &&
      lowerTitle != 'debit transaction' &&
      !_isLikelyId(rawTitle);

  dynamic rawPayment = item['paymentType'] ??
      item['payment_type'] ??
      item['paymentMode'] ??
      item['payment_mode'] ??
      item['paymentMethod'] ??
      item['payment_method'] ??
      item['transactionType'] ??
      item['transaction_type'] ??
      item['mode'];
  if (rawPayment == null) {
    for (final entry in item.entries) {
      final k = entry.key.toString().toLowerCase().replaceAll('_', '');
      if (k == 'paymenttype' || k == 'paymentmode' || k == 'paymentmethod') {
        rawPayment = entry.value;
        break;
      }
    }
  }
  final String paymentStr = (rawPayment ?? '').toString().toUpperCase().trim();
  final bool isOnline = paymentStr == 'ONLINE' ||
      paymentStr == 'UPI' ||
      paymentStr == 'CARD' ||
      paymentStr == 'NET_BANKING' ||
      paymentStr == 'NETBANKING' ||
      paymentStr == 'BANK' ||
      paymentStr == 'WALLET' ||
      paymentStr.contains('ONLINE') ||
      (rawPayment == null && item.toString().toUpperCase().contains('ONLINE'));

  String category = '';
  String targetId = '';

  void fromMap(Map m) {
    final catObj = m['category'] is Map ? m['category'] : m;
    final name =
    (catObj['name'] ?? catObj['title'] ?? catObj['categoryName'] ?? '')
        .toString()
        .trim();
    if (name.isNotEmpty && !_isLikelyId(name)) {
      category = name;
    } else {
      targetId = (catObj['id'] ?? catObj['_id'] ?? name).toString().trim();
    }
  }

  void fromFirst(dynamic first) {
    if (first is Map) {
      fromMap(first);
    } else if (first != null) {
      targetId = first.toString().trim();
    }
  }

  final dynamic txCat = item['transactionCategory'];
  if (txCat is List && txCat.isNotEmpty) {
    fromFirst(txCat.first);
  } else if (txCat is Map) {
    fromMap(txCat);
  }

  if (category.isEmpty) {
    final dynamic rawCategory = item['category'] ??
        item['categoryName'] ??
        item['category_name'] ??
        item['selectedCategory'] ??
        item['expenseCategory'] ??
        item['incomeCategory'] ??
        item['categoryTitle'];
    if (rawCategory is Map) {
      fromMap(rawCategory);
    } else if (rawCategory is List && rawCategory.isNotEmpty) {
      fromFirst(rawCategory.first);
    } else if (rawCategory != null) {
      final String catStr = rawCategory.toString().trim();
      if (catStr.isNotEmpty &&
          catStr.toLowerCase() != 'general' &&
          catStr.toLowerCase() != 'null') {
        if (!_isLikelyId(catStr)) {
          category = catStr;
        } else {
          targetId = catStr;
        }
      }
    }
  }

  if (targetId.isEmpty) {
    targetId = (item['categoryId'] ??
        item['category_id'] ??
        item['transactionCategoryId'] ??
        '')
        .toString()
        .trim();
  }
  if (category.isEmpty && targetId.isNotEmpty) {
    final matched = _findCategoryNameById(controller, targetId);
    if (matched != null && matched.isNotEmpty) category = matched;
  }
  if (category.isEmpty ||
      category.toLowerCase() == 'general' ||
      _isLikelyId(category)) {
    if (isValidTitle && lowerTitle != rawDesc.toLowerCase()) {
      category = rawTitle;
    }
  }
  if (category.isEmpty ||
      category.toLowerCase() == 'general' ||
      _isLikelyId(category)) {
    category = isIncome ? 'Income' : 'Expense';
  }

  final String description = rawDesc;

  final DateTime? parsedDateTime = _extractTxDateTime(item);
  final String rawDateString = (item['localTimeZone'] ??
      item['dateOfTransaction'] ??
      item['dateOfTranaction'] ??
      item['transactionDate'] ??
      item['transaction_date'] ??
      item['deductionDate'] ??
      item['date'] ??
      item['createdAt'] ??
      item['updatedAt'] ??
      '')
      .toString()
      .trim();

  String displayDate = '';
  String displayTime = '';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  if (parsedDateTime != null) {
    displayDate =
    '${parsedDateTime.day.toString().padLeft(2, '0')} ${months[parsedDateTime.month - 1]} ${parsedDateTime.year}';
    int hour = parsedDateTime.hour;
    final String period = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    displayTime =
    '${hour.toString().padLeft(2, '0')}:${parsedDateTime.minute.toString().padLeft(2, '0')} $period';
  } else if (rawDateString.isNotEmpty && rawDateString != 'null') {
    displayDate = rawDateString.contains('T')
        ? rawDateString.split('T')[0]
        : rawDateString;
  }

  final String rawInvoice = (item['invoice'] ??
      item['image'] ??
      item['receipt'] ??
      item['attachment'] ??
      item['bill'] ??
      '')
      .toString()
      .trim();
  final bool hasInvoice = rawInvoice.isNotEmpty &&
      rawInvoice.toLowerCase() != 'null' &&
      rawInvoice != 'false' &&
      rawInvoice.length > 4;

  final double amount = double.tryParse(
    (item['amount'] ??
        item['debitAmount'] ??
        item['debit_amount'] ??
        item['creditAmount'] ??
        item['credit_amount'] ??
        '0')
        .toString()
        .replaceAll(RegExp(r'[₹$€£a-zA-Z\s,]'), '')
        .trim(),
  ) ??
      0.0;

  final String transactionId = (item['id'] ??
      item['_id'] ??
      item['transactionId'] ??
      item['transaction_id'] ??
      item['transId'] ??
      item['txId'] ??
      '')
      .toString()
      .trim();

  return _TxData(
    isIncome: isIncome,
    isOnline: isOnline,
    hasInvoice: hasInvoice,
    category: category,
    description: description,
    displayDate: displayDate,
    displayTime: displayTime,
    rawInvoice: rawInvoice,
    transactionId: transactionId,
    amount: amount,
  );
}

class HomeMobileView extends GetView<HomeController> {
  final bool isDrawerView;
  const HomeMobileView({super.key, this.isDrawerView = false});

  static void _openDrawer(BuildContext ctx) {
    ScaffoldState? scaffold = Scaffold.maybeOf(ctx);
    while (scaffold != null && !scaffold.hasDrawer) {
      scaffold = scaffold.context.findAncestorStateOfType<ScaffoldState>();
    }
    if (scaffold != null) {
      scaffold.openDrawer();
    } else if (Get.isRegistered<MainScreenController>()) {
      Get.find<MainScreenController>().scaffoldKey.currentState?.openDrawer();
    } else {
      debugPrint('No Scaffold with a drawer found in tree');
    }
  }

  static double _getSafePage(PageController? pc, [double fallback = 0.0]) {
    if (pc == null) return fallback;
    try {
      if (pc.hasClients && pc.positions.length == 1 && pc.position.haveDimensions) {
        return pc.page ?? fallback;
      }
    } catch (_) {}
    return fallback;
  }

  static bool _isDefaultCard(Map<String, dynamic> card) {
    final dynamic rawDefault = card['isDefault'] ??
        card['is_default'] ??
        card['default'] ??
        card['isDefaultCard'] ??
        card['is_default_card'];

    final String cardTitleLower =
    (card['cardName'] ?? card['title'] ?? card['name'] ?? '')
        .toString()
        .toLowerCase()
        .trim();

    return rawDefault == true ||
        rawDefault == 1 ||
        rawDefault?.toString().toLowerCase() == 'true' ||
        rawDefault?.toString() == '1' ||
        cardTitleLower == 'default card' ||
        cardTitleLower == 'default' ||
        card['type']?.toString().toLowerCase() == 'default' ||
        card['cardType']?.toString().toLowerCase() == 'default';
  }

  static List<Map<String, dynamic>> _getOrderedCards(List<dynamic> rawCards) {
    final List<Map<String, dynamic>> cards = rawCards
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (cards.isEmpty) return cards;
    final int defaultIndex = cards.indexWhere((c) => _isDefaultCard(c));
    if (defaultIndex > 0) {
      cards.insert(0, cards.removeAt(defaultIndex));
    }
    return cards;
  }

  static String _resolveCardId(
      HomeController controller, Map<String, dynamic> item, int cardIndex) {
    String resolved = '';
    try {
      resolved = controller.getCardId(item).trim();
    } catch (_) {}
    if (resolved.isEmpty || resolved == 'null') {
      final dynamic rawId = item['cardId'] ??
          item['id'] ??
          item['_id'] ??
          item['card_id'] ??
          item['CardId'] ??
          item['cardID'];
      if (rawId != null &&
          rawId.toString().trim().isNotEmpty &&
          rawId.toString().trim() != 'null') {
        resolved = rawId.toString().trim();
      }
    }
    if (resolved.isEmpty || resolved == 'null') {
      resolved = 'card_${DateTime.now().millisecondsSinceEpoch}_$cardIndex';
      item['cardId'] = resolved;
      item['id'] = resolved;
    }
    return resolved;
  }

  static int _resolveControllerCardIndex(
      HomeController controller,
      List<Map<String, dynamic>> orderedCards,
      int pageIndex,
      ) {
    if (pageIndex < 0 || pageIndex >= orderedCards.length) return pageIndex;
    final String id = _resolveCardId(controller, orderedCards[pageIndex], pageIndex);
    final int matched = controller.balanceCards
        .indexWhere((c) => _resolveCardId(controller, c, 0) == id);
    return matched != -1 ? matched : pageIndex;
  }

  static Future<void> _refreshCardAndTransaction(
      HomeController controller, int savedIndex,
      {bool showLoading = true}) async {
    bool didOpenDialog = false;

    if (showLoading && !(Get.isDialogOpen ?? false)) {
      didOpenDialog = true;
      Get.dialog(
        const Center(child: CircularProgressIndicator(color: Colors.white)),
        barrierDismissible: false,
      );
    }

    try {
      await getCards(controller, autoSelectFirstCard: false);
      controller.syncCardsOrderAndVisibility();
      final List<Map<String, dynamic>> orderedCards =
      _getOrderedCards(controller.balanceCards);
      String activeCardId = '';
      if (orderedCards.isNotEmpty) {
        final int targetIndex = savedIndex.clamp(0, orderedCards.length - 1);
        final card = orderedCards[targetIndex];
        activeCardId = controller.getCardId(card);
      }

      if (activeCardId.isNotEmpty) {
        controller.cardTransactionsCache.remove(activeCardId);
        try {
          await getTodayTransactionsApi(controller, activeCardId);
        } catch (e) {
          try {
            controller.fetchTodayTransactions(activeCardId);
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('Error in _refreshCardAndTransaction: $e');
    } finally {
      if (didOpenDialog && (Get.isDialogOpen ?? false)) {
        try {
          Get.back();
        } catch (_) {}
      }
    }

    controller.update();

    if (savedIndex >= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          final List<Map<String, dynamic>> orderedCards =
          _getOrderedCards(controller.balanceCards);
          if (orderedCards.isEmpty) return;
          final int safePage = savedIndex.clamp(0, orderedCards.length - 1);
          if (controller.pageController.hasClients) {
            controller.pageController.jumpToPage(safePage);
          }
          controller.onCardChanged(
            _resolveControllerCardIndex(controller, orderedCards, safePage),
          );
        } catch (_) {}
      });
    }
  }

  static Future<bool> _showDeleteConfirmDialog() async {
    final bool? result = await Get.dialog<bool>(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: ColorCode.redColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.delete_outline_rounded,
                    color: ColorCode.redColor, size: 30.sp),
              ),
              SizedBox(height: 14.h),
              Text('Delete Transaction',
                  style: _ts(_Sz.h2,
                      color: ColorCode.blacktextColor, weight: FontWeight.bold)),
              SizedBox(height: 8.h),
              Text(
                'Are you sure you want to delete this transaction?',
                textAlign: TextAlign.center,
                style: _ts(_Sz.body, color: Colors.grey.shade600),
              ),
              SizedBox(height: 20.h),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44.h,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.r)),
                        ),
                        onPressed: () => Get.back(result: false),
                        child: Text('Cancel',
                            style: _ts(_Sz.body,
                                color: Colors.grey.shade700,
                                weight: FontWeight.w600)),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: SizedBox(
                      height: 44.h,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorCode.redColor,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.r)),
                        ),
                        onPressed: () => Get.back(result: true),
                        child: Text('Delete',
                            style: _ts(_Sz.body,
                                color: Colors.white, weight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
    return result ?? false;
  }

  static Future<void> _handleDelete(BuildContext context,
      HomeController controller, Map item, String transactionId) async {
    if (controller.isControllerDisposed) return;

    bool confirm = false;
    try {
      confirm = await (controller as dynamic).showDeleteTransactionDialog();
    } catch (_) {
      confirm = await _showDeleteConfirmDialog();
    }
    if (!confirm || controller.isControllerDisposed) return;

    final int savedIndex = _getSafePage(controller.pageController, 0.0).round();

    controller.transactions.remove(item);
    controller.update();

    await deleteTransactionApi(
      context: context,
      controller: controller,
      transactionId: transactionId,
      targetCardIndex: savedIndex,
      onFailure: () {
        if (!controller.isControllerDisposed &&
            !controller.transactions.contains(item)) {
          controller.transactions.add(Map<String, dynamic>.from(item));
          controller.calculateTodayTotals();
          controller.update();
        }
      },
    );

    if (!controller.isControllerDisposed &&
        savedIndex >= 0 &&
        savedIndex < controller.balanceCards.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          if (controller.isControllerDisposed) return;
          final List<Map<String, dynamic>> orderedCards =
          _getOrderedCards(controller.balanceCards);
          if (orderedCards.isEmpty) return;
          final int safePage = savedIndex.clamp(0, orderedCards.length - 1);
          if (controller.pageController.hasClients &&
              controller.pageController.positions.length == 1) {
            final int currentPage =
            _getSafePage(controller.pageController, safePage.toDouble())
                .round();
            if (currentPage != safePage) {
              controller.pageController.jumpToPage(safePage);
            }
            controller.onCardChanged(
              _resolveControllerCardIndex(controller, orderedCards, safePage),
            );
          }
        } catch (_) {}
      });
    }
  }

  Widget _buildBalanceCard(HomeController c, Map<String, dynamic> card,
      int index, List<Color> palette, String currency) {
    final String cardId = _resolveCardId(c, card, index);
    final bool isDefaultCard = _isDefaultCard(card);
    final Color cardColor = palette[index % palette.length];
    card['color'] = cardColor;

    final String cleanAmountStr =
    (card['availableAmount'] ?? card['amount'] ?? '0')
        .toString()
        .replaceAll(RegExp(r'[₹$€£a-zA-Z\s,]'), '')
        .trim();
    final String amount =
    (double.tryParse(cleanAmountStr) ?? 0.0).toStringAsFixed(2);
    final String cardTitle = (card['cardName'] ??
        card['title'] ??
        card['name'] ??
        (isDefaultCard ? 'Default Card' : 'My Card'))
        .toString();

    return KeyedSubtree(
      key: ValueKey('balance_page_$cardId'),
      child: AnimatedBuilder(
        animation: c.pageController,
        builder: (context, child) {
          double scale = 1.0;
          try {
            final pc = c.pageController;
            if (pc.hasClients &&
                pc.positions.length == 1 &&
                pc.position.haveDimensions) {
              final double page = pc.page ?? index.toDouble();
              scale = 1.0 - ((page - index).abs().clamp(0.0, 1.0) * 0.08);
            }
          } catch (_) {
            scale = 1.0;
          }
          return Center(
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: RepaintBoundary(
          child: ClipPath(
            clipper: BalanceCardClipper(),
            child: Container(
              width: _Sp.cardW,
              height: _Sp.cardH,
              color: cardColor,
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 70.w,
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
                      padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                      maxWidth: isDefaultCard ? 170.w : 130.w),
                                  child: Text(cardTitle,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _ts(_Sz.h2)),
                                ),
                              ),
                              if (!isDefaultCard) ...[
                                SizedBox(width: 6.w),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    final int controllerIdx = c.balanceCards
                                        .indexWhere((b) =>
                                    _resolveCardId(c, b, 0) == cardId);
                                    c.openUpdateCardDialog(
                                      index: controllerIdx != -1
                                          ? controllerIdx
                                          : index,
                                      cardId: cardId,
                                      card: card,
                                    );
                                  },
                                  child: Container(
                                    padding: EdgeInsets.all(6.w),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.20),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.edit,
                                        color: Colors.white, size: 16.sp),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 8.h),
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('$currency $amount',
                                  textAlign: TextAlign.center,
                                  style: _ts(_Sz.cardAmount,
                                      weight: FontWeight.bold)),
                            ),
                          ),
                          SizedBox(height: 20.h),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () async {
                              final String selectedCardName = (card['cardName'] ??
                                  card['title'] ??
                                  card['name'] ??
                                  'My Card')
                                  .toString();
                              final dynamic selectedCardAmount =
                                  card['availableAmount'] ?? card['amount'] ?? 0.0;
                              debugPrint('IncomeExpense Card ID: $cardId');

                              final int savedIndex =
                              _getSafePage(c.pageController, index.toDouble())
                                  .round();

                              await Get.toNamed(
                                RouteInfo.incomeexpense,
                                arguments: {
                                  'cardId': cardId,
                                  'cardType': card['type'] ?? 'regular',
                                  'cardName': selectedCardName,
                                  'availableAmount': selectedCardAmount,
                                },
                              );
                              await _refreshCardAndTransaction(c, savedIndex,
                                  showLoading: true);
                            },
                            child: Container(
                              width: 50.w,
                              height: 50.w,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 8,
                                      offset: Offset(0, 4)),
                                ],
                              ),
                              child: Icon(Icons.add, color: cardColor, size: 30.sp),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryBlock(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ts(_Sz.body, weight: FontWeight.bold)),
          SizedBox(height: 6.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: _ts(_Sz.h2, weight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(HomeController c, String currency) {
    return Padding(
      padding: EdgeInsets.fromLTRB(28.w, 12.h, 10.w, 12.h),
      child: Row(
        children: [
          _summaryBlock("Today's Income",
              '$currency ${c.todayIncome.toStringAsFixed(2)}'),
          SizedBox(width: 20.w),
          _summaryBlock("Today's Expense",
              '$currency ${c.todayExpense.toStringAsFixed(2)}'),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(BuildContext context, HomeController c,
      dynamic item, String currency) {
    if (item is! Map) return const SizedBox.shrink();
    final _TxData t = _parseTransaction(c, item);
    final Color tone = t.isIncome ? ColorCode.greenColor : ColorCode.redColor;
    final Color chipFg =
    t.isOnline ? const Color(0xFF2F66EE) : const Color(0xFF6C727F);

    final String desc = t.description.trim();
    final bool hasDesc = desc.isNotEmpty;

    Widget invoiceFallback() => Icon(Icons.receipt_rounded,
        color: const Color(0xFF8F94BC), size: 18.sp);
    return _SlideToDeleteItem(
      key: ObjectKey(item),
      isIncome: t.isIncome,
      onDeleteTap: () => _handleDelete(context, c, item, t.transactionId),
      child: RepaintBoundary(
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 5.h),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              height: 14.w,
                              width: 14.w,
                              child: Image.asset(
                                t.isIncome
                                    ? 'Assets/Income.webp'
                                    : 'Assets/Expense.webp',
                                cacheWidth: 40,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) => Icon(
                                  t.isIncome
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  size: 13.sp,
                                  color: tone,
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Text(t.isIncome ? 'Income' : 'Expense',
                                style: _ts(_Sz.small,
                                    color: tone, weight: FontWeight.bold)),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6.w, vertical: 2.h),
                          decoration: BoxDecoration(
                            color: t.isOnline
                                ? const Color(0xFFE8F1FF)
                                : const Color(0xFFF1F2F6),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                t.isOnline
                                    ? Icons.credit_card_rounded
                                    : Icons.payments_outlined,
                                size: 11.sp,
                                color: chipFg,
                              ),
                              SizedBox(width: 3.w),
                              Text(t.isOnline ? 'Online' : 'Cash',
                                  style: _ts(_Sz.tiny,
                                      color: chipFg, weight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(t.displayDate,
                          maxLines: 1,
                          style: _ts(_Sz.small,
                              color: ColorCode.lightPurpleBlue,
                              weight: FontWeight.w600)),
                      if (t.displayTime.isNotEmpty) ...[
                        SizedBox(height: 1.h),
                        Text(t.displayTime,
                            maxLines: 1,
                            style: _ts(_Sz.tiny,
                                color: const Color(0xFF8F94BC))),
                      ],
                    ],
                  ),
                ],
              ),
              SizedBox(height: 3.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(t.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(_Sz.small,
                                color: tone, weight: FontWeight.w700)),
                        if (hasDesc) ...[
                          SizedBox(height: 2.h),
                          Text(
                            desc,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(
                              _Sz.body,
                              color: ColorCode.blacktextColor,
                              weight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (t.hasInvoice) ...[
                    SizedBox(width: 10.w),
                    Container(
                      width: 30.w,
                      height: 30.w,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F8FC),
                        borderRadius: BorderRadius.circular(6.r),
                        border: Border.all(color: const Color(0xFFE2E5F2)),
                      ),
                      child: t.rawInvoice.toLowerCase().startsWith('http')
                          ? Image.network(
                        t.rawInvoice,
                        fit: BoxFit.cover,
                        cacheWidth: 120,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => invoiceFallback(),
                      )
                          : Image.file(
                        File(t.rawInvoice),
                        fit: BoxFit.cover,
                        cacheWidth: 120,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => invoiceFallback(),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 3.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text('$currency ${t.amount.toStringAsFixed(1)}',
                          maxLines: 1,
                          style: _ts(_Sz.h2,
                              color: tone, weight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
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

    return GetBuilder<HomeController>(
      builder: (controller) {
        final String fullName =
        '${controller.firstName} ${controller.lastName}'.trim();
        final String displayName = fullName.isNotEmpty
            ? fullName
            : (controller.userName.isNotEmpty ? controller.userName : 'User');

        final List<Map<String, dynamic>> orderedCards =
        _getOrderedCards(controller.balanceCards);
        final bool isDialogOpen = Get.isDialogOpen ?? false;
        final String currency = _currencySymbol();

        final bool showTodaySection = orderedCards.isNotEmpty &&
            _getSafePage(controller.pageController, 0.0).round() <
                orderedCards.length;
        final List<dynamic> todayTransactions =
        showTodaySection ? _getTodayTransactions(controller) : const [];
        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          appBar:  CommonAppBar(
            title: displayName,
            subtitle: 'Hi, ${controller.getGreeting()}',
            centerTitle: false,
            showDrawer: true,
            onDrawerPressed: () => _openDrawer(context),
            actions: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  await Get.toNamed(RouteInfo.notification);
                  controller.update();
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications, color: Colors.white, size: 22),
                    if (NotificationService.unreadNotificationsCount > 0)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 8.w,
                          height: 8.w,
                          decoration: const BoxDecoration(
                            color: ColorCode.redColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: Container(
            width: 60.w,
            height: 60.w,
            decoration: const BoxDecoration(
              color: ColorCode.topBlue,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              color: Colors.white,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () async {
                  final int savedIndex =
                  _getSafePage(controller.pageController, 0.0).round();
                  await Get.toNamed(RouteInfo.transactions);
                  await _refreshCardAndTransaction(controller, savedIndex,
                      showLoading: true);
                },
                child: Image.asset(
                  'Assets/chart.webp',
                  width: 60.w,
                  height: 60.w,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: RefreshIndicator(
              color: ColorCode.blue,
              backgroundColor: Colors.white,
              onRefresh: () async {
                final int savedIndex =
                _getSafePage(controller.pageController, 0.0).round();
                try {
                  await controller.refreshAllData();
                } catch (e) {
                  debugPrint('Refresh error: $e');
                }
                final List<Map<String, dynamic>> updatedOrderedCards =
                _getOrderedCards(controller.balanceCards);
                if (savedIndex >= 0 &&
                    savedIndex < updatedOrderedCards.length) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    try {
                      if (controller.pageController.hasClients) {
                        controller.pageController.jumpToPage(savedIndex);
                        controller.onCardChanged(
                          _resolveControllerCardIndex(
                              controller, updatedOrderedCards, savedIndex),
                        );
                      }
                    } catch (_) {}
                  });
                }
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 8.h),
                      child: SizedBox(
                        height: _Sp.cardH,
                        child: orderedCards.isEmpty
                            ? Center(
                          child: Container(
                            width: _Sp.cardW,
                            height: _Sp.cardH,
                            decoration: BoxDecoration(
                              color:
                              Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                  color: Colors.white
                                      .withValues(alpha: 0.08)),
                            ),
                            child: Center(
                              child: (controller.isCardsLoading ||
                                  controller.isDashboardLoading)
                                  ? (isDialogOpen
                                  ? const SizedBox.shrink()
                                  : const CircularProgressIndicator(
                                color: ColorCode.topBlue,
                                strokeWidth: 2.2,
                              ))
                                  : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.credit_card_off_outlined,
                                    color: Colors.white54,
                                    size: 30.sp,
                                  ),
                                  SizedBox(height: 8.h),
                                  Text(
                                    'No active cards',
                                    style: _ts(
                                      _Sz.body,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                            : PageView.builder(
                          controller: controller.pageController,
                          pageSnapping: true,
                          physics: const BouncingScrollPhysics(
                            parent: PageScrollPhysics(),
                          ),
                          onPageChanged: (index) {
                            controller.onCardChanged(
                              _resolveControllerCardIndex(
                                  controller, orderedCards, index),
                            );
                          },
                          itemCount: orderedCards.length,
                          itemBuilder: (context, index) =>
                              _buildBalanceCard(
                                  controller,
                                  orderedCards[index],
                                  index,
                                  cardPalette,
                                  currency),
                        ),
                      ),
                    ),
                  ),
                  if (showTodaySection)
                    SliverToBoxAdapter(
                        child: _buildSummary(controller, currency)),
                  if (showTodaySection &&
                      !isDialogOpen &&
                      controller.isTransactionsLoading &&
                      todayTransactions.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 20.h),
                        child:  Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                    )
                  else if (showTodaySection && todayTransactions.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 28.h),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt_long_outlined,
                                  size: 36.sp, color: Colors.white54),
                              SizedBox(height: 8.h),
                              Text('No transactions today for this card',
                                  style: _ts(_Sz.body, color: Colors.white70)),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (showTodaySection)
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: 7.w),
                        sliver: SliverList.builder(
                          addAutomaticKeepAlives: false,
                          itemCount: todayTransactions.length,
                          itemBuilder: (context, i) => _buildTransactionTile(
                              context, controller, todayTransactions[i], currency),
                        ),
                      ),
                  SliverToBoxAdapter(child: SizedBox(height: 98.h)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SlideToDeleteItem extends StatefulWidget {
  final Widget child;
  final VoidCallback onDeleteTap;
  final bool isIncome;

  const _SlideToDeleteItem({
    super.key,
    required this.child,
    required this.onDeleteTap,
    required this.isIncome,
  });

  @override
  State<_SlideToDeleteItem> createState() => _SlideToDeleteItemState();
}

class _SlideToDeleteItemState extends State<_SlideToDeleteItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _animation;
  double _dragOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _animation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    )..addListener(() {
      if (mounted) setState(() => _dragOffset = _animation.value);
    });
  }

  @override
  void didUpdateWidget(covariant _SlideToDeleteItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.key != widget.key) {
      _dragOffset = 0.0;
      _animController.reset();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _open(double targetWidth) {
    _animation = Tween<double>(begin: _dragOffset, end: -targetWidth).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0.0);
  }

  void _close() {
    _animation = Tween<double>(begin: _dragOffset, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final double stopWidth =
    (MediaQuery.sizeOf(context).width * 0.30).clamp(96.0, 140.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) {
        final delta = details.primaryDelta ?? 0.0;
        setState(() {
          if (_dragOffset + delta > 0.0) {
            _dragOffset = 0.0;
          } else if (_dragOffset + delta < -stopWidth) {
            _dragOffset += delta * 0.2;
            if (_dragOffset < -stopWidth - 20.0) {
              _dragOffset = -stopWidth - 20.0;
            }
          } else {
            _dragOffset += delta;
          }
        });
      },
      onHorizontalDragEnd: (details) {
        final double velocity = details.primaryVelocity ?? 0.0;
        if (velocity < -250) {
          _open(stopWidth);
        } else if (velocity > 250) {
          _close();
        } else if (_dragOffset.abs() >= stopWidth / 2) {
          _open(stopWidth);
        } else {
          _close();
        }
      },
      child: Stack(
        children: [
          if (_dragOffset < 0)
            Positioned.fill(
              child: Container(
                margin: EdgeInsets.only(bottom: 6.h),
                alignment: Alignment.centerRight,
                child: Container(
                  width: stopWidth,
                  decoration: BoxDecoration(
                    color: widget.isIncome ? ColorCode.blue : ColorCode.redColor,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10.r),
                      onTap: () {
                        _close();
                        widget.onDeleteTap();
                      },
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.delete_outline_rounded,
                                color: Colors.white, size: 20.sp),
                            SizedBox(width: 4.w),
                            Text('Delete',
                                style: _ts(_Sz.small, weight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_dragOffset, 0),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_dragOffset < -5.0) _close();
              },
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}