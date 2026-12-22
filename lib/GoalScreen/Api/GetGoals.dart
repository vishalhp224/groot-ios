/*
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Screens/GoalScreen/GoalScreenController.dart';
import '../../../Model/goalModel.dart';
import '../../APi/Api.dart';

Future<void> getGoals(GoalController controller) async {
  debugPrint('Calling Get Goals API...');

  try {
    final Api api = Api();
    final storage = GetStorage();

    final String token = storage.read('accessToken')?.toString() ?? '';
    if (token.isEmpty) {
      debugPrint('ERROR: accessToken not found');
      return;
    }

    final Map<String, dynamic> body = {};

    debugPrint('GET endpoint: ${api.getGoal}');

    final dynamic response = await api.apiJsonRequestGet(
      body,
      api.getGoal,
      token,
    );

    debugPrint('API response: $response');

    if (response is! Map) return;

    final int statusCode = int.tryParse('${response['statusCode'] ?? 0}') ?? 0;
    if (statusCode != 200) {
      debugPrint('API ERROR: ${response['message']}');
      return;
    }

    final dynamic data = response['data'];
    if (data is! List) return;

    final List<GoalModel> apiGoals = data
        .whereType<Map>()
        .map((item) => GoalModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    controller.goalsList = apiGoals;

    if (controller.selectedGoalIndex >= controller.goalsList.length) {
      controller.selectedGoalIndex = 0;
    }

    controller.saveToStorage();
    controller.update();

    debugPrint('Goals successfully loaded: ${controller.goalsList.length}');
  } catch (e, stackTrace) {
    debugPrint('GET GOAL API ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
  } finally {
    controller.update();
  }
}*/
