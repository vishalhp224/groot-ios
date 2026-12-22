import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart' as getx;
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/utility/Utils.dart';
import 'package:groot/utility/sharedPref.dart';
import 'GetCategoriesApi.dart';

Future<void> DeleteCategoryApi({
  required BuildContext context,
  required dynamic controller,
  required String categoryId,
  required String categoryName,
}) async {
  debugPrint('DELETE CATEGORY STARTED');
  debugPrint('Target Category ID: $categoryId');
  debugPrint('Target Category Name: $categoryName');

  final Api api = Api();
  final GetStorage storage = GetStorage();

  String token = sharedPref.getStringPref("token").trim();
  if (token.isEmpty) {
    token = (storage.read('accessToken') ?? storage.read('token') ?? '')
        .toString()
        .trim();
  }

  BuildContext? getSafeContext() {
    if (context.mounted) return context;
    final ctx = getx.Get.context;
    return (ctx != null && ctx.mounted) ? ctx : null;
  }

  void showToastSafe(String msg) {
    final target = getSafeContext();
    if (target != null) {
      Utils.showToast(msg, target);
    }
  }

  if (token.isEmpty) {
    debugPrint(' ERROR: Token not found in sharedPref or GetStorage!');
    showToastSafe('Token not found. Please log in again.');
    return;
  }

  if (controller.isCategoryLoading == true) {
    debugPrint('⚠️ WARNING: Category is already loading, skipping duplicate call.');
    return;
  }
  controller.isCategoryLoading = true;
  controller.update();

  final Map<String, dynamic> body = {
    "categoryId": categoryId,
    "categoryName": categoryName,
  };

  final String baseUrl = api.apiUrl.endsWith('/')
      ? api.apiUrl.substring(0, api.apiUrl.length - 1)
      : api.apiUrl;
  final String endpoint = (api.delCategory.isNotEmpty)
      ? api.delCategory
      : '/user-dashboard/category/delete';

  final String fullUrl = endpoint.startsWith('http')
      ? endpoint
      : '$baseUrl${endpoint.startsWith('/') ? '' : '/'}$endpoint';

  debugPrint(' URL: $fullUrl');
  debugPrint(' BODY: $body');
  debugPrint(
    ' TOKEN: Bearer ${token.length > 15 ? token.substring(0, 15) : token}...',
  );

  try {
    final Dio dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 50),
        receiveTimeout: const Duration(seconds: 50),
        sendTimeout: const Duration(seconds: 50),
      ),
    );

    debugPrint('Sending DELETE request to server...');

    final Response res = await dio.delete(
      fullUrl,
      data: body,
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': token.startsWith('Bearer ') ? token : 'Bearer $token',
        },
      ),
    );

    debugPrint('   DELETE CATEGORY SUCCESS   ');
    debugPrint('STATUS CODE: ${res.statusCode}');
    debugPrint(' RESPONSE DATA: ${res.data}');

    final dynamic responseData = res.data;
    final int statusCode = res.statusCode ?? 0;

    if (statusCode == 200 ||
        statusCode == 201 ||
        (responseData is Map && responseData['statusCode'] == 200)) {
      final String msg =
          (responseData is Map ? responseData['message'] : null)?.toString() ??
              'Category deleted successfully';
      showToastSafe(msg);

      try {
        controller.creditCategories.removeWhere((c) =>
        (c['categoryId'] ?? c['id'] ?? '').toString() == categoryId);
        controller.debitCategories.removeWhere((c) =>
        (c['categoryId'] ?? c['id'] ?? '').toString() == categoryId);
      } catch (_) {}

      controller.isCategoryLoading = false;
      controller.update();

      final targetCtx = getSafeContext();
      if (targetCtx != null) {
        await getCategories(controller, targetCtx);
      }
    } else {
      final String errorMsg =
          (responseData is Map ? responseData['message'] : null)?.toString() ??
              'Delete failed';
      showToastSafe(errorMsg);
    }
  } on DioException catch (dioErr) {
    debugPrint('STATUS: ${dioErr.response?.statusCode}');
    debugPrint('MESSAGE: ${dioErr.message}');
    debugPrint('RESPONSE DATA: ${dioErr.response?.data}');
    String errorMsg = 'Failed to delete category';
    if (dioErr.response?.data is Map) {
      errorMsg = dioErr.response!.data['message']?.toString() ?? errorMsg;
    } else if (dioErr.type == DioExceptionType.connectionTimeout ||
        dioErr.type == DioExceptionType.receiveTimeout) {
      errorMsg = 'Connection timed out. Server is waking up, please retry.';
    } else if (dioErr.type == DioExceptionType.connectionError) {
      errorMsg = 'No internet connection.';
    }
    showToastSafe(errorMsg);
  } catch (e, stackTrace) {
    debugPrint(' GENERAL DELETE ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
    showToastSafe('Something went wrong. Please try again.');
  } finally {
    controller.isCategoryLoading = false;
    controller.update();
  }
}