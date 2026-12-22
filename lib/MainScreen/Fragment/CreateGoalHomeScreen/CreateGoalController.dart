import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/Api/GetGoalsAPi.dart';
import '../../../Model/goalModel.dart';

class CreateGoalController extends GetxController {
  final GetStorage _storage = GetStorage();

  static const String _keyTarget = 'goal_target';
  static const String _keySaved = 'goal_saved';
  static const String _keyGoalsList = 'user_created_goals_list';

  String goalTitle = 'My Savings Goal';
  final TextEditingController deductionDayController =
  TextEditingController(text: '5');
  int selectedDeductionDay = 5;

  String currencySymbol = '₹';
  double targetAmount = 500000.00;
  double savedAmount = 302000.00;
  double interestEarned = 6930.00;
  double monthlyAutoSave = 30000.00;
  int selectedGoalIndex = 0;

  int daysLeft = 25;
  bool isCardExpanded = true;
  bool isLoading = false;

  List<GoalModel> goalsList = [];

  final TextEditingController goalTitleInputController =
  TextEditingController();
  final TextEditingController addFundInputController = TextEditingController();
  final TextEditingController increaseTargetInputController =
  TextEditingController();
  final TextEditingController newGoalTitleController = TextEditingController();
  final TextEditingController newGoalDescController = TextEditingController();
  final TextEditingController newGoalTargetController = TextEditingController();

  DateTime selectedTargetDate = DateTime.now().add(const Duration(days: 90));
  String selectedStatus = 'In Progress';
  final List<String> availableStatuses = [
    'In Progress',
    'Planning',
    'Priority',
  ];

  @override
  void onInit() {
    super.onInit();
    loadFromStorage();
  }

  @override
  void onReady() {
    super.onReady();
    getGoals(this);
  }

  Future<void> fetchGoals() async {
    try {
      isLoading = true;
      update();

      await getGoals(this);
    } catch (e) {
      debugPrint('Error fetching goals: $e');
    } finally {
      isLoading = false;
      update();
    }
  }

  void setDeductionDay(int day) {
    selectedDeductionDay = day;
    update();
  }

  double get totalTarget => goalsList.isEmpty
      ? targetAmount
      : goalsList.fold(0.0, (sum, g) => sum + g.targetAmount);

  double get totalSaved => goalsList.isEmpty
      ? savedAmount
      : goalsList.fold(0.0, (sum, g) => sum + g.effectiveSavedAmount);

  double get totalProgress =>
      totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;

  int get totalPercentage => (totalProgress * 100).round();

  /// Exact percentage of total deducted amount relative to total target amount
  double get totalDeductedPercentage =>
      totalTarget > 0 ? ((totalSaved / totalTarget) * 100).clamp(0.0, 100.0) : 0.0;

  /// Calculates deducted percentage for any single goal based on deducted & total amount
  double calculateGoalDeductedPercentage(GoalModel goal) {
    if (goal.targetAmount <= 0) return 0.0;
    final double deducted = goal.isCompleted && goal.savedAmount < goal.targetAmount
        ? goal.targetAmount
        : goal.savedAmount;
    if (deducted <= 0) return 0.0;
    return ((deducted / goal.targetAmount) * 100).clamp(0.0, 100.0);
  }

  /// Formats percentage cleanly (e.g., 25% if whole, 12.5% if decimal)
  String formatPercentage(double pct) {
    if (pct <= 0) return '0%';
    if (pct >= 100) return '100%';
    return pct % 1 == 0 ? '${pct.toInt()}%' : '${pct.toStringAsFixed(1)}%';
  }

  double get progressRatio {
    if (targetAmount <= 0) return 0.0;
    return (savedAmount / targetAmount).clamp(0.0, 1.0);
  }

  double get remainingAmount {
    double left = targetAmount - savedAmount;
    return left > 0 ? left : 0.0;
  }

  void loadFromStorage() {
    if (_storage.hasData(_keyTarget)) {
      targetAmount = (_storage.read(_keyTarget) as num).toDouble();
    }
    if (_storage.hasData(_keySaved)) {
      savedAmount = (_storage.read(_keySaved) as num).toDouble();
    }
    if (_storage.hasData(_keyGoalsList)) {
      try {
        final List stored = _storage.read(_keyGoalsList) ?? [];
        if (stored.isNotEmpty) {
          goalsList = stored
              .map((e) => GoalModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    update();
  }

  void saveToStorage() {
    _storage.write(_keyTarget, targetAmount);
    _storage.write(_keySaved, savedAmount);
    try {
      final List list = goalsList.map((g) => g.toJson()).toList();
      _storage.write(_keyGoalsList, list);
    } catch (_) {}
  }

  String formatMoney(double amount) {
    List<String> parts = amount.toStringAsFixed(2).split('.');
    String whole = parts[0];
    String decimal = parts[1];
    RegExp reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    whole = whole.replaceAllMapped(reg, (Match m) => ',');
    return '$currencySymbol $whole.$decimal';
  }

  void resetCreateGoalForm() {
    newGoalTitleController.clear();
    newGoalDescController.clear();
    newGoalTargetController.clear();
    selectedTargetDate = DateTime.now().add(const Duration(days: 90));
    selectedStatus = 'In Progress';
  }

  GoalModel? createNewGoal({
    String? id,
    String? title,
    String? desc,
    double? amount,
    double savedAmt = 0.0,
    DateTime? targetDate,
    String? status,
    int? deductionDay,
    double? monthlyTargetAmount,
    int? totalMonths,
    bool isAutoSplit = false,
    bool closeDialog = true,
  }) {
    final gTitle = title ?? newGoalTitleController.text.trim();
    final gDesc = desc ?? newGoalDescController.text.trim();
    final gAmount =
        amount ?? (double.tryParse(newGoalTargetController.text.trim()) ?? 0.0);
    final gDate = GoalModel.dateOnly(targetDate ?? selectedTargetDate);
    final gStatus = status ?? selectedStatus;
    final int gDeductionDay = deductionDay ??
        (int.tryParse(deductionDayController.text.trim()) ??
            selectedDeductionDay);

    if (gTitle.isEmpty || gAmount <= 0) {
      Get.snackbar(
        'Invalid Input',
        'Please enter a valid goal name and target amount',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return null;
    }

    final newGoal = GoalModel(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: gTitle,
      description: gDesc.isEmpty ? 'Personal savings goal' : gDesc,
      targetAmount: gAmount,
      savedAmount: savedAmt,
      targetDate: gDate,
      status: gStatus,
      icon: _getIconForTitle(gTitle),
      deductionDay: gDeductionDay.clamp(1, 28),
      monthlyTargetAmount: monthlyTargetAmount,
      totalMonths: totalMonths,
      isAutoSplit: isAutoSplit,
      createdAt: DateTime.now(),
    );

    goalsList.removeWhere((g) => g.id == newGoal.id && newGoal.id.isNotEmpty);
    goalsList.insert(0, newGoal);
    selectedGoalIndex = 0;

    saveToStorage();
    resetCreateGoalForm();
    update();

    if (closeDialog && (Get.isDialogOpen ?? false)) {
      Get.back();
    }

    Get.snackbar(
      'Goal Created',
      '"$gTitle" has been created successfully.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    );

    return newGoal;
  }

  void addFundToGoal(GoalModel goal, double amount) {
    if (amount <= 0) return;
    goal.savedAmount += amount;
    saveToStorage();
    addFundInputController.clear();
    update();
    if (Get.isDialogOpen ?? false) Get.back();

    Get.snackbar(
      'Funds Added',
      '${formatMoney(amount)} added to${goal.title}.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
    );
  }

  void increaseGoalTarget(GoalModel goal, double amount) {
    if (amount <= 0) return;
    goal.targetAmount += amount;
    saveToStorage();
    increaseTargetInputController.clear();
    update();
    if (Get.isDialogOpen ?? false) Get.back();

    Get.snackbar(
      'Target Updated 🎯',
      'Target for ${goal.title} updated to${formatMoney(goal.targetAmount)}.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
    );
  }

  IconData _getIconForTitle(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('car') ||
        lower.contains('bike') ||
        lower.contains('vehicle')) {
      return Icons.directions_car_rounded;
    }
    if (lower.contains('house') ||
        lower.contains('home') ||
        lower.contains('flat')) {
      return Icons.home_rounded;
    }
    if (lower.contains('trip') ||
        lower.contains('vacation') ||
        lower.contains('travel') ||
        lower.contains('flight')) {
      return Icons.flight_takeoff_rounded;
    }
    if (lower.contains('laptop') ||
        lower.contains('phone') ||
        lower.contains('tech')) {
      return Icons.laptop_mac_rounded;
    }
    if (lower.contains('emergency') || lower.contains('health')) {
      return Icons.shield_rounded;
    }
    return Icons.track_changes_rounded;
  }

  void quickAddFund(double amount) {
    final current = double.tryParse(addFundInputController.text) ?? 0.0;
    addFundInputController.text = (current + amount).toInt().toString();
  }

  void quickAddTarget(double amount) {
    final double currentVal =
        double.tryParse(increaseTargetInputController.text) ?? 0.0;
    increaseTargetInputController.text = (currentVal + amount).toInt().toString();
  }

  @override
  void onClose() {
    goalTitleInputController.dispose();
    addFundInputController.dispose();
    increaseTargetInputController.dispose();
    newGoalTitleController.dispose();
    newGoalDescController.dispose();
    newGoalTargetController.dispose();
    deductionDayController.dispose();
    super.onClose();
  }
}