
import 'package:flutter/material.dart';

import '../utility/ColorCode.dart';

class GraphCategoryItem {
  final String title;
  final double amount;
  final Color color;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  GraphCategoryItem({
    required this.title,
    required this.amount,
    required this.color,
    this.icon = Icons.category_outlined,
    this.iconBgColor = const Color(0xFFEAF4FE),
    this.iconColor =ColorCode.topBlue,
  });
  factory GraphCategoryItem.fromMap(
      Map<String, dynamic> map, {
        Color? color,
        IconData? icon,
        Color? iconBgColor,
        Color? iconColor,
      }) {
    return GraphCategoryItem(
      title: map['title'] ?? map['name'] ?? map['category'] ?? '',
      amount: (map['amount'] is num)
          ? (map['amount'] as num).toDouble()
          : double.tryParse(map['amount']?.toString() ?? '0') ?? 0.0,
      color: color ?? ColorCode.topBlue,
      icon: icon ?? Icons.category_outlined,
      iconBgColor: iconBgColor ?? const Color(0xFFEAF4FE),
      iconColor: iconColor ?? ColorCode.topBlue,
    );
  }
}