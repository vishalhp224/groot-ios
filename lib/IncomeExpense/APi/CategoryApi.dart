import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/IncomeExpense/IEController.dart';
import 'package:groot/Model/CategoryModelClass.dart';
import '../../APi/Api.dart';

Future<void> getCategories(IeController controller, dynamic context) async {
  if (controller.isCategoryLoading) return;
  controller.isCategoryLoading = true;
  controller.update();

  try {
    final Api api = Api();
    final GetStorage storage = GetStorage();
    final String token = storage.read('accessToken')?.toString() ??
        storage.read('token')?.toString() ??
        '';
    if (token.isEmpty) {
      debugPrint('ERROR: accessToken not found');
      return;
    }

    final dynamic rawResponse = await api.apiJsonRequestGet(
      <String, dynamic>{},
      api.GetCategories,
      token,
    );
    debugPrint('Categories response: $rawResponse');

    if (rawResponse is! Map) {
      debugPrint('ERROR: Invalid categories response');
      return;
    }

    final CategoryResponseModel parsedResponse =
    CategoryResponseModel.fromJson(Map<String, dynamic>.from(rawResponse));

    if (parsedResponse.statusCode != 200) {
      debugPrint('Categories API error: ${parsedResponse.message}');
      return;
    }

    if (parsedResponse.category == null) {
      debugPrint('ERROR: response[category] is null');
      return;
    }

    // Only load visible categories (hideCategory is completely excluded)
    final visible = parsedResponse.category!.visibleCategory;

    controller.debitCategories = visible.debit
        .where((item) => !item.isHide)
        .map(
          (item) => item.toMap(
        getIcon: controller.getCategoryIcon,
        getColor: controller.getCategoryColor,
      ),
    )
        .toList();

    controller.creditCategories = visible.credit
        .where((item) => !item.isHide)
        .map(
          (item) => item.toMap(
        getIcon: controller.getCategoryIcon,
        getColor: controller.getCategoryColor,
      ),
    )
        .toList();

    // Update selected category safely
    if (controller.currentCategories.isNotEmpty) {
      if (controller.selectedCategoryIndex >=
          controller.currentCategories.length) {
        controller.selectedCategoryIndex = 0;
      }
      controller.categoryId = controller
          .currentCategories[controller.selectedCategoryIndex]['id']
          .toString();
    } else {
      controller.categoryId = '';
    }

    debugPrint('Credit categories loaded: ${controller.creditCategories.length}');
    debugPrint('Debit categories loaded: ${controller.debitCategories.length}');
  } catch (e, stackTrace) {
    debugPrint('Get category error: $e');
    debugPrintStack(stackTrace: stackTrace);
  } finally {
    // controller.isCategoryLoading = false;
  controller.isCategoryLoading = false;
  controller.update();
  }
}