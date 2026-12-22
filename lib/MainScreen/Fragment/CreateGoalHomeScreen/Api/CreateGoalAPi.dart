import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/CreateGoalController.dart';
import 'package:groot/utility/Utils.dart';
Future<Map<String, dynamic>?> CreateGoalApi(
    BuildContext context,
    CreateGoalController controller, {
      required String goalName,
      required String description,
      required num targetAmount,
      required int deductionDay,
      required String targetDate,
    }) async {
  final Api api = Api();
  final storage = GetStorage();
  final int deductionDay =
      int.tryParse(controller.deductionDayController.text.trim()) ?? 5;
  final String name = goalName.trim();
  if (name.isEmpty) {
    Utils.showToast('Please enter a goal name.', context);
    return null;
  }
  if (targetAmount <= 0) {
    Utils.showToast('Please enter a valid target amount.', context);
    return null;
  }
  final String token = storage.read('accessToken')?.toString() ?? '';
  if (token.isEmpty) {
    Utils.showToast('Token not found. Please log in again.', context);
    return null;
  }
  final Map<String, dynamic> body = {
    'Goalname': name,
    'description': description.trim(),
    'deductionDay': deductionDay,
    'targetAmount': targetAmount,
    'targetDate': targetDate.trim(),
  };
  try {
    debugPrint('CREATE GOAL URL: ${api.createGoal}');
    debugPrint('CREATE GOAL BODY: $body');
    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.createGoal,
      token,
    );
    debugPrint('CREATE GOAL RESPONSE: $apiResponse');
    if (apiResponse == null || apiResponse is! Map) {
      if (context.mounted) {
        Utils.showToast('Invalid response from server.', context);
      }
      return null;
    }
    final Map<String, dynamic> result = Map<String, dynamic>.from(apiResponse);
    final int? statusCode = int.tryParse('${result['statusCode'] ?? ''}');
    final dynamic message = result['message'];
    if (statusCode == 200 || statusCode == 201) {
      if (context.mounted) {
        Utils.showToast(
          message is String ? message : 'Goal created successfully.',
          context,
        );
      }
      return result;
    }
    if (context.mounted) {
      Utils.showToast(
        message is List
            ? message.join(', ')
            : message?.toString() ?? 'Failed to create goal.',
        context,
      );
    }
    return null;
  } catch (e) {
    debugPrint('Create Goal API error: $e');
    if (context.mounted) {
      Utils.showToast('Failed to create goal. Please try again.', context);
    }
    return null;
  }
}