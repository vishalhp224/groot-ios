
import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Transactions/TransactionController.dart';
import 'package:groot/utility/Utils.dart';
import '../../APi/Api.dart';
Future<void> getTransactionHistory(
    BuildContext context,
    TransactionsController controller,
    ) async {
  if (controller.isLoading) return;

  controller.isLoading = true;
  controller.update();

  try {
    final Api api = Api();
    final GetStorage storage = GetStorage();

    final String token =
        storage.read('accessToken')?.toString() ?? '';

    if (token.isEmpty) {
      Utils.showToast('Access token not found', context);
      return;
    }

    final String cardId = controller.cardId.toString().trim();

    if (cardId.isEmpty) {
      debugPrint('Error: cardId is empty');
      Utils.showToast('Card ID not found', context);
      return;
    }

    debugPrint('Selected Card ID: $cardId');

    final response = await api.apiJsonRequestGet(
      {
        'cardId': cardId,
        'filter': controller.selectedDateFilter,
      },
      api.GetTransaction,
      token,
    );

    debugPrint('Transaction history response: $response');

    if (response is Map &&
        int.tryParse('${response['statusCode']}') == 200) {
      controller.loadTransactionsFromApi(
        Map<String, dynamic>.from(response),
      );

      debugPrint(
        'Loaded ${controller.transactions.length} transactions',
      );
    } else {
      debugPrint('Could not load transaction history');
    }
  } catch (e, stackTrace) {
    debugPrint('Get transaction history error: $e');
    debugPrintStack(stackTrace: stackTrace);
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}