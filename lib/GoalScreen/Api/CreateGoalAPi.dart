/*
import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/GoalScreen/GoalScreenController.dart';
import 'package:groot/utility/Utils.dart';
import '../../APi/Api.dart';

Future<Map<String, dynamic>?> CreateGoalApi(
    BuildContext context,
    GoalController controller, {
      required String goalName,
      required String description,
      required num targetAmount,
      required String targetDate,
    }) async {
  final Api api = Api();
  final storage = GetStorage();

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
    'targetAmount': targetAmount,
    'targetDate': targetDate.trim(),
  };

  try {
    print('CREATE GOAL URL: ${api.createGoal}');
    print('CREATE GOAL BODY: $body');

    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.createGoal,
      token,
    );

    print('CREATE GOAL RESPONSE: $apiResponse');

    if (apiResponse == null || apiResponse is! Map) {
      Utils.showToast('Invalid response from server.', context);
      return null;
    }

    final Map<String, dynamic> result = Map<String, dynamic>.from(apiResponse);
    final int? statusCode = int.tryParse('${result['statusCode'] ?? ''}');
    final dynamic message = result['message'];

    if (statusCode == 200 || statusCode == 201) {
      Utils.showToast(
        message is String ? message : 'Goal created successfully.',
        context,
      );
      return result;
    }

    Utils.showToast(
      message is List
          ? message.join(', ')
          : message?.toString() ?? 'Failed to create goal.',
      context,
    );
    return null;
  } catch (e) {
    debugPrint('Create Goal API error: $e');
    Utils.showToast('Failed to create goal. Please try again.', context);
    return null;
  }
}*/
