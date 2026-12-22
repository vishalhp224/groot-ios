import 'package:flutter/material.dart';
import 'package:groot/utility/ColorCode.dart';

class CategoryResponseModel {
  final int statusCode;
  final String message;
  final CategoryGroups? category;

  CategoryResponseModel({
    required this.statusCode,
    required this.message,
    this.category,
  });

  factory CategoryResponseModel.fromJson(Map<String, dynamic> json) {
    return CategoryResponseModel(
      statusCode: int.tryParse('${json['statusCode'] ?? 0}') ?? 0,
      message: json['message']?.toString() ?? '',
      category: json['category'] is Map
          ? CategoryGroups.fromJson(Map<String, dynamic>.from(json['category']))
          : null,
    );
  }
}

class CategoryGroups {
  final CategoryTypeLists visibleCategory;
  final CategoryTypeLists hiddenCategory;

  CategoryGroups({
    required this.visibleCategory,
    required this.hiddenCategory,
  });

  factory CategoryGroups.fromJson(Map<String, dynamic> json) {
    final visibleRaw = json['visiableCategory'] ?? json['visibleCategory'];
    final hiddenRaw = json['hideCategory'] ?? json['hiddenCategory'];

    return CategoryGroups(
      visibleCategory: visibleRaw is Map
          ? CategoryTypeLists.fromJson(Map<String, dynamic>.from(visibleRaw))
          : CategoryTypeLists.empty(),
      hiddenCategory: hiddenRaw is Map
          ? CategoryTypeLists.fromJson(Map<String, dynamic>.from(hiddenRaw))
          : CategoryTypeLists.empty(),
    );
  }
}

class CategoryTypeLists {
  final List<CategoryItem> debit;
  final List<CategoryItem> credit;

  CategoryTypeLists({
    required this.debit,
    required this.credit,
  });

  factory CategoryTypeLists.empty() => CategoryTypeLists(debit: [], credit: []);

  factory CategoryTypeLists.fromJson(Map<String, dynamic> json) {
    List<CategoryItem> parseList(dynamic list) {
      if (list is! List) return [];
      return list
          .whereType()
          .map((e) => CategoryItem.fromJson(Map<String, dynamic>.from(e)))
          .where((item) => item.id.isNotEmpty)
          .toList();
    }

    return CategoryTypeLists(
      debit: parseList(json['debit']),
      credit: parseList(json['credit']),
    );
  }
}

class CategoryItem {
  final String id;
  final String name;
  final String categoryType;
  final String? iconName;
  final String? colorHex;
  final bool isDefault;
  final bool isHide;

  CategoryItem({
    required this.id,
    required this.name,
    required this.categoryType,
    this.iconName,
    this.colorHex,
    required this.isDefault,
    required this.isHide,
  });

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? json['categoryName'] ?? 'Category').toString(),
      categoryType: (json['categoryType'] ?? '').toString(),
      iconName: json['icon']?.toString(),
      colorHex: json['color']?.toString(),
      isDefault: json['isDefault'] == true ||
          json['isDefault']?.toString().toLowerCase() == 'true' ||
          json['isDefault'] == 1,
      isHide: json['isHide'] == true ||
          json['isHide']?.toString().toLowerCase() == 'true' ||
          json['isHide'] == 1,
    );
  }

  /// Works with both CategoriesController and IeController
  Map<String, dynamic> toMap({
    required IconData Function(String) getIcon,
    required Color Function(String) getColor,
  }) {
    final bool isCredit = categoryType.toUpperCase() == 'CREDIT';

    final IconData resolvedIcon = (iconName != null && iconName!.isNotEmpty)
        ? getIcon(iconName!)
        : Icons.category_outlined;

    Color resolvedColor = isCredit ? ColorCode.topBlue : ColorCode.redColor;
    if (colorHex != null && colorHex!.isNotEmpty) {
      final parsedColor = getColor(colorHex!);
      if (parsedColor != Colors.white) {
        resolvedColor = parsedColor;
      }
    }

    return <String, dynamic>{
      'id': id,
      '_id': id,
      'name': name,
      'categoryName': name,
      'categoryType': categoryType.isNotEmpty
          ? categoryType
          : (isCredit ? 'CREDIT' : 'DEBIT'),
      'iconName': iconName ?? '',
      'icon': resolvedIcon,
      'colorHex': colorHex ?? '',
      'color': resolvedColor,
      'isDefault': isDefault,
      'isHide': isHide,
    };
  }
}