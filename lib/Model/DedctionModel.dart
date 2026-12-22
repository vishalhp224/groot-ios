import 'package:flutter/material.dart';

typedef DedctionModel = CardDeductionModel;

class CardDeductionModel {
  final String id;
  String name;
  double savedAmount;
  int percentage;
  final int iconCodePoint;
  final String? iconFontFamily;
  final String? iconFontPackage;
  bool isActive;
  final int colorValue;

  CardDeductionModel({
    required this.id,
    required this.name,
    this.savedAmount = 0.0,
    this.percentage = 0,
    required this.iconCodePoint,
    this.iconFontFamily,
    this.iconFontPackage,
    this.isActive = true,
    this.colorValue = 0xFF10B981,
  });

  IconData get icon {
    if (iconCodePoint == Icons.account_balance_wallet_rounded.codePoint) {
      return Icons.account_balance_wallet_rounded;
    }
    if (iconCodePoint == Icons.savings_rounded.codePoint) {
      return Icons.savings_rounded;
    }
    if (iconCodePoint == Icons.account_balance_rounded.codePoint) {
      return Icons.account_balance_rounded;
    }
    return Icons.credit_card_rounded;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cardId': id,
      'name': name,
      'cardName': name,
      'title': name,
      'savedAmount': savedAmount,
      'balance': savedAmount,
      'percentage': percentage,
      'iconCodePoint': iconCodePoint,
      'iconFontFamily': iconFontFamily,
      'iconFontPackage': iconFontPackage,
      'isActive': isActive,
      'colorValue': colorValue,
    };
  }

  factory CardDeductionModel.fromJson(Map<String, dynamic> json) {
    return CardDeductionModel(
      id: json['id']?.toString() ??
          json['cardId']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      // Reads 'name', 'cardName', or 'title' from your original card
      name: json['cardName']?.toString() ??
          json['name']?.toString() ??
          json['title']?.toString() ??
          'Custom Card',
      // Reads 'savedAmount', 'balance', or 'amount' from your original card
      savedAmount: (json['savedAmount'] as num?)?.toDouble() ??
          (json['balance'] as num?)?.toDouble() ??
          (json['amount'] as num?)?.toDouble() ??
          0.0,
      percentage: (json['percentage'] as num?)?.toInt() ?? 0,
      iconCodePoint: (json['iconCodePoint'] as num?)?.toInt() ??
          Icons.credit_card_rounded.codePoint,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}