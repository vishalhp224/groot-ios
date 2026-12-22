import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/CreateGoalController.dart';
import 'package:groot/utility/Utils.dart';
import 'package:groot/utility/sharedPref.dart';

Future<bool> deleteGoalApi(
    BuildContext context,
    CreateGoalController controller,
    String goalId,
    ) async {
  Api api = Api();

  var body = {
    "goalId": goalId,
  };

  final String baseUrl = 'https://groot-app-backend-i9ab.onrender.com';
  String endpoint = api.delGoal.trim();

  final String cleanBase = baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;
  final String cleanEndpoint = endpoint.replaceAll(RegExp(r'^/+'), '');

  final String fullUrl = endpoint.startsWith('http')
      ? endpoint
      : '$cleanBase/$cleanEndpoint';

  String token = sharedPref.getStringPref("token").trim();

  debugPrint("========== DELETE GOAL API ==========");
  debugPrint(" FULL DELETE GOAL URL: $fullUrl");
  debugPrint(" BODY: $body");
  debugPrint(" TOKEN: ${token.isNotEmpty ? 'Bearer found' : 'TOKEN EMPTY!'}");

  dynamic apiResponse;
  try {
    Dio dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );

    Response response = await dio.delete(
      fullUrl,
      data: body,
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization':
          token.startsWith('Bearer ') ? token : 'Bearer $token',
        },
      ),
    );

    debugPrint("REAL SENT URI: ${response.realUri}");
    debugPrint("RESPONSE: ${response.data}");

    apiResponse = response.data;
  } on DioException catch (e) {
    debugPrint(" DIO ERROR URI: ${e.requestOptions.uri}");
    debugPrint(" DIO ERROR DATA: ${e.response?.data}");
    apiResponse = e.response?.data;
  }

  if (!context.mounted) return false;

  if (apiResponse != null) {
    final int statusCode =
        int.tryParse('${apiResponse['statusCode'] ?? 0}') ?? 0;

    if (statusCode == 200 ||
        apiResponse['success'] == true ||
        apiResponse['status'] == true) {
      Utils.showToast(
        apiResponse['message'] ?? 'Goal deleted successfully',
        context,
      );

      controller.goalsList.removeWhere((g) => g.id == goalId);

      if (controller.selectedGoalIndex >= controller.goalsList.length) {
        controller.selectedGoalIndex =
        controller.goalsList.isEmpty ? 0 : controller.goalsList.length - 1;
      }

      controller.saveToStorage();
      controller.update();

      return true;
    } else {
      Utils.showToast(
        apiResponse['message'] ?? 'Failed to delete goal',
        context,
      );
      return false;
    }
  }

  Utils.showToast('Failed to delete goal. Please try again.', context);
  return false;
}