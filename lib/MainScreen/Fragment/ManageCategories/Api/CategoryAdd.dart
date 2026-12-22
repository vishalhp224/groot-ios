import 'package:flutter/material.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/utility/ColorCode.dart';

Future<dynamic> AddCategoryApi({
  required BuildContext context,
  required dynamic controller,
  required String token,
  required String categoryName,
  required String categoryType,
}) async {

  controller.isLoading = true;
  controller.update();

  final Api api = Api();

  final Map<String, dynamic> body = {
    "categoryName": categoryName.trim(),
    "categoryType": categoryType.trim(),
  };

  try {
    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.addCategory,
      token,
    );

    debugPrint('Add Category Response: $apiResponse');

    if (apiResponse != null) {
      if (apiResponse is Map &&
          (apiResponse['error'] != null ||
              (apiResponse['statusCode'] is num &&
                  apiResponse['statusCode'] >= 400))) {
        final String errorMsg =
            apiResponse['message']?.toString() ?? 'Failed to add category';

        if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor:ColorCode.redColor,
            ),
          );
        }
        return null;
      }

      final Map<String, dynamic> newCategory = {
        if (apiResponse is Map && apiResponse['data'] is Map)
          ...apiResponse['data']
        else ...{
          'categoryName': categoryName.trim(),
          'name': categoryName.trim(),
          'categoryType': categoryType,
        }
      };

      if (categoryType.toLowerCase() == 'credit') {
        controller.creditCategories.add(newCategory);
      } else {
        controller.debitCategories.add(newCategory);
      }
      controller.update();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Category added successfully!'),
            backgroundColor: ColorCode.greenColor,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),

          ),
        );
      }

      return apiResponse;
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to add category. Please try again.'),
            backgroundColor: ColorCode.redColor,
          ),
        );
      }
    }
  } catch (e) {
    debugPrint('Error adding category: $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add category: $e'),
          backgroundColor:ColorCode.redColor,
        ),
      );
    }
  } finally {
    controller.isLoading = false;
    controller.update();
  }

  return null;
}