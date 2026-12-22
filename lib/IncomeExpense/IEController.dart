import 'dart:core';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/IncomeExpense/APi/CategoryApi.dart';
import 'package:groot/IncomeExpense/APi/IeApi.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import 'package:groot/utility/Utils.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class IeController extends GetxController {
  final GetStorage storage = GetStorage();
  final HomeController homeController = Get.find<HomeController>();

  final TextEditingController amountController = TextEditingController();
  final TextEditingController noteController = TextEditingController();
  final TextEditingController newCategory = TextEditingController();

  final ImagePicker picker = ImagePicker();

  final DateTime today = DateUtils.dateOnly(DateTime.now());
  DateTime selectedDate = DateUtils.dateOnly(DateTime.now());

  final List<String> paymentMethods = [
    'Cash',
    'Online',
  ];

  String cardId = '';
  String cardName = '';
  String categoryType = 'CREDIT';
  var creditCategories = List.empty(growable: true);
  var debitCategories = List.empty(growable: true);
  bool isAddingCategory = false;
  String categoryId = '';
  bool isLoading = false;
  bool isIncome = true;
  String transactionType = "income";
  File? selectedImage;
  bool isCategoryLoading = false;
  String paymentType = 'CASH';
  int selectedCategoryIndex = 0;
  int selectedMethodIndex = 0;
  double availableBalance = 0.00;

  String get currencySymbol {
    final dynamic savedSymbol = storage.read('currencySymbol') ??
        storage.read('currency') ??
        storage.read('userCurrencySymbol') ??
        storage.read('selectedCurrency') ??
        storage.read('countryCurrency');

    if (savedSymbol != null && savedSymbol.toString().trim().isNotEmpty) {
      return savedSymbol.toString().trim();
    }
    return '₹';
  }

  String get dateOfTranaction =>
      DateFormat('dd-MM-yyyy').format(selectedDate);

  List<dynamic> get currentCategories {
    final rawList = isIncome ? creditCategories : debitCategories;
    final key = isIncome ? 'credit_category_order' : 'debit_category_order';
    final savedIds = storage.read(key);

    if (savedIds is! List || savedIds.isEmpty || rawList.isEmpty) {
      return rawList;
    }

    final orderMap = {};
    for (int i = 0; i < savedIds.length; i++) {
      orderMap[savedIds[i].toString()] = i;
    }

    final sortedList = rawList.toList();
    sortedList.sort((a, b) {
      final idA = (a['id'] ?? a['_id'] ?? a['categoryId'] ?? '').toString();
      final idB = (b['id'] ?? b['_id'] ?? b['categoryId'] ?? '').toString();
      final int posA = orderMap[idA] ?? 999999;
      final int posB = orderMap[idB] ?? 999999;
      return posA.compareTo(posB);
    });

    return sortedList;
  }
  @override
  void onInit() {
    super.onInit();
    debugPrint('IeController User Country: ${storage.read('country')}');
    debugPrint('IeController Currency Symbol: $currencySymbol');

    final args = Get.arguments;

    if (args is Map && args['cardId'] != null) {
      cardId = args['cardId'].toString();
      cardName = args['cardName']?.toString() ?? '';

      if (args['availableAmount'] != null || args['amount'] != null) {
        availableBalance = double.tryParse(
          (args['availableAmount'] ?? args['amount']).toString(),
        ) ??
            0.0;
      } else {
        try {
          final dynamic card = homeController.balanceCards.firstWhereOrNull(
                (c) => c['id']?.toString() == cardId,
          );

          if (card != null && card is Map) {
            final dynamic amt = card['availableAmount'] ?? card['amount'];
            availableBalance = double.tryParse(amt?.toString() ?? '') ?? 0.0;
          }
        } catch (e) {
          debugPrint('Could not fetch card balance from homeController: $e');
        }
      }

      debugPrint('Received Card ID: $cardId');
      debugPrint('Received Card Name: $cardName');
      debugPrint('Card Available Balance: $availableBalance');
    } else {
      debugPrint('ERROR: cardId was not passed to IncomeExpense');
    }
  }

  @override
  void onReady() {
    super.onReady();
    if (creditCategories.isEmpty || debitCategories.isEmpty) {
      getCategories(this, Get.context);
    }  }
  Future<void> pickImage() async {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Select Image",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Camera"),
              onTap: () async {
                Get.back();
                final XFile? image = await picker.pickImage(
                  source: ImageSource.camera,
                );
                if (image != null) {
                  selectedImage = File(image.path);
                  update();
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text("Gallery"),
              onTap: () async {
                Get.back();
                final XFile? image = await picker.pickImage(
                  source: ImageSource.gallery,
                );
                if (image != null) {
                  selectedImage = File(image.path);
                  update();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void setType(bool income) {
    isIncome = income;
    transactionType = income ? "income" : "expense";
    selectedCategoryIndex = 0;
    if (currentCategories.isNotEmpty) {
      categoryId = (currentCategories[0]['id'] ??
          currentCategories[0]['_id'] ??
          currentCategories[0]['categoryId'] ??
          '')
          .toString();
    } else {
      categoryId = '';
    }
    update();
  }

  void setType1(bool income) {
    isIncome = income;
    selectedCategoryIndex = 0;
    update();
  }

  void selectMethod(int index) {
    if (index < 0 || index >= paymentMethods.length) {
      return;
    }
    selectedMethodIndex = index;
    paymentType = paymentMethods[index].toUpperCase();
    debugPrint('Selected payment method: $paymentType');
    update();
  }

  Future<void> pickDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime currentToday = DateUtils.dateOnly(now);
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate:
      selectedDate.isAfter(currentToday) ? currentToday : selectedDate,
      firstDate: DateTime(2000),
      lastDate: currentToday,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF4A50FF),
              onPrimary: Colors.white,
              surface: Color(0xFF111633),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      selectedDate = DateUtils.dateOnly(pickedDate);
      debugPrint(
        'Device current date: ${DateFormat('dd-MM-yyyy').format(currentToday)}',
      );
      debugPrint('Selected transaction date: $dateOfTranaction');
      update();
    }
  }

  void selectCategory(int index) {
    if (index < 0 || index >= currentCategories.length) {
      return;
    }
    selectedCategoryIndex = index;
    categoryId = (currentCategories[index]['id'] ??
        currentCategories[index]['_id'] ??
        currentCategories[index]['categoryId'] ??
        '')
        .toString();
    debugPrint('Selected category index: $selectedCategoryIndex');
    debugPrint('Selected category ID: $categoryId');
    update();
  }

  Future<void> save(BuildContext context) async {
    final String amountText = amountController.text.trim();

    if (amountText.isEmpty) {
      Get.snackbar('Amount Required', 'Please enter an amount');
      return;
    }

    final double? amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      Get.snackbar('Invalid Amount', 'Please enter a valid amount');
      return;
    }

    if (cardId.isEmpty) {
      Get.snackbar('Error', 'Card ID not found');
      return;
    }

    if (currentCategories.isEmpty) {
      Get.snackbar('Error', 'No categories available');
      return;
    }

    if (selectedCategoryIndex < 0 ||
        selectedCategoryIndex >= currentCategories.length) {
      selectedCategoryIndex = 0;
      categoryId = (currentCategories[0]['id'] ??
          currentCategories[0]['_id'] ??
          currentCategories[0]['categoryId'] ??
          '')
          .toString();
      update();
    }

    if (categoryId.isEmpty) {
      Get.snackbar('Error', 'Category ID not found');
      return;
    }

    if (isLoading) return;

    final bool success = await addIEApi(context, this);

    if (!success) return;

    final String category =
        currentCategories[selectedCategoryIndex]['name']?.toString() ??
            'Category';

    final String paymentMethod = paymentMethods[selectedMethodIndex];
    final DateTime now = DateTime.now();

    homeController.addTransaction({
      'cardId': cardId,
      'category': category,
      'date': selectedDate.day == now.day &&
          selectedDate.month == now.month &&
          selectedDate.year == now.year
          ? 'Today'
          : '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
      'title': noteController.text.trim().isEmpty
          ? category
          : noteController.text.trim(),
      'paidBy': isIncome ? 'Received by Emma' : 'Paid by Emma',
      'amount': amount,
      'invoice': selectedImage?.path ?? '',
      'type': isIncome ? 'CREDIT' : 'DEBIT',
      'payment': paymentMethod,
    });

    amountController.clear();
    noteController.clear();
    selectedImage = null;

    Get.back();
  }

  IconData getCategoryIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'money-bill-wave':
      case 'money':
        return Icons.attach_money;
      case 'gift':
        return Icons.card_giftcard;
      case 'stock':
        return Icons.trending_up;
      case 'shop':
        return Icons.store;
      case 'wallet':
        return Icons.account_balance_wallet_outlined;
      case 'house':
        return Icons.home_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  Color getCategoryColor(String? hexColor) {
    if (hexColor == null || hexColor.isEmpty) {
      return const Color(0xFF4A50FF);
    }
    try {
      String colorValue = hexColor.replaceAll('#', '');
      if (colorValue.length == 6) {
        colorValue = 'FF$colorValue';
      }
      return Color(int.parse(colorValue, radix: 16));
    } catch (e) {
      debugPrint('Invalid category color: $hexColor');
      return const Color(0xFF4A50FF);
    }
  }

  Future<void> saveTransaction(BuildContext context) async {
    if (isLoading) return;

    if (cardId.isEmpty) {
      Utils.showToast('Please select a card', context);
      return;
    }

    if (categoryId.isEmpty) {
      Utils.showToast('Please select a category', context);
      return;
    }

    final double? amount = double.tryParse(amountController.text.trim());

    if (amount == null || amount <= 0) {
      Utils.showToast('Please enter a valid amount', context);
      return;
    }

    debugPrint('Selected Card ID: $cardId');
    debugPrint('Selected transaction date: $dateOfTranaction');

    final bool success = await addIEApi(context, this);

    if (!success) return;

    amountController.clear();
    noteController.clear();
    selectedImage = null;

    Get.back();
  }

  @override
  void onClose() {
    amountController.dispose();
    noteController.dispose();
    newCategory.dispose();
    super.onClose();
  }
}