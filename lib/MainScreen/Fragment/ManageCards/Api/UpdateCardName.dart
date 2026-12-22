import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/ManageCardController.dart';

Future<bool> UpdateCardApi(
    ManageCardController controller,
    String cardId,
    String newName, {
      required num creditLimit,
      required num debitLimit,
      required bool isHide,
    }) async {
  controller.isLoading = true;
  controller.update();

  try {
    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
    final String token = await api.getSavedAccessToken();
    final String refreshToken = await api.getSavedRefreshToken();

    if (token.isEmpty && refreshToken.isEmpty) {
      Get.snackbar('Error', 'Please log in again.');
      return false;
    }

    final String trimmedName = newName.trim();
    final Map<String, dynamic> body = {
      'cardId': cardId,
      'cardName': trimmedName,
      'creditLimit': creditLimit,
      'debitLimit': debitLimit,
      'isHide': isHide,
    };

    final response = await api.apiJsonRequestPatch(
      body,
      api.UpdateCard,
      token,
    );

    if (response == null) return false;

    if (response is Map) {
      final int? parsedStatus = int.tryParse('${response['statusCode'] ?? ''}');
      if (response['error'] != null ||
          response['success'] == false ||
          response['status'] == false ||
          (parsedStatus != null && parsedStatus >= 400)) {
        return false;
      }
    }

    return true;
  } catch (e) {
    debugPrint('Update card error: $e');
    return false;
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}