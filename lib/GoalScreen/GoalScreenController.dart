import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Model/goalModel.dart';

class GoalController extends GetxController {
  final GetStorage _storage = GetStorage();

  static const String _keyGoalsList = 'user_goals_list';
  static const String _keySelectedIndex = 'selected_goal_index';

  String currencySymbol = '₹';
  double interestEarned = 6930.00;
  double monthlyAutoSave = 30000.00;
  bool isCardExpanded = true;

  String savingGoalId = '';
  String title = '';
  String description = '';
  double targetAmount = 0.0;
  double savedAmount = 0.0;
  DateTime targetDate = DateTime.now().add(const Duration(days: 90));
  int totalMonths = 1;
  double monthlyTargetAmount = 0.0;
  double monthlyTargetPercentage = 0.0;
  int deductionDay = 1;
  String status = 'ACTIVE';
  bool isAutoSplit = false;
  GoalModel? selectedGoal;

  int selectedGoalIndex = 0;
  List<GoalModel> goalsList = [];

  final TextEditingController addFundInputController = TextEditingController();
  final TextEditingController increaseTargetInputController = TextEditingController();

  final TextEditingController goalTitleController = TextEditingController();
  final TextEditingController goalDescController = TextEditingController();
  final TextEditingController goalTargetController = TextEditingController();

  DateTime selectedTargetDate = DateTime.now().add(const Duration(days: 90));
  String selectedStatus = 'In Progress';
  final List<String> availableStatuses = ['In Progress', 'Planning', 'Priority'];

  @override
  void onInit() {
    super.onInit();
    loadFromStorage();
    handleArguments(Get.arguments);
  }

  void handleArguments(dynamic args) {
    if (args == null) return;

    if (args is int) {
      selectGoal(args);
      _syncFieldsFromGoal(currentGoal);
    } else if (args is GoalModel) {
      _upsertAndSelectGoal(args);
      _syncFieldsFromGoal(args);
    } else if (args is Map) {
      final map = Map<String, dynamic>.from(args);

      if (map['index'] != null && map['index'] is int) {
        selectGoal(map['index'] as int);
        _syncFieldsFromGoal(currentGoal);
        return;
      }

      if (map['goal'] is GoalModel) {
        final GoalModel g = map['goal'] as GoalModel;
        _upsertAndSelectGoal(g);
        _syncFieldsFromGoal(g);
      } else {
        final String idFromMap =
        (map['savingGoalId'] ?? map['goalId'] ?? map['id'] ?? '').toString().trim();
        if (idFromMap.isNotEmpty) {
          final int found = goalsList.indexWhere((g) => g.id == idFromMap);
          if (found != -1) {
            selectedGoalIndex = found;
            _syncFieldsFromGoal(goalsList[found]);
          }
        }
      }

      // 2. Override / populate all detailed fields from the Map
      final String idVal =
      (map['savingGoalId'] ?? map['goalId'] ?? map['id'] ?? savingGoalId)
          .toString()
          .trim();
      if (idVal.isNotEmpty) savingGoalId = idVal;

      final String titleVal =
      (map['title'] ?? map['name'] ?? title).toString().trim();
      if (titleVal.isNotEmpty) title = titleVal;

      final String descVal =
      (map['description'] ?? map['desc'] ?? description).toString().trim();
      if (descVal.isNotEmpty) description = descVal;

      if (map['targetAmount'] != null) {
        targetAmount = double.tryParse('${map['targetAmount']}') ?? targetAmount;
      }
      if (map['savedAmount'] != null) {
        savedAmount = double.tryParse('${map['savedAmount']}') ?? savedAmount;
      }

      if (map['targetDate'] is DateTime) {
        targetDate = map['targetDate'] as DateTime;
      } else if (map['targetDate'] != null) {
        targetDate = DateTime.tryParse(map['targetDate'].toString()) ?? targetDate;
      }

      if (map['totalMonths'] != null) {
        totalMonths = (int.tryParse('${map['totalMonths']}') ?? totalMonths).clamp(1, 120);
      } else {
        totalMonths = (daysLeft / 30).clamp(1, 120).round();
      }

      final double? parsedMonthly = double.tryParse(
        '${map['monthlyTargetAmount'] ?? map['monthlyAmount'] ?? map['monthlyTarget'] ?? ''}',
      );
      if (parsedMonthly != null && parsedMonthly > 0) {
        monthlyTargetAmount = parsedMonthly;
      } else if (targetAmount > 0) {
        final double rem = remainingAmount > 0 ? remainingAmount : targetAmount;
        monthlyTargetAmount = double.parse((rem / totalMonths).toStringAsFixed(2));
      }

      final double? parsedPercent =
      double.tryParse('${map['monthlyTargetPercentage'] ?? ''}');
      if (parsedPercent != null && parsedPercent > 0) {
        monthlyTargetPercentage = parsedPercent;
      } else {
        monthlyTargetPercentage =
            double.parse((100.0 / totalMonths).toStringAsFixed(2));
      }

      if (map['deductionDay'] != null) {
        deductionDay = int.tryParse('${map['deductionDay']}') ?? targetDate.day;
      } else {
        deductionDay = targetDate.day;
      }

      if (map['status'] != null && map['status'].toString().trim().isNotEmpty) {
        status = map['status'].toString().trim();
      }

      if (map['isAutoSplit'] != null) {
        isAutoSplit = map['isAutoSplit'] == true ||
            map['isAutoSplit'].toString().toLowerCase() == 'true';
      }

      // Keep monthlyAutoSave synced with the selected goal's monthly deduction
      if (monthlyTargetAmount > 0) {
        monthlyAutoSave = monthlyTargetAmount;
      }
    }

    debugPrint(
      ' GoalController Loaded: title=$title, target=$targetAmount, '
          'saved=$savedAmount, savedPct=$savedPercentage%, '
          'monthly=$monthlyTargetAmount ($monthlyTargetPercentage%/mo), '
          'schedule=$deductionSchedule, onTrack=$isOnTrack',
    );
    update();
  }

  void _upsertAndSelectGoal(GoalModel goal) {
    final int existingIndex = goalsList.indexWhere((g) => g.id == goal.id);
    if (existingIndex != -1) {
      goalsList[existingIndex] = goal;
      selectedGoalIndex = existingIndex;
    } else {
      goalsList.add(goal);
      selectedGoalIndex = goalsList.length - 1;
    }
    selectedGoal = goal;
    saveToStorage();
  }

  void _syncFieldsFromGoal(GoalModel? goal) {
    if (goal == null) return;
    selectedGoal = goal;
    savingGoalId = goal.id;
    title = goal.title;
    description = goal.description;
    targetAmount = goal.targetAmount;
    savedAmount = goal.savedAmount;
    targetDate = goal.targetDate;
    status = goal.status;
    totalMonths = (goal.daysRemaining / 30).clamp(1, 120).round();
    final double rem = goal.remainingAmount > 0 ? goal.remainingAmount : goal.targetAmount;
    monthlyTargetAmount = double.parse((rem / totalMonths).toStringAsFixed(2));
    monthlyTargetPercentage = double.parse((100.0 / totalMonths).toStringAsFixed(2));
    deductionDay = goal.targetDate.day;
    monthlyAutoSave = monthlyTargetAmount;
  }

  GoalModel? get currentGoal {
    if (selectedGoal != null) return selectedGoal;
    if (goalsList.isEmpty) return null;
    if (selectedGoalIndex >= goalsList.length) selectedGoalIndex = 0;
    return goalsList[selectedGoalIndex];
  }

  String get goalTitle => title.isNotEmpty ? title : (currentGoal?.title ?? 'My Savings Goal');

  double get remainingAmount {
    final double target = targetAmount > 0 ? targetAmount : (currentGoal?.targetAmount ?? 0.0);
    final double saved = targetAmount > 0 ? savedAmount : (currentGoal?.savedAmount ?? 0.0);
    final diff = target - saved;
    return diff > 0 ? diff : 0.0;
  }

  int get daysLeft {
    final diff = targetDate.difference(DateTime.now()).inDays;
    return diff >= 0 ? diff : 0;
  }

  double get progressRatio {
    final double target = targetAmount > 0 ? targetAmount : (currentGoal?.targetAmount ?? 0.0);
    final double saved = targetAmount > 0 ? savedAmount : (currentGoal?.savedAmount ?? 0.0);
    return target > 0 ? (saved / target).clamp(0.0, 1.0) : 0.0;
  }

  int get savedPercentage => (progressRatio * 100).round();

  String get deductionSchedule => 'Every ${_formatOrdinal(deductionDay)}';

  bool get isCompleted =>
      (targetAmount > 0 && savedAmount >= targetAmount) ||
          status.toUpperCase() == 'COMPLETED';

  bool get isOnTrack =>
      isCompleted || (targetAmount > 0 && monthlyTargetAmount > 0 && daysLeft > 0);

  String get onTrackTitle {
    if (isCompleted) return 'Goal Completed!';
    if (isOnTrack) return "You're on track";
    return 'Needs attention';
  }

  String get onTrackSubtitle {
    if (isCompleted) {
      return 'You have reached 100% of $goalTitle.';
    }
    return '${formatMoney(monthlyTargetAmount)}/mo '
        '(${monthlyTargetPercentage.toStringAsFixed(1)}%/mo) • '
        '$totalMonths ${totalMonths == 1 ? "mo" : "mos"} • $deductionSchedule';
  }

  String _formatOrdinal(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    switch (day % 10) {
      case 1:
        return '${day}st';
      case 2:
        return '${day}nd';
      case 3:
        return '${day}rd';
      default:
        return '${day}th';
    }
  }

  void loadFromStorage() {
    if (_storage.hasData(_keyGoalsList)) {
      try {
        final List stored = _storage.read(_keyGoalsList) ?? [];
        goalsList = stored
            .map((e) => GoalModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {
        _seedDefaultGoals();
      }
    } else {
      _seedDefaultGoals();
    }

    if (_storage.hasData(_keySelectedIndex)) {
      selectedGoalIndex = _storage.read(_keySelectedIndex) ?? 0;
      if (selectedGoalIndex >= goalsList.length) selectedGoalIndex = 0;
    }
    update();
  }

  void saveToStorage() {
    final List list = goalsList.map((g) => g.toJson()).toList();
    _storage.write(_keyGoalsList, list);
    _storage.write(_keySelectedIndex, selectedGoalIndex);
  }

  void _seedDefaultGoals() {
    goalsList = [
      GoalModel(
        id: '1',
        title: 'Car Savings Goal',
        description: 'Down payment for a new family SUV',
        targetAmount: 500000.00,
        savedAmount: 302000.00,
        targetDate: DateTime.now().add(const Duration(days: 180)),
        status: 'In Progress',
        icon: Icons.directions_car_rounded,
      ),
      GoalModel(
        id: '2',
        title: 'Emergency Fund',
        description: '6 months emergency reserves',
        targetAmount: 150000.00,
        savedAmount: 90000.00,
        targetDate: DateTime.now().add(const Duration(days: 90)),
        status: 'Priority',
        icon: Icons.shield_rounded,
      ),
    ];
    saveToStorage();
  }

  void selectGoal(int index) {
    if (index >= 0 && index < goalsList.length) {
      selectedGoalIndex = index;
      selectedGoal = goalsList[index];
      _syncFieldsFromGoal(selectedGoal);
      saveToStorage();
      update();
    }
  }

  void resetCreateGoalForm() {
    goalTitleController.clear();
    goalDescController.clear();
    goalTargetController.clear();
    selectedTargetDate = DateTime.now().add(const Duration(days: 90));
    selectedStatus = 'In Progress';
  }

  GoalModel? createNewGoal({
    String? id,
    String? title,
    String? desc,
    double? amount,
    DateTime? targetDate,
    String? status,
    bool closeDialog = true,
  }) {
    final String gTitle = title ?? goalTitleController.text.trim();
    final String gDesc = desc ?? goalDescController.text.trim();
    final double gAmount =
        amount ?? (double.tryParse(goalTargetController.text.trim()) ?? 0.0);
    final DateTime gDate = targetDate ?? selectedTargetDate;
    final String gStatus = status ?? selectedStatus;

    if (gTitle.isEmpty || gAmount <= 0) {
      Get.snackbar(
        'Invalid Input',
        'Please enter a goal name and target amount',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return null;
    }

    final newGoal = GoalModel(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: gTitle,
      description: gDesc.isEmpty ? 'Personal savings milestone' : gDesc,
      targetAmount: gAmount,
      savedAmount: 0.0,
      targetDate: gDate,
      status: gStatus,
      icon: _getIconForTitle(gTitle),
    );

    goalsList.add(newGoal);
    selectedGoalIndex = goalsList.length - 1;
    _syncFieldsFromGoal(newGoal);
    saveToStorage();
    resetCreateGoalForm();

    update();

    if (closeDialog && (Get.isDialogOpen ?? false)) {
      Get.back();
    }

    Get.snackbar(
      'Goal Created ',
      '"$gTitle" is now active.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    );

    return newGoal;
  }

  void prepareEditGoalForm() {
    if (currentGoal == null) return;
    goalTitleController.text = currentGoal!.title;
    goalDescController.text = currentGoal!.description;
    goalTargetController.text = currentGoal!.targetAmount.toStringAsFixed(0);
    selectedTargetDate = currentGoal!.targetDate;
    selectedStatus = currentGoal!.status;
  }

  void updateCurrentGoal() {
    if (currentGoal == null) return;
    final newTitle = goalTitleController.text.trim();
    final newDesc = goalDescController.text.trim();
    final newAmount = double.tryParse(goalTargetController.text) ?? 0.0;

    if (newTitle.isEmpty || newAmount <= 0) {
      Get.snackbar(
        'Invalid Input',
        'Please enter valid details',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    currentGoal!.title = newTitle;
    currentGoal!.description = newDesc;
    currentGoal!.targetAmount = newAmount;
    currentGoal!.targetDate = selectedTargetDate;
    currentGoal!.status = selectedStatus;
    currentGoal!.icon = _getIconForTitle(newTitle);

    _syncFieldsFromGoal(currentGoal);
    saveToStorage();
    update();
    if (Get.isDialogOpen ?? false) Get.back();

    Get.snackbar(
      'Goal Updated ',
      'Details for "$newTitle" updated.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    );
  }

  void addFund(double amount) {
    if (amount <= 0 || currentGoal == null) return;

    currentGoal!.savedAmount += amount;
    savedAmount = currentGoal!.savedAmount;
    _syncFieldsFromGoal(currentGoal);
    saveToStorage();
    addFundInputController.clear();
    update();
    if (Get.isDialogOpen ?? false) Get.back();

    Get.snackbar(
      'Funds Added',
      '${formatMoney(amount)} has been added to ${currentGoal!.title}.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 2),
    );
  }

  void increaseTarget(double amount) {
    if (amount <= 0 || currentGoal == null) return;

    currentGoal!.targetAmount += amount;
    targetAmount = currentGoal!.targetAmount;
    _syncFieldsFromGoal(currentGoal);
    saveToStorage();
    increaseTargetInputController.clear();
    update();
    if (Get.isDialogOpen ?? false) Get.back();

    Get.snackbar(
      'Target Updated ',
      'Target for ${currentGoal!.title} increased to ${formatMoney(currentGoal!.targetAmount)}',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF10B981),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    );
  }

  void quickAddTarget(double amount) {
    final double currentVal =
        double.tryParse(increaseTargetInputController.text) ?? 0.0;
    increaseTargetInputController.text =
        (currentVal + amount).toInt().toString();
  }

  void toggleCardExpanded() {
    isCardExpanded = !isCardExpanded;
    update();
  }

  String formatMoney(double amount) {
    List<String> parts = amount.toStringAsFixed(2).split('.');
    String whole = parts[0];
    String decimal = parts[1];
    RegExp reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    whole = whole.replaceAllMapped(reg, (Match m) => ',');
    return '$currencySymbol $whole.$decimal';
  }

  IconData _getIconForTitle(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('car') || lower.contains('bike')) {
      return Icons.directions_car_rounded;
    }
    if (lower.contains('house') || lower.contains('home')) {
      return Icons.home_rounded;
    }
    if (lower.contains('trip') || lower.contains('vacation')) {
      return Icons.flight_takeoff_rounded;
    }
    if (lower.contains('laptop') || lower.contains('gadget')) {
      return Icons.laptop_mac_rounded;
    }
    if (lower.contains('emergency')) return Icons.shield_rounded;
    return Icons.flag_rounded;
  }

  @override
  void onClose() {
    addFundInputController.dispose();
    increaseTargetInputController.dispose();
    goalTitleController.dispose();
    goalDescController.dispose();
    goalTargetController.dispose();
    super.onClose();
  }
}
