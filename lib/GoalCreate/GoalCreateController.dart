import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/GoalScreen/GoalScreenController.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/Api/GetGoalsAPi.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/CreateGoalController.dart';
import 'package:groot/utility/Utils.dart';

class GoalCreateController extends GetxController {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  final TextEditingController GoalNameController = TextEditingController();
  final TextEditingController DescriptionController = TextEditingController();
  final TextEditingController targetAmountController = TextEditingController();
  final TextEditingController deductionDayController = TextEditingController();

  DateTime? selectedTargetDate;
  bool isLoading = false;

  String get currencySymbol {
    final storage = GetStorage();
    return (storage.read('currencySymbol') ??
        storage.read('currency') ??
        storage.read('userCurrencySymbol') ??
        storage.read('selectedCurrency') ??
        '₹')
        .toString()
        .trim();
  }

  String formatTargetDate(DateTime date) {
    return '${date.day}-${date.month}-${date.year}';
  }

  void setQuickAmount(int amount) {
    targetAmountController.text = amount.toString();
    targetAmountController.selection = TextSelection.collapsed(
      offset: targetAmountController.text.length,
    );
  }

  void setQuickDeductionDay(int day) {
    deductionDayController.text = day.toString();
    deductionDayController.selection = TextSelection.collapsed(
      offset: deductionDayController.text.length,
    );
  }

  Future<void> pickTargetDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime initialDate =
    (selectedTargetDate != null && !selectedTargetDate!.isBefore(today))
        ? selectedTargetDate!
        : today.add(const Duration(days: 30));

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF2F66EE),
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: Color(0xFF14182B),
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      selectedTargetDate = picked;
      update(['date']);
    }
  }

  Map<String, dynamic> buildRequestBody() {
    final double parsedAmount =
        double.tryParse(targetAmountController.text.trim()) ?? 0;
    final num targetAmount =
    parsedAmount % 1 == 0 ? parsedAmount.toInt() : parsedAmount;
    final int deductionDay =
        int.tryParse(deductionDayController.text.trim()) ?? 1;

    return {
      'Goalname': GoalNameController.text.trim(),
      'description': DescriptionController.text.trim(),
      'targetAmount': targetAmount,
      'deductionDay': deductionDay,
      'targetDate': selectedTargetDate != null
          ? formatTargetDate(selectedTargetDate!)
          : '',
    };
  }

  String formatMoney(double amount) {
    List<String> parts = amount.toStringAsFixed(2).split('.');
    String whole = parts[0];
    String decimal = parts[1];
    RegExp reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    whole = whole.replaceAllMapped(reg, (Match m) => ',');
    return '$currencySymbol $whole.$decimal';
  }

  Future<void> createGoal(BuildContext context) async {
    if (isLoading) return;
    FocusScope.of(context).unfocus();

    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (selectedTargetDate == null) {
      Utils.showToast('Please select a target date', context);
      return;
    }

    final storage = GetStorage();
    final String token =
    (storage.read('accessToken') ?? storage.read('token') ?? '')
        .toString()
        .trim();

    if (token.isEmpty) {
      Utils.showToast('Access token not found', context);
      return;
    }

    isLoading = true;
    update(['loading']);

    try {
      final Api api = Api();
      final Map<String, dynamic> body = buildRequestBody();
      debugPrint('Create Goal Body: $body');

      final dynamic response = await api.apiJsonRequest(
        body,
        api.createGoal,
        token,
      );

      debugPrint('Create Goal Response: $response');

      if (response is! Map) {
        if (context.mounted) {
          Utils.showToast('Invalid server response', context);
        }
        return;
      }

      final int statusCode =
          int.tryParse('${response['statusCode'] ?? 0}') ?? 0;
      if (statusCode == 200 || statusCode == 201) {
        final Map<String, dynamic> createdData = response['data'] is Map
            ? Map<String, dynamic>.from(response['data'] as Map)
            : Map<String, dynamic>.from(body);

        // Immediately fetch updated goals for CreateGoalController
        if (Get.isRegistered<CreateGoalController>()) {
          await getGoals(Get.find<CreateGoalController>());
        }

        if (Get.isRegistered<GoalController>()) {
          Get.find<GoalController>().createNewGoal(
            id: (createdData['savingGoalId'] ??
                createdData['goalId'] ??
                createdData['id'])
                ?.toString(),
            title: GoalNameController.text.trim(),
            desc: DescriptionController.text.trim(),
            amount: double.tryParse(targetAmountController.text.trim()),
            targetDate: selectedTargetDate,
            closeDialog: false,
          );
        }

        if (context.mounted) {
          Utils.showToast(
            (response['message'] ?? 'Goal created successfully').toString(),
            context,
          );
        }
        Get.back(result: createdData);
      } else {
        final dynamic rawMsg = response['message'];
        final String errorMsg = rawMsg is List
            ? rawMsg.join(', ')
            : (rawMsg?.toString() ?? 'Failed to create goal');
        if (context.mounted) {
          Utils.showToast(errorMsg, context);
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Create Goal Error: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (context.mounted) {
        Utils.showToast('Something went wrong', context);
      }
    } finally {
      isLoading = false;
      update(['loading']);
    }
  }

  @override
  void onClose() {
    GoalNameController.dispose();
    DescriptionController.dispose();
    targetAmountController.dispose();
    deductionDayController.dispose();
    super.onClose();
  }
}