import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/CreateGoalHomeScreen/CreateGoalController.dart';
import 'package:groot/Model/goalModel.dart';

Future<void> getGoals(
    CreateGoalController controller) async {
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

    final dynamic rawData = response['data'];
    final List? rawList = rawData is List
        ? rawData
        : (rawData is Map && rawData['goals'] is List)
        ? rawData['goals'] as List
        : null;
    if (rawList == null) return;

    final List<GoalModel> apiGoals = rawList
        .whereType<Map>()
        .map((item) => GoalModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    final bool hasTimestamps =
        apiGoals.where((g) => g.createdAt != null).length >= 2;
    if (hasTimestamps) {
      apiGoals.sort((a, b) {
        final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });
    }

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
}