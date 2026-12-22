import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import 'package:groot/Transactions/Api/TransactionApi.dart';

class TransactionsController extends GetxController {
  String cardId = '';
  String cardName = '';
  String selectedDate = 'TODAY';
  String selectedDateFilter = 'TODAY';

  List<Map<String, dynamic>> cards = [];

  HomeController? get homeController =>
      Get.isRegistered<HomeController>() ? Get.find<HomeController>() : null;

  bool isLoading = false;
  bool hasRequestedHistory = false;

  List<Map<String, dynamic>> transactions = [];

  String selectedCardId = '';
  String selectedCardName = '';

  @override
  void onInit() {
    super.onInit();
    loadAvailableCards(fetchNow: false);

    final args = Get.arguments;
    if (args is Map) {
      cardId = args['cardId']?.toString() ?? '';
      cardName = args['cardName']?.toString() ?? 'My Card';
      if (cards.isNotEmpty) {
        selectedCardId = cards[0]['id']?.toString() ?? '';
        selectedCardName = cards[0]['name']?.toString() ?? '';

        debugPrint('Received Card ID: $cardId');
        debugPrint('Received Card Name: $cardName');
      }
    }
  }

  @override
  void onReady() {
    super.onReady();
    fetchSelectedCardTransactions();
  }

  double amount = 0;
  String transactionType = 'DEBIT';
  String dateOfTranaction = '07-10-2026';
  String categoryId = '';
  String description = '';

  double totalCreditAmount = 0;
  double totalDebitAmount = 0;
  int totalTransactions = 0;

  void loadTransactionsFromApi(Map<String, dynamic> response) {
    final transactionData = response['transaction'];

    if (transactionData is! Map) {
      transactions = [];
      totalCreditAmount = 0;
      totalDebitAmount = 0;
      totalTransactions = 0;
      update();
      return;
    }

    totalCreditAmount = double.tryParse(
      '${transactionData['total_credit_amount'] ?? 0}'
          .replaceAll(RegExp(r'[₹$€£a-zA-Z\s,]'), '')
          .trim(),
    ) ??
        0;

    totalDebitAmount = double.tryParse(
      '${transactionData['total_debit_amount'] ?? 0}'
          .replaceAll(RegExp(r'[₹$€£a-zA-Z\s,]'), '')
          .trim(),
    ) ??
        0;

    totalTransactions = int.tryParse(
      '${transactionData['total_transaction'] ?? 0}',
    ) ??
        0;

    final List<dynamic> apiList = transactionData['transactions'] is List
        ? transactionData['transactions']
        : [];

    transactions = apiList.whereType<Map>().map((item) {
      final data = Map<String, dynamic>.from(item);

      final type = (data['type'] ?? data['transactionType'] ?? 'DEBIT')
          .toString()
          .toUpperCase();

      final rawAmount = data['amount'] ?? 0;
      final numericAmount = double.tryParse(
        rawAmount.toString().replaceAll(RegExp(r'[₹$€£a-zA-Z\s,]'), ''),
      ) ??
          0;

      return <String, dynamic>{
        ...data,
        'id': data['id'],
        'paymentType': data['paymentType'] ?? 'CASH',
        'type': type,
        'amount': numericAmount.toStringAsFixed(2),
        'date': data['dateOfTransaction'] ?? data['dateOfTranaction'] ?? '',
        'description': data['description'] ?? '',
        'title': data['description'] ?? '',
        'transactionCategory': data['transactionCategory'],
        'category': data['categoryName'] ??
            data['category'] ??
            data['transactionCategory'] ??
            (type == 'CREDIT' ? 'Income' : 'Expense'),
        'invoice': data['invoice'] ?? '',
      };
    }).toList();

    update();
  }
  int selectedIndex = 0;

  void selectTab(int index) {
    if (selectedIndex == index) return;
    selectedIndex = index;
    update();
  }

  void changeDate(String value) {
    final String normalized = value.trim().toUpperCase();

    switch (normalized) {
      case 'WEEK':
      case 'THIS WEEK':
      case 'THIS_WEEK':
        selectedDateFilter = 'WEEK';
        break;

      case 'ONE_MONTH':
      case '1 MONTH':
      case '1_MONTH':
        selectedDateFilter = 'ONE_MONTH';
        break;

      case 'THREE_MONTHS':
      case '3 MONTHS':
      case '3_MONTHS':
        selectedDateFilter = 'THREE_MONTHS';
        break;

      case 'SIX_MONTHS':
      case '6 MONTHS':
      case '6_MONTHS':
        selectedDateFilter = 'SIX_MONTHS';
        break;

      case 'ALL':
        selectedDateFilter = 'ALL';
        break;

      case 'TODAY':
      default:
        selectedDateFilter = 'TODAY';
        break;
    }

    selectedDate = selectedDateFilter;
    update();
  }

  void loadAvailableCards({bool fetchNow = true}) {
    final args = Get.arguments;

    if (args is Map && args['cardId'] != null) {
      cardId = args['cardId'].toString();
      cardName = args['cardName']?.toString() ?? 'My Card';
    }

    final home = homeController;

    if (home == null) {
      debugPrint('HomeController is not registered');
      return;
    }

    cards = home.balanceCards
        .map((card) => Map<String, dynamic>.from(card))
        .where((card) =>
    (card['cardId'] ?? card['id'] ?? '').toString().trim().isNotEmpty)
        .toList();

    if (cards.isEmpty) {
      if (fetchNow) update();
      return;
    }

    final matchingCards = cards.where((card) {
      return (card['cardId'] ?? card['id']).toString() == cardId;
    }).toList();

    if (cardId.isEmpty || matchingCards.isEmpty) {
      selectCard(
        selectedCardId: (cards.first['cardId'] ?? cards.first['id']).toString(),
        selectedCardName:
        (cards.first['title'] ?? cards.first['name'] ?? 'My Card')
            .toString(),
      );
    } else {
      final selected = matchingCards.first;
      cardName =
          (selected['title'] ?? selected['name'] ?? 'My Card').toString();
      if (fetchNow) {
        update();
        fetchSelectedCardTransactions();
      }
    }
  }

  void selectCard({
    required String selectedCardId,
    required String selectedCardName,
  })
  {
    cardId = selectedCardId.trim();
    cardName = selectedCardName;

    transactions.clear();

    totalCreditAmount = 0;
    totalDebitAmount = 0;
    totalTransactions = 0;

    hasRequestedHistory = false;
    isLoading = false;
    update();
  }


  void fetchSelectedCardTransactions() {
    if (cardId.trim().isEmpty || hasRequestedHistory) return;

    final context = Get.context;
    if (context == null) return;

    hasRequestedHistory = true;
    getTransactionHistory(context, this);
  }
}