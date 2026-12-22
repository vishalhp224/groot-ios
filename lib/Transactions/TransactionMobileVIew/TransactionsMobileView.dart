import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/Transactions/Api/TransactionApi.dart';
import 'package:groot/Transactions/TransactionController.dart';
import 'package:groot/utility/ColorCode.dart';

import '../Api/DeleteTransactionApi.dart';

final RegExp _reMongoId = RegExp(r'^[0-9a-fA-F]{24}$');
final RegExp _reUuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
final RegExp _reDigits = RegExp(r'^\d+$');
final RegExp _reSlug = RegExp(r'^[a-zA-Z0-9_-]+$');
final RegExp _reAmountJunk = RegExp(r'[₹$€£a-zA-Z\s,]');
final RegExp _reDmyDate = RegExp(
  r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})(?:[T\s]+(\d{1,2}):(\d{2})(?::(\d{2}))?)?',
);

const List<String> _months = [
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

bool _isLikelyId(String val) {
  if (val.isEmpty) return false;
  final trimmed = val.trim();
  if (_reMongoId.hasMatch(trimmed)) return true;
  if (_reUuid.hasMatch(trimmed)) return true;
  if (_reDigits.hasMatch(trimmed)) return true;
  if (trimmed.length >= 16 &&
      !trimmed.contains(' ') &&
      _reSlug.hasMatch(trimmed)) {
    return true;
  }
  return false;
}

DateTime? _parseTxDateTime(dynamic val) {
  if (val == null) return null;
  if (val is DateTime) return val.isUtc ? val.toLocal() : val;
  if (val is int) {
    final int ms = val < 100000000000 ? val * 1000 : val;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
  }
  final String str = val.toString().trim();
  if (str.isEmpty || str.toLowerCase() == 'null') return null;

  final int? intVal = int.tryParse(str);
  if (intVal != null && str.length >= 9) {
    final int ms = intVal < 10000000000 ? intVal * 1000 : intVal;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
  }

  final DateTime? iso = DateTime.tryParse(str);
  if (iso != null) {
    return iso.isUtc ? iso.toLocal() : iso;
  }

  final Match? match = _reDmyDate.firstMatch(str);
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
  return null;
}

class _Tx {
  final bool isIncome;
  final bool isOnline;
  final bool hasInvoice;
  final bool resolved;
  final String category;
  final String description;
  final String displayDate;
  final String displayTime;
  final String rawInvoice;
  final String transactionId;
  final double amount;

  const _Tx({
    required this.isIncome,
    required this.isOnline,
    required this.hasInvoice,
    required this.resolved,
    required this.category,
    required this.description,
    required this.displayDate,
    required this.displayTime,
    required this.rawInvoice,
    required this.transactionId,
    required this.amount,
  });
}

String _txIdOf(Map m) =>
    (m['id'] ??
            m['_id'] ??
            m['transactionId'] ??
            m['transaction_id'] ??
            m['transId'] ??
            m['txId'] ??
            '')
        .toString()
        .trim();

final Expando<_Tx> _txCache = Expando<_Tx>();

_Tx _txFor(Map rawItem, TransactionsController controller) {
  final cached = _txCache[rawItem];
  if (cached != null && cached.resolved) return cached;
  final parsed = _parseTx(rawItem, controller);
  _txCache[rawItem] = parsed;
  return parsed;
}

_Tx _parseTx(Map rawItem, TransactionsController controller) {
  final Map<String, dynamic> item = rawItem is Map<String, dynamic>
      ? rawItem
      : Map<String, dynamic>.from(rawItem);

  final String type = (item['type'] ?? item['transactionType'] ?? '')
      .toString()
      .toLowerCase();
  final bool isIncome = type == 'income' || type == 'credit';

  String rawDesc =
      (item['description'] ??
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
      lowerDesc == 'credit transaction' ||
      lowerDesc == 'debit transaction' ||
      _isLikelyId(rawDesc)) {
    rawDesc = '';
  }

  final String rawTitle = (item['title'] ?? item['name'] ?? '')
      .toString()
      .trim();
  final String lowerTitle = rawTitle.toLowerCase();
  final bool isValidTitle =
      rawTitle.isNotEmpty &&
      lowerTitle != 'null' &&
      lowerTitle != 'credit transaction' &&
      lowerTitle != 'debit transaction' &&
      !_isLikelyId(rawTitle);

  dynamic rawPayment =
      item['paymentType'] ??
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
  final bool isOnline =
      paymentStr == 'ONLINE' ||
      paymentStr == 'UPI' ||
      paymentStr == 'CARD' ||
      paymentStr == 'NET_BANKING' ||
      paymentStr == 'NETBANKING' ||
      paymentStr == 'BANK' ||
      paymentStr == 'WALLET' ||
      paymentStr.contains('ONLINE') ||
      (rawPayment == null && item.toString().toUpperCase().contains('ONLINE'));

  String? findCategoryNameById(String id) {
    if (id.isEmpty) return null;
    String? searchList(dynamic list) {
      if (list is List) {
        for (final cat in list) {
          if (cat is Map) {
            final catId =
                (cat['id'] ??
                        cat['_id'] ??
                        cat['categoryId'] ??
                        cat['category_id'])
                    ?.toString()
                    .trim();
            if (catId != null && catId == id) {
              final name =
                  (cat['name'] ??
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
      final String? matched =
          searchList(ctrl.categories) ??
          searchList(ctrl.categoryList) ??
          searchList(ctrl.allCategories) ??
          searchList(ctrl.expenseCategories) ??
          searchList(ctrl.incomeCategories) ??
          searchList(ctrl.expenseCategoryList) ??
          searchList(ctrl.incomeCategoryList);
      if (matched != null) return matched;
    } catch (_) {}
    try {
      final storageCats =
          GetStorage().read('categories') ??
          GetStorage().read('categoryList') ??
          GetStorage().read('allCategories') ??
          GetStorage().read('expenseCategories') ??
          GetStorage().read('incomeCategories');
      final String? matched = searchList(storageCats);
      if (matched != null) return matched;
    } catch (_) {}
    return null;
  }

  String category = '';
  String targetId = '';
  final dynamic txCat = item['transactionCategory'];
  if (txCat is List && txCat.isNotEmpty) {
    final first = txCat.first;
    if (first is Map) {
      final catObj = first['category'] is Map ? first['category'] : first;
      final name =
          (catObj['name'] ?? catObj['title'] ?? catObj['categoryName'] ?? '')
              .toString()
              .trim();
      if (name.isNotEmpty && !_isLikelyId(name)) {
        category = name;
      } else {
        targetId = (catObj['id'] ?? catObj['_id'] ?? name).toString().trim();
      }
    } else if (first != null) {
      targetId = first.toString().trim();
    }
  } else if (txCat is Map) {
    final catObj = txCat['category'] is Map ? txCat['category'] : txCat;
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
  if (category.isEmpty) {
    final dynamic rawCategory =
        item['category'] ??
        item['categoryName'] ??
        item['category_name'] ??
        item['selectedCategory'] ??
        item['expenseCategory'] ??
        item['incomeCategory'] ??
        item['categoryTitle'];
    if (rawCategory is Map) {
      final name =
          (rawCategory['name'] ??
                  rawCategory['title'] ??
                  rawCategory['categoryName'] ??
                  '')
              .toString()
              .trim();
      if (name.isNotEmpty && !_isLikelyId(name)) {
        category = name;
      } else {
        targetId = (rawCategory['id'] ?? rawCategory['_id'] ?? name)
            .toString()
            .trim();
      }
    } else if (rawCategory is List && rawCategory.isNotEmpty) {
      final first = rawCategory.first;
      if (first is Map) {
        final catObj = first['category'] is Map ? first['category'] : first;
        final name = (catObj['name'] ?? catObj['title'] ?? '')
            .toString()
            .trim();
        if (name.isNotEmpty && !_isLikelyId(name)) {
          category = name;
        } else {
          targetId = (catObj['id'] ?? catObj['_id'] ?? name).toString().trim();
        }
      } else if (first != null) {
        targetId = first.toString().trim();
      }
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
    targetId =
        (item['categoryId'] ??
                item['category_id'] ??
                item['transactionCategoryId'] ??
                '')
            .toString()
            .trim();
  }

  bool unresolved = false;
  if (category.isEmpty && targetId.isNotEmpty) {
    final matched = findCategoryNameById(targetId);
    if (matched != null && matched.isNotEmpty) {
      category = matched;
    } else {
      unresolved = true;
    }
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

  final DateTime? parsedDt =
      _parseTxDateTime(item['localTimeZone']) ??
      _parseTxDateTime(item['createdAt']) ??
      _parseTxDateTime(item['dateOfTransaction']) ??
      _parseTxDateTime(item['transactionDate']) ??
      _parseTxDateTime(item['date']);

  final String rawDateString =
      (item['localTimeZone'] ??
              item['dateOfTransaction'] ??
              item['transactionDate'] ??
              item['date'] ??
              item['createdAt'] ??
              '')
          .toString()
          .trim();

  String displayDate = '';
  String displayTime = '';

  if (parsedDt != null) {
    displayDate =
        '${parsedDt.day.toString().padLeft(2, '0')} ${_months[parsedDt.month - 1]} ${parsedDt.year}';
    int hour = parsedDt.hour;
    final int minute = parsedDt.minute;
    final String period = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    displayTime =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  } else if (rawDateString.isNotEmpty && rawDateString != 'null') {
    displayDate = rawDateString.contains('T')
        ? rawDateString.split('T')[0]
        : rawDateString;
  }

  final String rawInvoice =
      (item['invoice'] ??
              item['image'] ??
              item['receipt'] ??
              item['attachment'] ??
              item['bill'] ??
              '')
          .toString()
          .trim();
  final bool hasInvoice =
      rawInvoice.isNotEmpty &&
      rawInvoice.toLowerCase() != 'null' &&
      rawInvoice != 'false' &&
      rawInvoice.length > 4;

  final double transactionAmount =
      double.tryParse(
        (item['amount'] ?? '0').toString().replaceAll(_reAmountJunk, '').trim(),
      ) ??
      0.0;

  final String transactionId =
      (item['id'] ??
              item['_id'] ??
              item['transactionId'] ??
              item['transaction_id'] ??
              item['transId'] ??
              item['txId'] ??
              '')
          .toString()
          .trim();

  return _Tx(
    isIncome: isIncome,
    isOnline: isOnline,
    hasInvoice: hasInvoice,
    resolved: !unresolved,
    category: category,
    description: description,
    displayDate: displayDate,
    displayTime: displayTime,
    rawInvoice: rawInvoice,
    transactionId: transactionId,
    amount: transactionAmount,
  );
}

class _PinnedDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Object? rebuildKey;
  final Widget child;

  _PinnedDelegate({required this.height, required this.child, this.rebuildKey});

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(height: height, child: child);
  }

  @override
  bool shouldRebuild(covariant _PinnedDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.rebuildKey != rebuildKey;
  }
}

class TransactionsMobileView extends StatefulWidget {
  const TransactionsMobileView({super.key});

  @override
  State<TransactionsMobileView> createState() => _TransactionsMobileViewState();
}

class _TransactionsMobileViewState extends State<TransactionsMobileView> {
  static const double _maxContentWidth = 700;

  static const List<List<String>> _dateOptions = [
    ['TODAY', 'Today'],
    ['WEEK', 'This Week'],
    ['ONE_MONTH', '1 Month'],
    ['THREE_MONTHS', '3 Months'],
    ['SIX_MONTHS', '6 Months'],
    ['ALL', 'All'],
  ];

  final Map<Key, double> _dragOffsets = <Key, double>{};
  final Map<Key, bool> _isDraggingMap = <Key, bool>{};

  @override
  void dispose() {
    _dragOffsets.clear();
    _isDraggingMap.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<TransactionsController>(
      builder: (controller) {
        if (!controller.hasRequestedHistory) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            if (controller.cardId.isEmpty) {
              debugPrint('ERROR: Selected card ID is empty');
              debugPrint('Transaction API not called');
              return;
            }
            controller.hasRequestedHistory = true;
            debugPrint('Selected Card ID: ${controller.cardId}');
            debugPrint('Selected Card Name: ${controller.cardName}');

            getTransactionHistory(context, controller);
          });
        }

        final List<DropdownMenuItem<String>> uniqueCardDropdownItems = [];
        final Set<String> seenCardIds = {};

        for (final card in controller.cards) {
          final String id =
              (card['id'] ??
                      card['cardId'] ??
                      card['_id'] ??
                      card['card_id'] ??
                      '')
                  .toString()
                  .trim();

          if (id.isEmpty || id == 'null' || seenCardIds.contains(id)) {
            continue;
          }
          seenCardIds.add(id);

          final String name =
              (card['cardName'] ?? card['title'] ?? card['name'] ?? 'My Card')
                  .toString()
                  .trim();
          uniqueCardDropdownItems.add(
            DropdownMenuItem<String>(
              value: id,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 150.w),
                child: Text(
                  name.isNotEmpty ? name : 'Card',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'GTWalsheimPro',
                    fontSize: 14.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }

        final String? selectedDropdownCardId =
            (controller.cardId.isNotEmpty &&
                seenCardIds.contains(controller.cardId))
            ? controller.cardId
            : (uniqueCardDropdownItems.isNotEmpty
                  ? uniqueCardDropdownItems.first.value
                  : null);

        if (selectedDropdownCardId != null &&
            controller.cardId != selectedDropdownCardId) {
          controller.cardId = selectedDropdownCardId;
        }

        final String currencySymbol =
            (GetStorage().read('currencySymbol') ??
                    GetStorage().read('currency') ??
                    GetStorage().read('userCurrencySymbol') ??
                    GetStorage().read('selectedCurrency') ??
                    '₹')
                .toString()
                .trim();
        final String tabCurrency = (GetStorage().read('currencySymbol') ?? '₹')
            .toString();

        final List<dynamic> filteredTransactions = controller.transactions
            .where((item) {
              final String type =
                  (item['type'] ?? item['transactionType'] ?? 'DEBIT')
                      .toString()
                      .toUpperCase()
                      .trim();
              final bool isIncome = type == 'CREDIT' || type == 'INCOME';
              if (controller.selectedIndex == 0) return isIncome;
              if (controller.selectedIndex == 1) return !isIncome;
              return true;
            })
            .toList();

        final bool showLoading =
            controller.isLoading && controller.transactions.isEmpty;

        final List<Key> itemKeys = <Key>[];
        final Map<Key, int> keyToIndex = <Key, int>{};
        for (int i = 0; i < filteredTransactions.length; i++) {
          final Map raw = filteredTransactions[i] as Map;
          final String id = _txIdOf(raw);
          Key k = id.isNotEmpty ? ValueKey<String>('tx_$id') : ObjectKey(raw);
          if (keyToIndex.containsKey(k)) {
            k = ValueKey<String>('dup_${i}_$id');
          }
          itemKeys.add(k);
          keyToIndex[k] = i;
        }

        final String currentDateVal = controller.selectedDate.toUpperCase();
        final String selectedDateValue =
            _dateOptions.any((o) => o[0] == currentDateVal)
            ? currentDateVal
            : 'TODAY';

        return MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.15,
          child: Scaffold(
            backgroundColor: ColorCode.backgroundColor,
            appBar: CommonAppBar(
              title: 'Transactions',
              centerTitle: true,
              showDrawer: false,
              leading: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Get.back(),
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
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                                  Icons.arrow_back_ios_new,
                                  color: Colors.black,
                                  size: 18,
                                ),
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double hPad = max(
                    12.w,
                    (constraints.maxWidth - _maxContentWidth) / 2,
                  );

                  return RefreshIndicator(
                    color: ColorCode.redColor,
                    backgroundColor: ColorCode.darkNavyColor,
                    onRefresh: () async {
                      controller.hasRequestedHistory = true;
                      await getTransactionHistory(context, controller);
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(hPad, 12.h, hPad, 8.h),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Container(
                                    height: 38.h,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ColorCode.darkNavyColor,
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        isExpanded: false,
                                        menuMaxHeight: 280.h,
                                        dropdownColor: ColorCode.darkBlue,
                                        hint: Text(
                                          'Select Card',
                                          style: TextStyle(
                                            fontFamily: 'GTWalsheimPro',
                                            fontSize: 14.sp,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        value: selectedDropdownCardId,
                                        icon: Icon(
                                          Icons.keyboard_arrow_down,
                                          color: ColorCode.whiteColor,
                                          size: 18.sp,
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'GTWalsheimPro',
                                          fontSize: 14.sp,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        items: uniqueCardDropdownItems,
                                        onChanged: (value) async {
                                          if (value == null ||
                                              value == controller.cardId) {
                                            return;
                                          }
                                          final selectedCard = controller.cards
                                              .firstWhere(
                                                (card) {
                                                  final id =
                                                      (card['id'] ??
                                                              card['cardId'] ??
                                                              card['_id'] ??
                                                              '')
                                                          .toString()
                                                          .trim();
                                                  return id == value;
                                                },
                                                orElse: () =>
                                                    <String, dynamic>{},
                                              );
                                          final name =
                                              (selectedCard['cardName'] ??
                                                      selectedCard['title'] ??
                                                      selectedCard['name'] ??
                                                      'My Card')
                                                  .toString();

                                          controller.selectCard(
                                            selectedCardId: value,
                                            selectedCardName: name,
                                          );
                                          controller.hasRequestedHistory = true;
                                          await getTransactionHistory(
                                            context,
                                            controller,
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Container(
                                  height: 38.h,
                                  constraints: BoxConstraints(minWidth: 96.w),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ColorCode.darkNavyColor,
                                    borderRadius: BorderRadius.circular(12.r),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                    ),
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 100),
                                    child: controller.isLoading
                                        ? Row(
                                            key: const ValueKey('loading_date'),
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                height: 14.w,
                                                width: 10.w,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 1.5,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(ColorCode.whiteColor),
                                                ),
                                              ),
                                              SizedBox(width: 6.w),
                                              Text(
                                                'Loading...',
                                                style: TextStyle(
                                                  fontFamily: 'GTWalsheimPro',
                                                  fontSize: 12.sp,
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          )
                                        : DropdownButtonHideUnderline(
                                            key: const ValueKey(
                                              'dropdown_date',
                                            ),
                                            child: DropdownButton<String>(
                                              isExpanded: false,
                                              isDense: true,
                                              value: selectedDateValue,
                                              focusColor: ColorCode.greenColor,
                                              icon: Icon(
                                                Icons.keyboard_arrow_down,
                                                color: ColorCode.whiteColor,
                                                size: 20.sp,
                                              ),
                                              dropdownColor: ColorCode.darkBlue,
                                              style: TextStyle(
                                                fontFamily: 'GTWalsheimPro',
                                                fontSize: 12.sp,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              items: _dateOptions
                                                  .map(
                                                    (
                                                      o,
                                                    ) => DropdownMenuItem<String>(
                                                      value: o[0],
                                                      child: Text(
                                                        o[1],
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontFamily:
                                                              'GTWalsheimPro',
                                                          fontSize: 12.sp,
                                                          color: Colors.white,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                              onChanged: (value) {
                                                if (value == null ||
                                                    value ==
                                                        controller
                                                            .selectedDate) {
                                                  return;
                                                }
                                                controller.hasRequestedHistory =
                                                    true;
                                                controller.changeDate(value);
                                                getTransactionHistory(
                                                  context,
                                                  controller,
                                                );
                                              },
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _PinnedDelegate(
                            height: 72.h,
                            rebuildKey: Object.hash(
                              controller.totalCreditAmount,
                              controller.totalDebitAmount,
                              controller.selectedIndex,
                              tabCurrency,
                            ),
                            child: Container(
                              color: ColorCode.backgroundColor,
                              padding: EdgeInsets.fromLTRB(
                                hPad,
                                6.h,
                                hPad,
                                6.h,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        controller.selectTab(0);
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8.w,
                                          vertical: 4.h,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            28.r,
                                          ),
                                          color: controller.selectedIndex == 0
                                              ? ColorCode.blue
                                              : ColorCode.darkNavyColor,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Income',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'GTWalsheimPro',
                                                fontSize: 14.sp,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            SizedBox(height: 2.h),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                '$tabCurrency ${controller.totalCreditAmount.toStringAsFixed(2)}',
                                                maxLines: 1,
                                                style: TextStyle(
                                                  fontFamily: 'GTWalsheimPro',
                                                  fontSize: 16.sp,
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 14.w),
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        controller.selectTab(1);
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8.w,
                                          vertical: 4.h,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            28.r,
                                          ),
                                          color: controller.selectedIndex == 1
                                              ? ColorCode.redColor
                                              : ColorCode.darkNavyColor,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Expense',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'GTWalsheimPro',
                                                fontSize: 14.sp,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            SizedBox(height: 2.h),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                '$tabCurrency ${controller.totalDebitAmount.toStringAsFixed(2)}',
                                                maxLines: 1,
                                                style: TextStyle(
                                                  fontFamily: 'GTWalsheimPro',
                                                  fontSize: 16.sp,
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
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
                          ),
                        ),
                        if (showLoading)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (filteredTransactions.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                'No transactions found',
                                style: TextStyle(
                                  fontFamily: 'GTWalsheimPro',
                                  fontSize: 16.sp,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(hPad, 8.h, hPad, 16.h),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final Key itemKey = itemKeys[index];
                                  final raw = filteredTransactions[index];
                                  if (raw is! Map) {
                                    return SizedBox.shrink(key: itemKey);
                                  }

                                  final _Tx tx = _txFor(raw, controller);
                                  final bool isIncome = tx.isIncome;
                                  final bool isOnline = tx.isOnline;
                                  final Color tone = isIncome
                                      ? ColorCode.greenColor
                                      : ColorCode.redColor;
                                  final Color chipFg = isOnline
                                      ? const Color(0xFF2F66EE)
                                      : const Color(0xFF6C727F);
                                  final String desc = tx.description.trim();
                                  final bool hasDesc =
                                      desc.isNotEmpty && desc != '.';
                                  final double stopWidth =
                                      (MediaQuery.sizeOf(context).width * 0.30)
                                          .clamp(96.0, 140.0);

                                  return StatefulBuilder(
                                    key: itemKey,
                                    builder: (itemContext, setItemState) {
                                      final double targetOffset =
                                          _dragOffsets[itemKey] ?? 0.0;
                                      final bool isDragging =
                                          _isDraggingMap[itemKey] ?? false;

                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onHorizontalDragStart: (_) {
                                          setItemState(() {
                                            _isDraggingMap[itemKey] = true;
                                          });
                                        },
                                        onHorizontalDragUpdate: (details) {
                                          final double delta =
                                              details.primaryDelta ?? 0.0;
                                          double nextOffset =
                                              _dragOffsets[itemKey] ?? 0.0;
                                          if (nextOffset + delta > 0.0) {
                                            nextOffset = 0.0;
                                          } else if (nextOffset + delta <
                                              -stopWidth) {
                                            nextOffset += delta * 0.2;
                                            if (nextOffset <
                                                -stopWidth - 20.0) {
                                              nextOffset = -stopWidth - 20.0;
                                            }
                                          } else {
                                            nextOffset += delta;
                                          }
                                          setItemState(() {
                                            _isDraggingMap[itemKey] = true;
                                            _dragOffsets[itemKey] = nextOffset;
                                          });
                                        },
                                        onHorizontalDragEnd: (details) {
                                          final double velocity =
                                              details.primaryVelocity ?? 0.0;
                                          final double current =
                                              _dragOffsets[itemKey] ?? 0.0;
                                          final double snappedOffset;
                                          if (velocity < -250) {
                                            snappedOffset = -stopWidth;
                                          } else if (velocity > 250) {
                                            snappedOffset = 0.0;
                                          } else if (current.abs() >=
                                              stopWidth / 2) {
                                            snappedOffset = -stopWidth;
                                          } else {
                                            snappedOffset = 0.0;
                                          }
                                          setItemState(() {
                                            _isDraggingMap[itemKey] = false;
                                            _dragOffsets[itemKey] =
                                                snappedOffset;
                                          });
                                        },
                                        onHorizontalDragCancel: () {
                                          final double current =
                                              _dragOffsets[itemKey] ?? 0.0;
                                          setItemState(() {
                                            _isDraggingMap[itemKey] = false;
                                            _dragOffsets[itemKey] =
                                                current.abs() >= stopWidth / 2
                                                ? -stopWidth
                                                : 0.0;
                                          });
                                        },
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween<double>(
                                            end: targetOffset,
                                          ),
                                          duration: isDragging
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 200,
                                                ),
                                          curve: Curves.easeOutCubic,
                                          builder: (animContext, animatedOffset, cardChild) {
                                            return Stack(
                                              children: [
                                                if (animatedOffset < -0.5)
                                                  Positioned.fill(
                                                    child: Container(
                                                      margin: EdgeInsets.only(
                                                        bottom: 7.h,
                                                      ),
                                                      alignment:
                                                          Alignment.centerRight,
                                                      child: Container(
                                                        width: stopWidth,
                                                        decoration: BoxDecoration(
                                                          color: isIncome
                                                              ? ColorCode.blue
                                                              : ColorCode
                                                                    .redColor,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                10.r,
                                                              ),
                                                        ),
                                                        child: Material(
                                                          color: Colors
                                                              .transparent,
                                                          child: InkWell(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  10.r,
                                                                ),
                                                            onTap: () async {
                                                              setItemState(() {
                                                                _isDraggingMap[itemKey] =
                                                                    false;
                                                                _dragOffsets[itemKey] =
                                                                    0.0;
                                                              });

                                                              final String
                                                              amountText =
                                                                  '$currencySymbol ${tx.amount.toStringAsFixed(1)}';
                                                              final bool?
                                                              confirmed = await Get.dialog<bool>(
                                                                Dialog(
                                                                  backgroundColor:
                                                                      ColorCode
                                                                          .white,
                                                                  insetPadding:
                                                                      EdgeInsets.symmetric(
                                                                        horizontal:
                                                                            24.w,
                                                                      ),
                                                                  shape: RoundedRectangleBorder(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          20.r,
                                                                        ),
                                                                    side: BorderSide(
                                                                      color: Colors
                                                                          .white
                                                                          .withValues(
                                                                            alpha:
                                                                                0.12,
                                                                          ),
                                                                      width: 1,
                                                                    ),
                                                                  ),
                                                                  child: Padding(
                                                                    padding:
                                                                        EdgeInsets.all(
                                                                          20.w,
                                                                        ),
                                                                    child: Column(
                                                                      mainAxisSize:
                                                                          MainAxisSize
                                                                              .min,
                                                                      children: [
                                                                        Container(
                                                                          width:
                                                                              50.w,
                                                                          height:
                                                                              50.w,
                                                                          decoration: BoxDecoration(
                                                                            color: ColorCode.redColor.withValues(
                                                                              alpha: 0.14,
                                                                            ),
                                                                            shape:
                                                                                BoxShape.circle,
                                                                          ),
                                                                          child: Icon(
                                                                            Icons.delete_outline_rounded,
                                                                            color:
                                                                                ColorCode.redColor,
                                                                            size:
                                                                                26.sp,
                                                                          ),
                                                                        ),
                                                                        SizedBox(
                                                                          height:
                                                                              10.h,
                                                                        ),
                                                                        Text(
                                                                          'Delete Transaction',
                                                                          textAlign:
                                                                              TextAlign.center,
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'GTWalsheimPro',
                                                                            fontSize:
                                                                                18.sp,
                                                                            color:
                                                                                ColorCode.darknavy,
                                                                            fontWeight:
                                                                                FontWeight.w700,
                                                                          ),
                                                                        ),
                                                                        SizedBox(
                                                                          height:
                                                                              8.h,
                                                                        ),
                                                                        Text(
                                                                          'Are you sure you want to delete  $amountText from your transactions ?',
                                                                          textAlign:
                                                                              TextAlign.center,
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'GTWalsheimPro',
                                                                            fontSize:
                                                                                12.sp,
                                                                            color:
                                                                                Colors.grey.shade600,
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                          ),
                                                                        ),
                                                                        SizedBox(
                                                                          height:
                                                                              20.h,
                                                                        ),
                                                                        Row(
                                                                          children: [
                                                                            Expanded(
                                                                              child: OutlinedButton(
                                                                                onPressed: () => Get.back(
                                                                                  result: false,
                                                                                ),
                                                                                style: OutlinedButton.styleFrom(
                                                                                  minimumSize: Size(
                                                                                    0,
                                                                                    42.h,
                                                                                  ),
                                                                                  side: BorderSide(
                                                                                    color: Colors.white.withValues(
                                                                                      alpha: 0.2,
                                                                                    ),
                                                                                  ),
                                                                                  shape: RoundedRectangleBorder(
                                                                                    borderRadius: BorderRadius.circular(
                                                                                      12.r,
                                                                                    ),
                                                                                  ),
                                                                                ),
                                                                                child: Text(
                                                                                  'Cancel',
                                                                                  style: TextStyle(
                                                                                    fontFamily: 'GTWalsheimPro',
                                                                                    fontSize: 14.sp,
                                                                                    color: ColorCode.darknavy,
                                                                                    fontWeight: FontWeight.w600,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            ),
                                                                            SizedBox(
                                                                              width: 12.w,
                                                                            ),
                                                                            Expanded(
                                                                              child: ElevatedButton(
                                                                                onPressed: () => Get.back(
                                                                                  result: true,
                                                                                ),
                                                                                style: ElevatedButton.styleFrom(
                                                                                  backgroundColor: ColorCode.redColor,
                                                                                  foregroundColor: Colors.white,
                                                                                  elevation: 0,
                                                                                  minimumSize: Size(
                                                                                    0,
                                                                                    42.h,
                                                                                  ),
                                                                                  shape: RoundedRectangleBorder(
                                                                                    borderRadius: BorderRadius.circular(
                                                                                      12.r,
                                                                                    ),
                                                                                  ),
                                                                                ),
                                                                                child: Text(
                                                                                  'Delete',
                                                                                  style: TextStyle(
                                                                                    fontFamily: 'GTWalsheimPro',
                                                                                    fontSize: 14.sp,
                                                                                    color: Colors.white,
                                                                                    fontWeight: FontWeight.w700,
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
                                                                barrierDismissible:
                                                                    true,
                                                              );

                                                              if (confirmed !=
                                                                      true ||
                                                                  !context
                                                                      .mounted) {
                                                                return;
                                                              }
                                                              _dragOffsets
                                                                  .remove(
                                                                    itemKey,
                                                                  );
                                                              _isDraggingMap
                                                                  .remove(
                                                                    itemKey,
                                                                  );
                                                              controller
                                                                  .transactions
                                                                  .remove(raw);
                                                              controller
                                                                  .update();
                                                              deleteTransactionApi(
                                                                context:
                                                                    context,
                                                                controller:
                                                                    controller,
                                                                transactionId: tx
                                                                    .transactionId,
                                                                filter: controller
                                                                    .selectedDateFilter,
                                                              );
                                                            },
                                                            child: Center(
                                                              child: Row(
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment
                                                                        .center,
                                                                children: [
                                                                  Icon(
                                                                    Icons
                                                                        .delete_outline_rounded,
                                                                    color: Colors
                                                                        .white,
                                                                    size: 20.sp,
                                                                  ),
                                                                  SizedBox(
                                                                    width: 4.w,
                                                                  ),
                                                                  Text(
                                                                    'Delete',
                                                                    style: TextStyle(
                                                                      fontFamily:
                                                                          'GTWalsheimPro',
                                                                      fontSize:
                                                                          12.sp,
                                                                      color: Colors
                                                                          .white,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .bold,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                Transform.translate(
                                                  offset: Offset(
                                                    animatedOffset,
                                                    0,
                                                  ),
                                                  child: GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () {
                                                      if ((_dragOffsets[itemKey] ??
                                                              0.0) <
                                                          -5.0) {
                                                        setItemState(() {
                                                          _isDraggingMap[itemKey] =
                                                              false;
                                                          _dragOffsets[itemKey] =
                                                              0.0;
                                                        });
                                                      }
                                                    },
                                                    child: cardChild,
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                          child: RepaintBoundary(
                                            child: Container(
                                              width: double.infinity,
                                              margin: EdgeInsets.only(
                                                bottom: 7.h,
                                              ),
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 12.w,
                                                vertical: 3.h,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(10.r),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                          alpha: 0.04,
                                                        ),
                                                    blurRadius: 6,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Expanded(
                                                        child: Wrap(
                                                          spacing: 6.w,
                                                          runSpacing: 4.h,
                                                          crossAxisAlignment:
                                                              WrapCrossAlignment
                                                                  .center,
                                                          children: [
                                                            Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                SizedBox(
                                                                  height: 14.w,
                                                                  width: 14.w,
                                                                  child: Image.asset(
                                                                    isIncome
                                                                        ? 'Assets/Income.webp'
                                                                        : 'Assets/Expense.webp',
                                                                    cacheWidth:
                                                                        40,
                                                                    gaplessPlayback:
                                                                        true,
                                                                    errorBuilder: (_, _, _) => Icon(
                                                                      isIncome
                                                                          ? Icons.arrow_downward_rounded
                                                                          : Icons.arrow_upward_rounded,
                                                                      size:
                                                                          13.sp,
                                                                      color:
                                                                          tone,
                                                                    ),
                                                                  ),
                                                                ),
                                                                SizedBox(
                                                                  width: 8.w,
                                                                ),
                                                                Text(
                                                                  isIncome
                                                                      ? 'Income'
                                                                      : 'Expense',
                                                                  style: TextStyle(
                                                                    fontFamily:
                                                                        'GTWalsheimPro',
                                                                    fontSize:
                                                                        12.sp,
                                                                    color: tone,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            Container(
                                                              padding:
                                                                  EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        6.w,
                                                                    vertical:
                                                                        2.h,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color: isOnline
                                                                    ? const Color(
                                                                        0xFFE8F1FF,
                                                                      )
                                                                    : const Color(
                                                                        0xFFF1F2F6,
                                                                      ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      4.r,
                                                                    ),
                                                              ),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Icon(
                                                                    isOnline
                                                                        ? Icons
                                                                              .credit_card_rounded
                                                                        : Icons
                                                                              .payments_outlined,
                                                                    size: 11.sp,
                                                                    color:
                                                                        chipFg,
                                                                  ),
                                                                  SizedBox(
                                                                    width: 3.w,
                                                                  ),
                                                                  Text(
                                                                    isOnline
                                                                        ? 'Online'
                                                                        : 'Cash',
                                                                    style: TextStyle(
                                                                      fontFamily:
                                                                          'GTWalsheimPro',
                                                                      fontSize:
                                                                          10.sp,
                                                                      color:
                                                                          chipFg,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      SizedBox(width: 8.w),
                                                      Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .end,
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Text(
                                                            tx.displayDate,
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              fontFamily:
                                                                  'GTWalsheimPro',
                                                              fontSize: 12.sp,
                                                              color: ColorCode
                                                                  .lightPurpleBlue,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                          if (tx
                                                              .displayTime
                                                              .isNotEmpty) ...[
                                                            SizedBox(
                                                              height: 1.h,
                                                            ),
                                                            Text(
                                                              tx.displayTime,
                                                              maxLines: 1,
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    'GTWalsheimPro',
                                                                fontSize: 10.sp,
                                                                color:
                                                                    const Color(
                                                                      0xFF8F94BC,
                                                                    ),
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                  SizedBox(height: 1.h),
                                                  Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .center,
                                                    children: [
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                              tx.category,
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    'GTWalsheimPro',
                                                                fontSize: 12.sp,
                                                                color: tone,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                            ),
                                                            Text(
                                                              desc,
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    'GTWalsheimPro',
                                                                fontSize: 14.sp,
                                                                color: hasDesc
                                                                    ? ColorCode
                                                                          .blacktextColor
                                                                    : Colors
                                                                          .grey,
                                                                fontWeight:
                                                                    hasDesc
                                                                    ? FontWeight
                                                                          .bold
                                                                    : FontWeight
                                                                          .w400,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      if (tx.hasInvoice) ...[
                                                        SizedBox(width: 10.w),
                                                        Container(
                                                          width: 36.w,
                                                          height: 36.w,
                                                          clipBehavior:
                                                              Clip.antiAlias,
                                                          decoration: BoxDecoration(
                                                            color: const Color(
                                                              0xFFF7F8FC,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  6.r,
                                                                ),
                                                            border: Border.all(
                                                              color:
                                                                  const Color(
                                                                    0xFFE2E5F2,
                                                                  ),
                                                            ),
                                                          ),
                                                          child:
                                                              tx.rawInvoice
                                                                  .toLowerCase()
                                                                  .startsWith(
                                                                    'http',
                                                                  )
                                                              ? Image.network(
                                                                  tx.rawInvoice,
                                                                  fit: BoxFit
                                                                      .cover,
                                                                  cacheWidth:
                                                                      120,
                                                                  gaplessPlayback:
                                                                      true,
                                                                  errorBuilder:
                                                                      (
                                                                        _,
                                                                        _,
                                                                        _,
                                                                      ) => Icon(
                                                                        Icons
                                                                            .receipt_rounded,
                                                                        color: const Color(
                                                                          0xFF8F94BC,
                                                                        ),
                                                                        size: 18
                                                                            .sp,
                                                                      ),
                                                                )
                                                              : Image.file(
                                                                  File(
                                                                    tx.rawInvoice,
                                                                  ),
                                                                  fit: BoxFit
                                                                      .cover,
                                                                  cacheWidth:
                                                                      120,
                                                                  gaplessPlayback:
                                                                      true,
                                                                  errorBuilder:
                                                                      (
                                                                        _,
                                                                        _,
                                                                        _,
                                                                      ) => Icon(
                                                                        Icons
                                                                            .receipt_rounded,
                                                                        color: const Color(
                                                                          0xFF8F94BC,
                                                                        ),
                                                                        size: 18
                                                                            .sp,
                                                                      ),
                                                                ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  SizedBox(height: 2.h),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.end,
                                                    children: [
                                                      Flexible(
                                                        child: FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          alignment: Alignment
                                                              .centerRight,
                                                          child: Text(
                                                            '$currencySymbol ${tx.amount.toStringAsFixed(1)}',
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              fontFamily:
                                                                  'GTWalsheimPro',
                                                              fontSize: 16.sp,
                                                              color: tone,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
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
                                      );
                                    },
                                  );
                                },
                                childCount: filteredTransactions.length,
                                findChildIndexCallback: (Key key) =>
                                    keyToIndex[key],
                                addAutomaticKeepAlives: false,
                                addRepaintBoundaries: true,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
