import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:groot/APi/Api.dart';
import 'package:groot/utility/Utils.dart';
import '../ManageCardController.dart';

Future<bool> DeleteCardApi(
    BuildContext context,
    ManageCardController controller,
    String cardId,
    ) async {
  controller.isLoading = true;
  controller.update();

  final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
  final Map<String, dynamic> body = {'cardId': cardId};
  final String endpoint = api.delCard.trim();
  final String requestPath = endpoint.startsWith('http')
      ? endpoint
      : (endpoint.startsWith('/') ? endpoint : '/$endpoint');

  dynamic apiResponse;
  int? statusCode;

  try {
    final String token = await api.getSavedAccessToken();

    final Response response = await api.dio.delete(
      requestPath,
      data: body,
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty)
            'Authorization':
            token.startsWith('Bearer ') ? token : 'Bearer $token',
        },
      ),
    );

    statusCode = response.statusCode;
    apiResponse = response.data;
  } on DioException catch (e) {
    debugPrint('[DIO ERROR ON DELETE]: ${e.response?.statusCode} ${e.message}');
    statusCode = e.response?.statusCode;
    apiResponse = e.response?.data;
  } catch (e, stack) {
    debugPrint('GENERAL ERROR ON DELETE: $e\n$stack');
  } finally {
    controller.isLoading = false;
    controller.update();
  }

  final bool isHttpSuccess = statusCode == 200 || statusCode == 201;
  final bool isBodySuccess = apiResponse is Map &&
      (apiResponse['statusCode'] == 200 ||
          apiResponse['statusCode'] == 201 ||
          apiResponse['success'] == true ||
          apiResponse['status'] == true);

  final bool success = isHttpSuccess || isBodySuccess;
  if (!success && context.mounted) {
    final String msg = (apiResponse is Map && apiResponse['message'] != null)
        ? apiResponse['message'].toString()
        : 'Failed to delete card. Please try again.';
    Utils.showToast(msg, context);
  }
  return success;
}