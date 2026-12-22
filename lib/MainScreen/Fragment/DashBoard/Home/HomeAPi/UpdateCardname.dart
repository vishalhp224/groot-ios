import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import '../HomeController.dart';

Future<bool> updateCardApi(
    HomeController controller,
    String cardId,
    String newName,
    ) async {
  controller.isLoading = true;
  controller.update();

  try {
    final String token = GetStorage().read('accessToken') ?? '';

    if (token.isEmpty) {
      Get.snackbar('Error', 'Please log in again.');
      return false;
    }

    final Map<String, dynamic> body = {
      'cardId': cardId,
      'cardName': newName.trim(),
    };

    print('Update body: $body');

    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());

    final response = await api.apiJsonRequestPatch(
      body,
      api.UpdateCard,
      token,
    );

    print('Update response: $response');

    if (response == null) {
      Get.snackbar('Error', 'No response from server.');
      return false;
    }

    if (response is Map &&
        (response['error'] != null ||
            (response['statusCode'] is num && response['statusCode'] >= 400))) {
      final String errorMessage = response['message']?.toString() ??
          response['error']?.toString() ??
          'Failed to update card.';

      Get.snackbar('Error', errorMessage);
      return false;
    }

    final int index = controller.balanceCards.indexWhere(
          (card) => (card['cardId'] ?? card['id'] ?? '').toString() == cardId,
    );

    if (index != -1) {
      controller.balanceCards[index]['title'] = newName.trim();
      controller.balanceCards[index]['name'] = newName.trim();
      controller.update();
    }

    if (response is Map && response['message'] != null) {
      Get.snackbar('Success', response['message'].toString());
    }

    return true;
  } catch (e) {
    print('Update card error: $e');
    Get.snackbar('Error', 'Something went wrong. Please try again.');
    return false;
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}