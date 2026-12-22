import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardController.dart';
import 'package:groot/utility/Utils.dart';

Future<Map<String, dynamic>?> CreateCardApi(
    BuildContext context,
    ManageCardController controller,
    String cardName, {
      num? creditLimit,
      num? debitLimit,
      bool? isHide,
    }) async {
  final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());

  final String name = cardName.trim();
  if (name.isEmpty) {
    Utils.showToast('Please enter card name.', context);
    return null;
  }

  final num? resolvedCredit = creditLimit ??
      num.tryParse(controller.creditLimitController.text.trim());
  if (resolvedCredit == null || resolvedCredit < 0) {
    Utils.showToast('Please enter a valid credit limit.', context);
    return null;
  }

  final num? resolvedDebit = debitLimit ??
      num.tryParse(controller.debitLimitController.text.trim());
  if (resolvedDebit == null || resolvedDebit < 0) {
    Utils.showToast('Please enter a valid debit limit.', context);
    return null;
  }

  final String token = await api.getSavedAccessToken();
  final String refreshToken = await api.getSavedRefreshToken();
  if (token.isEmpty && refreshToken.isEmpty) {
    if (context.mounted) {
      Utils.showToast('Token not found. Please log in again.', context);
    }
    return null;
  }

  final Map<String, dynamic> body = {
    'cardName': name,
    'creditLimit': resolvedCredit,
    'debitLimit': resolvedDebit,
    'isHide': isHide ?? controller.isHide,
  };

  try {
    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.CreateCard,
      token,
    );

    if (apiResponse == null || apiResponse is! Map) {
      if (context.mounted) {
        Utils.showToast('Invalid response from server.', context);
      }
      return null;
    }

    final Map<String, dynamic> result = Map<String, dynamic>.from(apiResponse);
    final int? statusCode = int.tryParse('${result['statusCode'] ?? ''}');
    final dynamic message = result['message'];

    final bool isErrorStatus = statusCode != null && statusCode >= 400;
    final bool isSuccessStatus = statusCode == 200 || statusCode == 201;
    final bool hasSuccessPayload = !isErrorStatus &&
        (result['success'] == true ||
            result['status'] == true ||
            result['card'] is Map ||
            result['data'] is Map ||
            result.containsKey('id') ||
            result.containsKey('_id') ||
            result.containsKey('cardId'));

    if (isSuccessStatus || hasSuccessPayload) {
      if (context.mounted) {
        Utils.showToast(
          message is String && message.trim().isNotEmpty
              ? message
              : 'Card created successfully.',
          context,
        );
      }
      return result;
    }

    if (context.mounted) {
      Utils.showToast(
        message is List
            ? message.join(', ')
            : message?.toString() ?? 'Failed to create card.',
        context,
      );
    }
    return null;
  } catch (e) {
    debugPrint('Create Card API error: $e');
    if (context.mounted) {
      Utils.showToast('Failed to create card. Please try again.', context);
    }
    return null;
  }
}