import 'package:flutter/cupertino.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/CategoryController.dart';

Future<bool> updateCategoryApi(
    CategoriesController controller,
    String categoryId,
    String newName, {
      bool? isHide,
    }) async {
  controller.isLoading = true;
  controller.update();

  try {
    final String token = GetStorage().read('accessToken') ?? '';

    if (token.isEmpty) {
      Get.snackbar('Error', 'Please log in again.');
      return false;
    }

    final Map<String, dynamic> body = {
      'categoryId': categoryId,
      'categoryName': newName.trim(),
      'isHide': ?isHide,
    };
    debugPrint('Update Category body: $body');
    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
    final response = await api.apiJsonRequestPatch(
      body,
      api.UpdateCategory,
      token,
    );
    debugPrint('Update Category response: $response');
    if (response == null) {
      return false;
    }

    if (response is Map &&
        (response['error'] != null ||
            (response['statusCode'] is num &&
                response['statusCode'] >= 400))) {
      return false;
    }

    // Extract updated values from response if returned, otherwise fallback to sent values
    final Map<String, dynamic> resMap =
    response is Map ? Map<String, dynamic>.from(response) : {};
    final String updatedName =
    (resMap['categoryName'] ?? newName).toString().trim();
    final bool? updatedIsHide = resMap['isHide'] is bool
        ? resMap['isHide'] as bool
        : (resMap['isHide'] != null
        ? resMap['isHide'].toString().toLowerCase() == 'true'
        : isHide);

    void applyUpdate(List<dynamic> list, int index) {
      list[index]['categoryName'] = updatedName;
      list[index]['name'] = updatedName;
      list[index]['title'] = updatedName;
      if (updatedIsHide != null) {
        list[index]['isHide'] = updatedIsHide;
        list[index]['isVisible'] = !updatedIsHide;
      }
    }

    int index = controller.creditCategories.indexWhere(
          (cat) => (cat['categoryId'] ?? cat['id'] ?? '').toString() == categoryId,
    );

    if (index != -1) {
      applyUpdate(controller.creditCategories, index);
      controller.update();
    } else {
      index = controller.debitCategories.indexWhere(
            (cat) =>
        (cat['categoryId'] ?? cat['id'] ?? '').toString() == categoryId,
      );

      if (index != -1) {
        applyUpdate(controller.debitCategories, index);
        controller.update();
      }
    }

    return true;
  } catch (e) {
    print('Update category error: $e');
    return false;
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}