import 'package:flutter/material.dart';

class GoalModel {
  final String id;
  String title;
  String description;
  double targetAmount;
  double savedAmount;
  DateTime targetDate;
  String status;
  IconData icon;
  int deductionDay;
  double? monthlyTargetAmount;
  int? totalMonths;
  double? monthlyTargetPercentage;
  bool isAutoSplit;
  DateTime? createdAt;

  GoalModel({
    required this.id,
    required this.title,
    required this.description,
    required this.targetAmount,
    this.savedAmount = 0.0,
    required this.targetDate,
    this.status = 'In Progress',
    this.icon = Icons.flag_rounded,
    this.deductionDay = 5,
    this.monthlyTargetAmount,
    this.totalMonths,
    this.monthlyTargetPercentage,
    this.isAutoSplit = false,
    this.createdAt,
  });

  static const List<IconData> _knownIcons = [
    Icons.flag_rounded,
    Icons.directions_car_rounded,
    Icons.home_rounded,
    Icons.flight_takeoff_rounded,
    Icons.laptop_mac_rounded,
    Icons.shield_rounded,
    Icons.track_changes_rounded,
    Icons.savings_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.credit_card_rounded,
    Icons.star_rounded,
  ];

  static IconData _iconFromCodePoint(dynamic rawCodePoint) {
    final int? codePoint = int.tryParse('${rawCodePoint ?? ''}');
    if (codePoint == null) return Icons.flag_rounded;
    for (final icon in _knownIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.flag_rounded;
  }

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static DateTime parseDate(dynamic raw, {DateTime? fallback}) {
    final DateTime defaultDate =
    dateOnly(fallback ?? DateTime.now().add(const Duration(days: 90)));
    if (raw == null) return defaultDate;
    if (raw is DateTime) return dateOnly(raw);

    final str = raw.toString().trim();
    if (str.isEmpty) return defaultDate;

    final iso = DateTime.tryParse(str);
    if (iso != null) return dateOnly(iso);

    final parts = str.split(RegExp(r'[-/]'));
    if (parts.length == 3) {
      final p0 = int.tryParse(parts[0]);
      final p1 = int.tryParse(parts[1]);
      final p2 = int.tryParse(parts[2]);
      if (p0 != null && p1 != null && p2 != null) {
        if (parts[0].length == 4) {
          return DateTime(p0, p1, p2);
        } else if (parts[2].length == 4) {
          return DateTime(p2, p1, p0);
        }
      }
    }
    return defaultDate;
  }

  static double _parseDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString().replaceAll(',', '').trim()) ?? 0.0;
  }

  static double _firstPositiveDouble(
      Map<String, dynamic> json,
      List<String> keys,
      ) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        final v = _parseDouble(json[key]);
        if (v > 0) return v;
      }
    }
    return 0.0;
  }

  bool get isCompleted =>
      status.trim().toLowerCase() == 'completed' ||
          (targetAmount > 0 && savedAmount >= targetAmount);

  double get effectiveSavedAmount =>
      (isCompleted && savedAmount < targetAmount) ? targetAmount : savedAmount;

  double get progress {
    if (isCompleted) return 1.0;
    if (targetAmount <= 0) return 0.0;
    return (savedAmount / targetAmount).clamp(0.0, 1.0);
  }

  int get percentage {
    if (isCompleted) return 100;
    if (savedAmount > 0 && targetAmount > 0) {
      final int pct = (progress * 100).round();
      return pct == 0 ? 1 : pct;
    }
    return 0;
  }

  double get remainingAmount {
    if (isCompleted) return 0.0;
    final diff = targetAmount - savedAmount;
    return diff > 0 ? diff : 0.0;
  }

  int get daysRemaining {
    final today = dateOnly(DateTime.now());
    final target = dateOnly(targetDate);
    final diff = target.difference(today).inDays;
    return diff > 0 ? diff : 0;
  }

  int get calculatedMonths {
    if (totalMonths != null && totalMonths! > 0) return totalMonths!;
    if (daysRemaining <= 0) return 1;
    return (daysRemaining / 30.4375).round().clamp(1, 120);
  }

  double get calculatedMonthlyTarget {
    if (isCompleted) return 0.0;
    if (monthlyTargetAmount != null && monthlyTargetAmount! > 0) {
      return monthlyTargetAmount!.roundToDouble();
    }
    final double base = remainingAmount > 0 ? remainingAmount : targetAmount;
    return base > 0 ? (base / calculatedMonths).roundToDouble() : 0.0;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'targetDate': dateOnly(targetDate).toIso8601String(),
    'status': status,
    'iconCodePoint': icon.codePoint,
    'deductionDay': deductionDay,
    'monthlyTargetAmount': monthlyTargetAmount,
    'totalMonths': totalMonths,
    'monthlyTargetPercentage': monthlyTargetPercentage,
    'isAutoSplit': isAutoSplit,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    final double targetAmt = _firstPositiveDouble(json, [
      'targetAmount',
      'goalAmount',
      'amount',
      'totalAmount',
    ]);

    double savedAmt = _firstPositiveDouble(json, [
      'currentSavedAmount',
      'savedAmount',
      'currentAmount',
      'totalSaved',
      'totalSavedAmount',
      'saved_amount',
      'current_amount',
      'paidAmount',
      'totalPaidAmount',
      'deductedAmount',
      'totalDeductedAmount',
      'totalDeducted',
      'emiPaidAmount',
      'collectedAmount',
      'achievedAmount',
      'amountSaved',
      'depositedAmount',
    ]);

    // Fallback if backend sends remainingAmount instead of savedAmount
    if (savedAmt == 0 && targetAmt > 0) {
      for (final remKey in [
        'remainingAmount',
        'balanceAmount',
        'pendingAmount',
        'leftAmount',
      ]) {
        if (json.containsKey(remKey) && json[remKey] != null) {
          final double rem = _parseDouble(json[remKey]);
          if (rem >= 0 && rem < targetAmt) {
            savedAmt = targetAmt - rem;
            break;
          }
        }
      }
    }

    final double monthlyVal = _firstPositiveDouble(json, [
      'monthlyTargetAmount',
      'monthlyAmount',
      'monthlyTarget',
      'emiAmount',
      'monthlyDeductionAmount',
    ]);
    final double? apiMonthly = monthlyVal > 0 ? monthlyVal : null;

    // Fallback if backend sends completed EMI count + monthly amount
    if (savedAmt == 0 && apiMonthly != null && apiMonthly > 0) {
      for (final countKey in [
        'completedMonths',
        'paidMonths',
        'paidEmis',
        'deductedMonths',
        'completedInstallments',
        'paidInstallments',
        'emiPaidCount',
        'deductionCount',
      ]) {
        final int count = int.tryParse('${json[countKey] ?? 0}') ?? 0;
        if (count > 0) {
          savedAmt = (count * apiMonthly).clamp(0.0, targetAmt);
          break;
        }
      }
    }

    // Fallback if backend sends percentage / progress directly
    if (savedAmt == 0 && targetAmt > 0) {
      final double pct = _firstPositiveDouble(json, [
        'progressPercentage',
        'completionPercentage',
        'savedPercentage',
        'completedPercentage',
        'percentage',
      ]);
      if (pct > 0) {
        savedAmt = ((pct / 100.0) * targetAmt).clamp(0.0, targetAmt);
      } else {
        final double prog = _firstPositiveDouble(json, ['progress']);
        if (prog > 0) {
          savedAmt =
              (prog <= 1.0 ? prog * targetAmt : (prog / 100.0) * targetAmt)
                  .clamp(0.0, targetAmt);
        }
      }
    }

    final DateTime parsedTargetDate = parseDate(json['targetDate']);
    final int parsedDeductionDay = (int.tryParse(
      '${json['deductionDay'] ?? parsedTargetDate.day}',
    ) ??
        5)
        .clamp(1, 28);

    final int? parsedTotalMonths = int.tryParse(
      '${json['totalMonths'] ?? json['months'] ?? ''}',
    );

    final double? parsedMonthlyPct = double.tryParse(
      '${json['monthlyTargetPercentage'] ?? json['monthlyPercentage'] ?? ''}',
    );

    final dynamic rawCreated = json['createdAt'] ?? json['created_at'];
    final DateTime? parsedCreatedAt =
    rawCreated != null ? DateTime.tryParse(rawCreated.toString()) : null;

    return GoalModel(
      id: (json['id'] ?? json['_id'] ?? json['savingGoalId'] ?? '').toString(),
      title: (json['name'] ??
          json['goalName'] ??
          json['title'] ??
          json['Goalname'] ??
          'Savings Goal')
          .toString(),
      description: (json['description'] ?? json['desc'] ?? '').toString(),
      targetAmount: targetAmt,
      savedAmount: savedAmt,
      targetDate: parsedTargetDate,
      status: json['status']?.toString() ?? 'In Progress',
      icon: _iconFromCodePoint(json['iconCodePoint']),
      deductionDay: parsedDeductionDay,
      monthlyTargetAmount: apiMonthly,
      totalMonths:
      (parsedTotalMonths != null && parsedTotalMonths > 0)
          ? parsedTotalMonths
          : null,
      monthlyTargetPercentage:
      (parsedMonthlyPct != null && parsedMonthlyPct > 0)
          ? parsedMonthlyPct
          : null,
      isAutoSplit: json['isAutoSplit'] == true ||
          json['isAutoSplit']?.toString().toLowerCase() == 'true',
      createdAt: parsedCreatedAt,
    );
  }

  dynamic operator [](String key) {
    switch (key) {
      case 'id':
      case '_id':
      case 'savingGoalId':
      case 'goalId':
        return id;
      case 'title':
      case 'name':
      case 'goalName':
      case 'Goalname':
        return title;
      case 'description':
      case 'desc':
        return description;
      case 'targetAmount':
        return targetAmount;
      case 'savedAmount':
        return savedAmount;
      case 'currentSavedAmount':
        return savedAmount;
      case 'targetDate':
        return targetDate;
      case 'daysRemaining':
        return daysRemaining;
      case 'status':
        return status;
      case 'deductionDay':
        return deductionDay;
      case 'monthlyTargetAmount':
      case 'monthlyAmount':
      case 'monthlyTarget':
        return calculatedMonthlyTarget;
      case 'totalMonths':
        return calculatedMonths;
      case 'monthlyTargetPercentage':
        return monthlyTargetPercentage;
      case 'isAutoSplit':
        return isAutoSplit;
      default:
        return null;
    }
  }
}