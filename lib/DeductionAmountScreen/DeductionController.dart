import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/DeductionAmountScreen/APi/DeductionApi.dart';
import 'package:groot/DeductionAmountScreen/DeductionController.dart' as prefix0;
import 'package:groot/GoalScreen/GoalScreenController.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardController.dart';
import 'package:groot/Model/DedctionModel.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SplitMode { autoSplit, customSplit }

class DeductionController extends GetxController {
  String fundTitle = 'Savings Goal';
  String fundSubtitle = 'Personal financial target';
  bool isSaving = false;
  String monthsLeftBadge = '1 mo left';
  String deductionSchedule = 'Every 5th';
  double monthlyTarget = 0.0;
  double monthlyTargetPercentage = 0.0;
  String savingGoalId = '';
  static const String _kSplitModeKey = 'deduction_split_mode';
  static const String _kReminderKey = 'deduction_reminder_enabled';
  static const String _kCardPercentagesKey = 'deduction_card_percentages';

  String currencySymbol = '₹';

  SplitMode currentMode = SplitMode.customSplit;
  bool isReminderEnabled = true;

  List<CardDeductionModel> cards = [];
  bool isLoading = true;

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments != null) {
      if (Get.arguments is Map) {
        savingGoalId = (Get.arguments['savingGoalId'] ??
            Get.arguments['goalId'] ??
            Get.arguments['id'] ??
            '')
            .toString();
      } else if (Get.arguments is String) {
        savingGoalId = Get.arguments.toString();
      }
    }
    syncWithManageCardController();
    _loadGoalDataFromArguments();
  }

  Future<bool> saveDeductionPlan() async {
    if (isSaving) return false;

    final BuildContext? context = Get.context;
    if (context == null) return false;

    if (!hasCards) {
      Utils.showToast('Please add at least one card.', context);
      return false;
    }

    if (savingGoalId.isEmpty) {
      Utils.showToast('Saving goal ID not found.', context);
      return false;
    }

    if (monthlyTarget <= 0) {
      Utils.showToast(
        'Monthly target must be greater than 0 to save a deduction rule.',
        context,
      );
      return false;
    }

    if (isCustomMode && !isReadyToSave) {
      Utils.showToast(
        'Total allocation must be at least 100% (${formatMoney(monthlyTarget)}). Currently at $totalAssignedPercentage%.',
        context,
      );
      return false;
    }

    final List<CardDeductionModel> activeCards =
    cards.where((c) => c.isActive).toList();
    final List<Map<String, dynamic>> cardsPayload = [];

    if (isAutoMode && activeCards.isNotEmpty) {
      double usedPercent = 0.0;

      for (int i = 0; i < activeCards.length; i++) {
        final bool isLast = i == activeCards.length - 1;
        final double percent = isLast
            ? double.parse((100.0 - usedPercent).toStringAsFixed(2))
            : double.parse((100.0 / activeCards.length).toStringAsFixed(2));
        final double amount = _calculatePercentAmount(monthlyTarget, percent);

        usedPercent += percent;

        if (percent >= 0.01 && amount >= 0.01) {
          cardsPayload.add({
            'cardId': activeCards[i].id,
            'allocationPercentage': percent,
            'monthlyDeductionAmount': amount,
          });
        }
      }
    } else {
      for (final c in activeCards) {
        if (c.percentage <= 0) continue; // skip 0% cards
        final int percent = c.percentage;
        final double monthlyAmount = calculateCardMonthlyAmount(c);

        if (percent >= 0.01 && monthlyAmount >= 0.01) {
          cardsPayload.add({
            'cardId': c.id,
            'allocationPercentage': percent,
            'monthlyDeductionAmount': monthlyAmount,
          });
        }
      }
    }

    if (cardsPayload.isEmpty) {
      Utils.showToast(
        'Each allocated card must have at least 0.01% and 0.01 amount.',
        context,
      );
      return false;
    }

    isSaving = true;
    update();
    try {
      final response = await SaveDeductionApi(
        Get.context!,this as prefix0.DeductionController,
        savingGoalId: savingGoalId,
        isAutoSplit: isAutoMode,
        cards: cardsPayload,
      );
      if (response != null) {
        final prefs = await SharedPreferences.getInstance();
        final percentagesMap = {for (var c in cards) c.id: c.percentage};
        await prefs.setString(_kCardPercentagesKey, jsonEncode(percentagesMap));
        await prefs.setString(_kSplitModeKey, currentMode.name);
        Get.back();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error saving deduction rule: $e');
      return false;
    } finally {
      isSaving = false;
      update();
    }
  }

  Future<void> syncWithManageCardController() async {
    isLoading = true;
    update();

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('deduction_cards_list');
      debugPrint("Old dummy cards removed from SharedPreferences.");
      final String? savedSymbol = prefs.getString('currencySymbol');
      if (savedSymbol != null && savedSymbol.trim().isNotEmpty) {
        currencySymbol = savedSymbol.trim();
      }

      final savedMode = prefs.getString(_kSplitModeKey);
      if (savedMode != null) {
        currentMode = (savedMode == SplitMode.autoSplit.name)
            ? SplitMode.autoSplit
            : SplitMode.customSplit;
      }
      isReminderEnabled = prefs.getBool(_kReminderKey) ?? true;
      Map<String, int> savedPercentages = {};
      final savedPercentagesJson = prefs.getString(_kCardPercentagesKey);
      if (savedPercentagesJson != null) {
        final decoded =
        jsonDecode(savedPercentagesJson) as Map<String, dynamic>;
        savedPercentages = decoded.map(
              (k, v) => MapEntry(k, (v as num).toInt()),
        );
      }
      final ManageCardController manageCtrl =
      Get.isRegistered<ManageCardController>()
          ? Get.find<ManageCardController>()
          : Get.put(ManageCardController());
      if (manageCtrl.balanceCards.isEmpty) {
        await manageCtrl.fetchCards();
      }

      final realCards = manageCtrl.balanceCards;
      debugPrint(
        "💳 Loaded ${realCards.length} real cards from ManageCardController",
      );

      if (realCards.isNotEmpty) {
        final defaultEqual = (100 / realCards.length).round();

        cards = realCards.map<CardDeductionModel>((item) {
          final String id = manageCtrl.getCardId(item);
          final String name =
          (item['cardName'] ?? item['title'] ?? item['name'] ?? 'Card')
              .toString();
          final double savedAmt = double.tryParse(
            (item['availableAmount'] ?? item['amount'] ?? '0').toString(),
          ) ??
              0.0;

          final int percent = savedPercentages[id] ?? defaultEqual;

          return CardDeductionModel(
            id: id,
            name: name,
            savedAmount: savedAmt,
            percentage: percent,
            iconCodePoint: Icons.account_balance_wallet_rounded.codePoint,
            colorValue: ColorCode.cardEmerald.toARGB32(),
            isActive: true,
          );
        }).toList();
      } else {
        cards = [];
      }
    } catch (e) {
      debugPrint('Error syncing cards from ManageCardController: $e');
      cards = [];
    } finally {
      isLoading = false;
      update();
    }
  }


  bool get isAutoMode => currentMode == SplitMode.autoSplit;

  bool get isCustomMode => currentMode == SplitMode.customSplit;

  bool get hasCards => cards.isNotEmpty;

  int get activeCardCount => cards.where((c) => c.isActive).length;

  int get equalPercentagePerCard {
    if (activeCardCount == 0) return 0;
    return (100 / activeCardCount).round();
  }

  double get equalAmountPerCard {
    if (activeCardCount == 0) return 0.0;
    return monthlyTarget / activeCardCount;
  }

  int get totalAssignedPercentage {
    return cards.fold(
      0,
          (sum, item) => sum + (item.isActive ? item.percentage : 0),
    );
  }

  double get totalAllocatedAmount {
    return cards.fold(
      0.0,
          (sum, item) =>
      sum + (item.isActive ? calculateCardMonthlyAmount(item) : 0.0),
    );
  }

  bool get isReadyToSave => hasCards && totalAssignedPercentage >= 100;

  String get statusSummaryText {
    if (!hasCards) return 'No cards found in your account';
    final assigned = totalAssignedPercentage;
    if (assigned == 100) {
      return '100% Assigned • Ready to Save';
    } else if (assigned > 100) {
      return '$assigned% Assigned (${formatMoney(totalAllocatedAmount)}) • Ready to Save';
    } else {
      final diff = 100 - assigned;
      return '$assigned% Assigned • Need $diff% more';
    }
  }

  double _calculatePercentAmount(double target, num percent) {
    final int targetCents = (target * 100).round();
    final int pctBasisPoints = (percent * 100).round();
    final int amountCents = (targetCents * pctBasisPoints + 5000) ~/ 10000;
    return amountCents / 100.0;
  }

  String formatMoney(num amount) {
    final String fixed = amount.toStringAsFixed(2);
    final List<String> parts = fixed.split('.');
    final String whole = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    );
    return parts[1] == '00'
        ? '$currencySymbol$whole'
        : '$currencySymbol$whole.${parts[1]}';
  }

  double calculateCardMonthlyAmount(CardDeductionModel card) {
    if (isAutoMode) return equalAmountPerCard;
    return _calculatePercentAmount(monthlyTarget, card.percentage);
  }

  void switchSplitMode(SplitMode mode) {
    if (currentMode != mode) {
      currentMode = mode;
      update();
    }
  }

  void toggleReminder(bool value) {
    isReminderEnabled = value;
    update();
  }

  void setCardPercentage(String cardId, int newPercentage) {
    final index = cards.indexWhere((c) => c.id == cardId);
    if (index != -1) {
      cards[index].percentage = newPercentage.clamp(0, 100);
      update();
    }
  }

  void incrementPercentage(String cardId, [int step = 5]) {
    final index = cards.indexWhere((c) => c.id == cardId);
    if (index != -1) {
      final current = cards[index].percentage;
      cards[index].percentage = (current + step).clamp(0, 100);
      update();
    }
  }

  void decrementPercentage(String cardId, [int step = 5]) {
    final index = cards.indexWhere((c) => c.id == cardId);
    if (index != -1) {
      final current = cards[index].percentage;
      cards[index].percentage = (current - step).clamp(0, 100);
      update();
    }
  }

  void applyPreset({List<int> preset = const [50, 25, 15, 10]}) {
    for (int i = 0; i < cards.length; i++) {
      cards[i].percentage = (i < preset.length) ? preset[i] : 0;
    }
    update();
  }

  DateTime? _parseFlexibleDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return DateTime(raw.year, raw.month, raw.day);
    final str = raw.toString().trim();
    if (str.isEmpty) return null;

    final iso = DateTime.tryParse(str);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);

    final parts = str.split(RegExp(r'[-/]'));
    if (parts.length == 3) {
      final p0 = int.tryParse(parts[0]);
      final p1 = int.tryParse(parts[1]);
      final p2 = int.tryParse(parts[2]);
      if (p0 != null && p1 != null && p2 != null) {
        if (parts[0].length == 4) return DateTime(p0, p1, p2);
        if (parts[2].length == 4) return DateTime(p2, p1, p0);
      }
    }
    return null;
  }

  void _loadGoalDataFromArguments() {
    debugPrint("ACTUAL GET.ARGUMENTS RECEIVED: ${Get.arguments}");

    if (Get.arguments != null) {
      Map<String, dynamic> args = {};

      if (Get.arguments is Map) {
        final Map rawArgs = Get.arguments as Map;
        // Merge nested 'data' with top-level arguments instead of discarding top-level values
        if (rawArgs['data'] is Map) {
          args.addAll(Map<String, dynamic>.from(rawArgs['data'] as Map));
        }
        rawArgs.forEach((key, value) {
          if (key != 'data' && value != null) {
            args[key.toString()] = value;
          }
        });
      } else {
        try {
          final dynamic g = Get.arguments;
          args = {
            'id': g.id,
            'title': g.title,
            'description': g.description,
            'targetAmount': g.targetAmount,
            'savedAmount': g.savedAmount,
            'targetDate': g.targetDate,
            'daysRemaining': g.daysRemaining,
            'deductionDay': g.deductionDay,
            'monthlyTargetAmount': g.calculatedMonthlyTarget,
            'totalMonths': g.calculatedMonths,
            'status': g.status,
            'isAutoSplit': g.isAutoSplit,
          };
        } catch (_) {}
      }

      savingGoalId = (args['id'] ?? args['savingGoalId'] ?? savingGoalId)
          .toString()
          .trim();

      final String name =
      (args['name'] ?? args['title'] ?? args['goalName'] ?? '')
          .toString()
          .trim();
      if (name.isNotEmpty) fundTitle = name;

      final String desc =
      (args['description'] ?? args['desc'] ?? '').toString().trim();
      if (desc.isNotEmpty) fundSubtitle = desc;

      if (savingGoalId.isNotEmpty && args['targetAmount'] == null) {
        try {
          if (Get.isRegistered<GoalController>()) {
            final goalCtrl = Get.find<GoalController>();
            final matched = goalCtrl.goalsList.firstWhereOrNull(
                  (g) => g.id == savingGoalId || g.title == fundTitle,
            );
            if (matched != null) {
              fundSubtitle = matched.description;
              args['targetAmount'] = matched.targetAmount;
              args['savedAmount'] = matched.savedAmount;
              args['targetDate'] = matched.targetDate;
            }
          }
        } catch (_) {}
      }

      final DateTime? targetDate = _parseFlexibleDate(args['targetDate']);
      final DateTime now = DateTime.now();
      final DateTime today = DateTime(now.year, now.month, now.day);
      int months = 1;
      final int? argMonths =
      int.tryParse((args['totalMonths'] ?? '').toString());
      if (argMonths != null && argMonths > 0) {
        months = argMonths;
      } else if (targetDate != null) {
        final int days = targetDate.difference(today).inDays;
        months = days <= 0 ? 1 : (days / 30.4375).round().clamp(1, 120);
      }
      monthsLeftBadge = '$months ${months == 1 ? "mo" : "mos"} left';
      final String status =
      (args['status'] ?? '').toString().trim().toLowerCase();
      final double totalAmt =
          double.tryParse((args['targetAmount'] ?? '0').toString()) ?? 0.0;
      final double savedAmt =
          double.tryParse((args['savedAmount'] ?? '0').toString()) ?? 0.0;
      final bool isCompleted =
          status == 'completed' || (totalAmt > 0 && savedAmt >= totalAmt);
      final dynamic rawMonthly = args['monthlyTargetAmount'] ??
          args['monthlyAmount'] ??
          args['monthlyTarget'];
      final double? parsedMonthly =
      rawMonthly != null ? double.tryParse(rawMonthly.toString()) : null;

      final double diff = totalAmt - savedAmt;
      final double amountToDivide = diff > 0 ? diff : totalAmt;
      final double? computedMonthly = (amountToDivide > 0 && months > 0)
          ? double.parse((amountToDivide / months).toStringAsFixed(2))
          : null;

      if (isCompleted) {
        monthlyTarget = 0.0;
      } else if (parsedMonthly != null && parsedMonthly > 0) {
        if (computedMonthly != null &&
            parsedMonthly == parsedMonthly.roundToDouble() &&
            (parsedMonthly - computedMonthly).abs() < 1.0) {
          monthlyTarget = computedMonthly;
        } else {
          monthlyTarget = double.parse(parsedMonthly.toStringAsFixed(2));
        }
      } else if (computedMonthly != null) {
        monthlyTarget = computedMonthly;
      }

      final dynamic rawPct = args['monthlyTargetPercentage'];
      final double? parsedPct =
      rawPct != null ? double.tryParse(rawPct.toString()) : null;
      if (parsedPct != null && parsedPct > 0) {
        monthlyTargetPercentage = parsedPct;
      } else if (months > 0) {
        monthlyTargetPercentage = double.parse(
          (100.0 / months).toStringAsFixed(2),
        );
      }
      if (args['deductionDay'] != null) {
        final int d =
        (int.tryParse(args['deductionDay'].toString()) ?? 5).clamp(1, 28);
        deductionSchedule = 'Every ${_formatOrdinal(d)}';
      } else if (targetDate != null) {
        deductionSchedule = 'Every ${_formatOrdinal(targetDate.day)}';
      }
      if (args['isAutoSplit'] != null) {
        final bool auto = args['isAutoSplit'] == true ||
            args['isAutoSplit'].toString().toLowerCase() == 'true';
        currentMode = auto ? SplitMode.autoSplit : SplitMode.customSplit;
      }
      debugPrint("DEDUCTION CARD LOADED SUCCESSFULLY:");
      debugPrint("   Title: $fundTitle");
      debugPrint("   Subtitle: $fundSubtitle");
      debugPrint("   Monthly Target: $monthlyTarget");
      debugPrint("   Schedule: $deductionSchedule");
      debugPrint("   Months Badge: $monthsLeftBadge");
      update();
    }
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
}