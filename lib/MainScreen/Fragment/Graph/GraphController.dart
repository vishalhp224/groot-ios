import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeAPi/GetCards.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import 'package:groot/MainScreen/Fragment/Graph/Api/GetGraphApi.dart';
import 'package:groot/Model/ChartModel.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:intl/intl.dart';

class GraphController extends GetxController {
  String selectedType = 'Expense';
  String selectedPeriod = 'Month';
  Map<String, dynamic>? rawAnalyticsData;
  bool isLoadingData = false;
  bool isLoading = false;

  double totalIncome = 0.0;
  double totalExpense = 0.0;
  DateTime selectedDate = DateTime.now();

  List<dynamic> cards = [];
  String selectedCardId = 'OverAll';
  String selectedCardName = 'OverAll';

  String get cardId => selectedCardId;
  String get cardName => selectedCardName;

  List<GraphCategoryItem> categories = [];

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹ ',
    decimalDigits: 2,
  );

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<HomeController>()) {
      cards = List.from(Get.find<HomeController>().balanceCards);
    }
  }
  @override
  void onReady() {
    super.onReady();
    _initAnalytics();
  }

  Future<void> _initAnalytics() async {
    if (cards.isEmpty && Get.isRegistered<HomeController>()) {
      final homeCtrl = Get.find<HomeController>();
      await getCards(homeCtrl);
      cards = List.from(homeCtrl.balanceCards);
      debugPrint("Total cards in dropdown: ${cards.length}");
    }
    getAnalyticsGraphApi(this);
  }
  void loadAnalyticsFromApi(Map<String, dynamic> response) {
    debugPrint('[GRAPH] loadAnalyticsFromApi: $response');
    if (response['data'] is Map) {
      rawAnalyticsData = Map<String, dynamic>.from(response['data']);
    } else {
      rawAnalyticsData = Map<String, dynamic>.from(response);
    }
    applyAnalyticsData();
  }

  List<dynamic> _getCategoryRawList(dynamic source, bool isExpense) {
    if (source == null) return [];

    if (source is Map) {
      if (isExpense) {
        if (source['debit'] is List) return source['debit'] as List;
        if (source['expense'] is List) return source['expense'] as List;
      } else {
        if (source['credit'] is List) return source['credit'] as List;
        if (source['income'] is List) return source['income'] as List;
      }

      if (source['categories'] != null) {
        return _getCategoryRawList(source['categories'], isExpense);
      }

      final List<dynamic> list = [];
      source.forEach((key, val) {
        if (val is Map) {
          final m = Map<String, dynamic>.from(val);
          m['categoryName'] = m['categoryName'] ?? key;
          list.add(m);
        } else if (val is num || double.tryParse(val?.toString() ?? '') != null) {
          list.add({
            'categoryName': key,
            'totalCredit': val,
            'totalDebit': val,
          });
        }
      });
      return list;
    }

    if (source is List) {
      return source;
    }

    return [];
  }

  List<Map<String, dynamic>> _extractCardBreakdown(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) {
      return raw
          .where((e) => e != null && e is Map)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final List<Map<String, dynamic>> list = [];
      map.forEach((key, val) {
        if (val is Map) {
          final cardMap = Map<String, dynamic>.from(val);
          cardMap['cardId'] = cardMap['cardId'] ?? key;
          list.add(cardMap);
        }
      });
      return list;
    }
    return [];
  }

  void applyAnalyticsData() {
    if (rawAnalyticsData == null) return;
    final isExpense = selectedType == 'Expense';

    if (selectedCardId == 'OverAll') {
      Map<String, dynamic> summary = {};
      if (rawAnalyticsData!['overallSummary'] is Map) {
        summary = Map<String, dynamic>.from(rawAnalyticsData!['overallSummary']);
      } else if (rawAnalyticsData!['summary'] is Map) {
        summary = Map<String, dynamic>.from(rawAnalyticsData!['summary']);
      }

      totalIncome = double.tryParse(
          (summary['totalCredit'] ?? summary['income'] ?? rawAnalyticsData!['totalCredit'] ?? 0)
              .toString()) ??
          0.0;
      totalExpense = double.tryParse(
          (summary['totalDebit'] ?? summary['expense'] ?? rawAnalyticsData!['totalDebit'] ?? 0)
              .toString()) ??
          0.0;

      final rawList = _getCategoryRawList(rawAnalyticsData!['categoryWise'], isExpense);

      categories = rawList.map((item) {
        final map = (item is Map) ? item : <String, dynamic>{};
        final double debit = double.tryParse(
            (map['totalDebit'] ?? map['debit'] ?? map['expense'] ?? 0)
                .toString()) ??
            0.0;
        final double credit = double.tryParse(
            (map['totalCredit'] ?? map['credit'] ?? map['income'] ?? 0)
                .toString()) ??
            0.0;
        final double amount = isExpense ? debit : credit;
        final double finalAmount = (amount != 0.0)
            ? amount
            : (double.tryParse((map['amount'] ?? 0).toString()) ?? 0.0);

        final Color catColor = parseHexColor(map['color']);
        final String title =
        (map['categoryName'] ?? map['name'] ?? map['title'] ?? 'Category').toString();

        return GraphCategoryItem(
          title: title,
          amount: finalAmount,
          color: catColor,
          icon: parseCategoryIcon(map['icon'] ?? title),
          iconBgColor: catColor.withValues(alpha: 0.15),
          iconColor: catColor,
        );
      }).toList();

      if (totalExpense == 0.0 && isExpense && categories.isNotEmpty) {
        final sum = categories.fold(0.0, (s, e) => s + e.amount);
        if (sum > 0) totalExpense = sum;
      }
      if (totalIncome == 0.0 && !isExpense && categories.isNotEmpty) {
        final sum = categories.fold(0.0, (s, e) => s + e.amount);
        if (sum > 0) totalIncome = sum;
      }
    } else {
      final cardBreakdown =
      _extractCardBreakdown(rawAnalyticsData!['cardWiseCategoryBreakdown']);

      final cardData = cardBreakdown.firstWhere(
            (c) => (c['cardId'] ?? c['id'] ?? '').toString() == selectedCardId,
        orElse: () => <String, dynamic>{},
      );

      if (cardData.isNotEmpty) {
        totalIncome = double.tryParse(
            (cardData['totalCredit'] ?? cardData['income'] ?? 0).toString()) ??
            0.0;
        totalExpense = double.tryParse(
            (cardData['totalDebit'] ?? cardData['expense'] ?? 0).toString()) ??
            0.0;

        final rawList = _getCategoryRawList(
            cardData['categories'] ?? cardData['categoryWise'], isExpense);

        categories = rawList.map((item) {
          final map = (item is Map) ? item : <String, dynamic>{};
          final double debit = double.tryParse(
              (map['totalDebit'] ?? map['debit'] ?? map['expense'] ?? 0)
                  .toString()) ??
              0.0;
          final double credit = double.tryParse(
              (map['totalCredit'] ?? map['credit'] ?? map['income'] ?? 0)
                  .toString()) ??
              0.0;
          final double amount = isExpense ? debit : credit;
          final double finalAmount = (amount != 0.0)
              ? amount
              : (double.tryParse((map['amount'] ?? 0).toString()) ?? 0.0);

          final Color catColor = parseHexColor(map['color']);
          final String title =
          (map['categoryName'] ?? map['name'] ?? map['title'] ?? 'Category').toString();

          return GraphCategoryItem(
            title: title,
            amount: finalAmount,
            color: catColor,
            icon: parseCategoryIcon(map['icon'] ?? title),
            iconBgColor: catColor.withValues(alpha: 0.15),
            iconColor: catColor,
          );
        }).toList();

        if (totalExpense == 0.0 && isExpense && categories.isNotEmpty) {
          final sum = categories.fold(0.0, (s, e) => s + e.amount);
          if (sum > 0) totalExpense = sum;
        }
        if (totalIncome == 0.0 && !isExpense && categories.isNotEmpty) {
          final sum = categories.fold(0.0, (s, e) => s + e.amount);
          if (sum > 0) totalIncome = sum;
        }
      } else {
        totalIncome = 0.0;
        totalExpense = 0.0;
        categories = [];
      }
    }

    update();
  }

  void selectType(String type) {
    selectedType = type;
    applyAnalyticsData();
  }

  void selectCard({
    required String selectedCardId,
    required String selectedCardName,
  }) {
    this.selectedCardId = selectedCardId;
    this.selectedCardName = selectedCardName;
    applyAnalyticsData();
    getAnalyticsGraphApi(this);
  }

  void selectPeriod(String period) {
    selectedPeriod = period;
    update();
    getAnalyticsGraphApi(this);
  }

  String get formattedDate {
    if (selectedPeriod == 'Year') {
      return DateFormat('yyyy').format(selectedDate);
    } else if (selectedPeriod == 'Week') {
      final startOfWeek = selectedDate.subtract(
        Duration(days: selectedDate.weekday - 1),
      );
      final endOfWeek = startOfWeek.add(const Duration(days: 6));
      return '${DateFormat('dd MMM').format(startOfWeek)} - ${DateFormat('dd MMM').format(endOfWeek)}';
    } else {
      return DateFormat('MMM yyyy').format(selectedDate);
    }
  }

  void previousDate() {
    if (selectedPeriod == 'Year') {
      selectedDate = DateTime(
        selectedDate.year - 1,
        selectedDate.month,
        selectedDate.day,
      );
    } else if (selectedPeriod == 'Week') {
      selectedDate = selectedDate.subtract(const Duration(days: 7));
    } else {
      selectedDate = DateTime(selectedDate.year, selectedDate.month - 1, 1);
    }
    update();
    getAnalyticsGraphApi( this );
  }

  void nextDate() {
    if (selectedPeriod == 'Year') {
      selectedDate = DateTime(
        selectedDate.year + 1,
        selectedDate.month,
        selectedDate.day,
      );
    } else if (selectedPeriod == 'Week') {
      selectedDate = selectedDate.add(const Duration(days: 7));
    } else {
      selectedDate = DateTime(selectedDate.year, selectedDate.month + 1, 1);
    }
    update();
    getAnalyticsGraphApi(this);
  }

  Future<void> pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: ColorCode.redColor,
              onPrimary: Colors.white,
              surface: ColorCode.blackColor,
              onSurface: Colors.white,
            ), dialogTheme: DialogThemeData(backgroundColor: ColorCode.blackColor),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      selectedDate = picked;
      update();
      getAnalyticsGraphApi(this);
    }
  }
  Color parseHexColor(dynamic hexString) {
    if (hexString == null) return ColorCode.topBlue;
    try {
      final str = hexString.toString().replaceAll('#', '').trim();
      if (str.length == 6) {
        return Color(int.parse('0xFF$str'));
      } else if (str.length == 8) {
        return Color(int.parse('0x$str'));
      }
    } catch (_) {}
    return ColorCode.topBlue;
  }

  IconData parseCategoryIcon(dynamic iconName) {
    final name = iconName?.toString().toLowerCase() ?? '';
    switch (name) {
      case 'money-bill-wave':
      case 'salary':
      case 'income':
      case 'dividend':
      case 'money':
        return Icons.payments_outlined;
      case 'shopping-bag':
      case 'shopping':
        return Icons.shopping_bag_outlined;
      case 'utensils':
      case 'food':
      case 'dining':
      case 'food & drink':
      case 'food & drinks':
        return Icons.restaurant_outlined;
      case 'car':
      case 'transport':
      case 'transportation':
      case 'bike':
        return Icons.directions_car_outlined;
      case 'bolt':
      case 'electricity':
      case 'utilities':
        return Icons.bolt;
      default:
        return Icons.category_outlined;
    }
  }

  double getPercentage(double amount) {
    final double currentTotal =
    selectedType == 'Expense' ? totalExpense : totalIncome;
    if (currentTotal <= 0) return 0.0;
    return (amount / currentTotal) * 100;
  }

  String formatAmount(double value) => _currencyFormat.format(value);
}