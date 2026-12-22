import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/CategoryController.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/Utils.dart';

bool _toBool(dynamic val) =>
    val == true || val == 1 || val?.toString().toLowerCase().trim() == 'true';

List _parseCategories(
    CategoriesController controller,
    dynamic items,
    bool isCredit, {
      bool forceHide = false,
    }) {
  if (items is! Iterable) return [];

  return items.whereType().map((raw) {
    final item = Map<String, dynamic>.from(raw);
    final id = (item['_id'] ?? item['id'] ?? item['categoryId'] ?? '').toString();
    final name = (item['categoryName'] ?? item['name'] ?? item['title'] ?? 'Category').toString();
    final iconName = (item['icon'] ?? item['iconName'] ?? '').toString();
    final colorHex = (item['color'] ?? item['colorHex'] ?? '').toString();

    final parsedColor = colorHex.isNotEmpty ? controller.getCategoryColor(colorHex) : Colors.white;
    final color = parsedColor != Colors.white
        ? parsedColor
        : (isCredit ? ColorCode.topBlue : ColorCode.redColor);

    return <String, dynamic>{
      ...item,
      'id': id,
      '_id': id,
      'name': name,
      'categoryName': name,
      'categoryType': item['categoryType']?.toString() ?? (isCredit ? 'CREDIT' : 'DEBIT'),
      'iconName': iconName,
      'icon': iconName.isNotEmpty ? controller.getCategoryIcon(iconName) : Icons.category_outlined,
      'color': color,
      'isDefault': _toBool(item['isDefault'] ?? item['is_default']),
      'isHide': forceHide || _toBool(item['isHide'] ?? item['is_hide']),
    };
  }).where((e) => e['id'].toString().isNotEmpty).toList();
}

Future<void> getCategories(
    CategoriesController controller,
    BuildContext safeContext, {
      BuildContext? context,
    }) async {
  if (controller.isCategoryLoading) return;
  controller.isCategoryLoading = true;
  controller.update();

  void showMessage(String message, {bool isError = false}) {
    final targetContext = context ?? Get.context;
    if (targetContext == null) return;
    try {
      Utils.showToast(message, targetContext, isError);
    } catch (_) {
      ScaffoldMessenger.of(targetContext).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  try {
    final storage = GetStorage();
    final token = (storage.read('accessToken') ?? storage.read('token') ?? '').toString();

    if (token.isEmpty) {
      showMessage('Session expired. Please log in again.', isError: true);
      return;
    }

    final api = Api();
    final response = await api.apiJsonRequestGet(<String, dynamic>{}, api.GetCategories, token);

    if (response is! Map) {
      showMessage('Unable to load categories. Please try again.', isError: true);
      return;
    }

    final statusCode = int.tryParse('${response['statusCode'] ?? 0}') ?? 0;
    if (statusCode != 200) {
      showMessage(response['message']?.toString() ?? 'Failed to load categories', isError: true);
      return;
    }

    final categoryData = response['category'];
    if (categoryData is! Map) {
      showMessage('No categories data received.', isError: true);
      return;
    }

    final visibleGroup = (categoryData['visiableCategory'] ??
        categoryData['visibleCategory'] ??
        categoryData) as Map;

    final hiddenGroup = (categoryData['hideCategory'] ??
        categoryData['hiddenCategory'] ??
        const {}) as Map;

    controller.debitCategories = [
      ..._parseCategories(controller, visibleGroup['debit'], false),
      ..._parseCategories(controller, hiddenGroup['debit'], false, forceHide: true),
    ].cast();

    controller.creditCategories = [
      ..._parseCategories(controller, visibleGroup['credit'], true),
      ..._parseCategories(controller, hiddenGroup['credit'], true, forceHide: true),
    ].cast();
    if (controller.currentCategories.isNotEmpty) {
      if (controller.selectedCategoryIndex >= controller.currentCategories.length) {
        controller.selectedCategoryIndex = 0;
      }
      controller.categoryId =
          controller.currentCategories[controller.selectedCategoryIndex]['id'].toString();
    } else {
      controller.categoryId = '';
    }

    debugPrint('Credit categories loaded: ${controller.creditCategories.length}');
    debugPrint('Debit categories loaded: ${controller.debitCategories.length}');
  } catch (e, stackTrace) {
    debugPrint('GET CATEGORIES ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
    showMessage('Something went wrong while loading categories.', isError: true);
  } finally {
    controller.isCategoryLoading = false;
    controller.update();
  }
}