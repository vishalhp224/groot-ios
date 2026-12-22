import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/APi/Api.dart';
import '../HomeController.dart';

Future<void> getTodayTransactionsApi(
    HomeController controller,
    String cardId, {
      BuildContext? context,
    }) async {
  final String validCardId = cardId.trim();
  if (validCardId.isEmpty || controller.isControllerDisposed) {
    debugPrint('Card ID is empty or controller disposed, skipping API call');
    return;
  }

  final bool isCached =
  controller.cardTransactionsCache.containsKey(validCardId);
  if (!isCached) {
    controller.isTransactionsLoading = true;
    controller.update();
  }

  try {
    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
    final String token = await api.getSavedAccessToken();
    final String refreshToken = await api.getSavedRefreshToken();

    if (token.isEmpty && refreshToken.isEmpty) {
      debugPrint('Error: Access and refresh tokens not found in storage');
      return;
    }

    debugPrint(
      '[API CALL] Fetching today transactions for Card ID: $validCardId',
    );

    final response = await api.apiJsonRequestGet(
      {
        'cardId': validCardId,
        'filter': 'TODAY',
      },
      api.GetTransaction,
      token,
    );

    if (controller.isControllerDisposed) return;

    debugPrint('[API RESPONSE] for $validCardId: $response');

    if (controller.selectedCardId.isNotEmpty &&
        controller.selectedCardId != validCardId) {
      debugPrint('User swiped away from $validCardId, ignoring response');
      return;
    }
    if (controller.selectedCardId.isEmpty) {
      controller.selectedCardId = validCardId;
    }

    bool isSuccess = false;
    if (response is Map) {
      final int? parsedCode = int.tryParse('${response['statusCode'] ?? ''}');
      final bool isError =
          (parsedCode != null && parsedCode >= 400) || response['error'] != null;
      final code = response['statusCode'] ?? response['status'];
      if (!isError &&
          (code == 200 ||
              code == '200' ||
              code == true ||
              response['success'] == true ||
              response['transaction'] != null ||
              response['data'] != null ||
              response['transactions'] != null)) {
        isSuccess = true;
      }
    } else if (response is List) {
      isSuccess = true;
    }

    if (isSuccess) {
      controller.loadTodayTransactionsFromApi(
        cardId: validCardId,
        response: response is Map
            ? Map<String, dynamic>.from(response)
            : {'data': response},
      );
    } else {
      debugPrint('Server returned non-success response: $response');
    }
  } catch (e, stackTrace) {
    debugPrint('[API ERROR] Get today transaction error: $e');
    debugPrintStack(stackTrace: stackTrace);
  } finally {
    if (!controller.isControllerDisposed &&
        (controller.selectedCardId.isEmpty ||
            controller.selectedCardId == validCardId)) {
      controller.isTransactionsLoading = false;
      controller.update();
    }
  }
}