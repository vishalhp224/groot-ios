import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../APi/Api.dart';
import '../DeductionController.dart';

Future<Map<String, dynamic>?> SaveDeductionApi(
    BuildContext context,
    DeductionController controller, {
      required String savingGoalId,
      required bool isAutoSplit,
      required List<Map<String, dynamic>> cards,
    }) async {
  final Api api = Api();
  final storage = GetStorage();

  final String goalId = savingGoalId.trim();
  if (goalId.isEmpty) {
    Utils.showToast('Saving Goal ID is missing.', context);
    return null;
  }

  final List<Map<String, dynamic>> validCards = cards.where((card) {
    final String id = (card['cardId'] ?? '').toString().trim();
    final double pct =
        double.tryParse('${card['allocationPercentage'] ?? 0}') ?? 0.0;
    final double amt =
        double.tryParse('${card['monthlyDeductionAmount'] ?? 0}') ?? 0.0;
    return id.isNotEmpty && pct >= 0.01 && amt >= 0.01;
  }).toList();

  if (validCards.isEmpty) {
    Utils.showToast(
      'Please assign at least 0.01% and 0.01 amount to a card.',
      context,
    );
    return null;
  }

  String token = storage.read('accessToken')?.toString() ?? '';
  if (token.isEmpty) {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('accessToken') ?? '';
  }

  if (token.isEmpty) {
    if (context.mounted) {
      Utils.showToast('Token not found. Please log in again.', context);
    }
    return null;
  }

  final Map<String, dynamic> body = {
    'savingGoalId': goalId,
    'isAutoSplit': isAutoSplit,
    'cards': validCards,
  };

  try {
    final String endpoint = api.deduction;

    print('SAVE DEDUCTION RULE URL: $endpoint');
    print('SAVE DEDUCTION RULE BODY: $body');

    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      endpoint,
      token,
    );

    print('SAVE DEDUCTION RULE RESPONSE: $apiResponse');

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
          message is String ? message : 'Deduction rule saved successfully.',
          context,
        );
      }
      return result;
    }

    if (context.mounted) {
      Utils.showToast(
        message is List
            ? message.join(', ')
            : message?.toString() ?? 'Failed to save deduction rule.',
        context,
      );
    }
    return null;
  } catch (e) {
    debugPrint('Save Deduction Rule API error: $e');
    if (context.mounted) {
      Utils.showToast(
        'Failed to save deduction rule. Please try again.',
        context,
      );
    }
    return null;
  }
}