
import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/IncomeExpense/IEController.dart';
import 'package:groot/utility/Utils.dart';
Future<bool> addIEApi(
    BuildContext context,
    IeController controller,
    ) async {
  if (controller.isLoading) return false;

  controller.isLoading = true;
  controller.update();

  try {
    final Api api = Api();
    final GetStorage storage = GetStorage();

    final double? amount =
    double.tryParse(controller.amountController.text.trim());

    if (amount == null || amount <= 0) {
      Utils.showToast('Please enter a valid amount', context);
      return false;
    }

    final String token =
        storage.read('accessToken')?.toString() ?? '';

    if (token.isEmpty) {
      Utils.showToast('Access token not found', context);
      return false;
    }


    final Map<String, dynamic> body = {
      'cardId': controller.cardId,
      'amount': amount,
      'transactionType': controller.isIncome ? 'CREDIT' : 'DEBIT',
      'dateOfTranaction': controller.dateOfTranaction,
      'paymentType': controller.paymentType,
      'categoryId': controller.categoryId,
      'description': controller.noteController.text.trim(),
    };

    debugPrint('Transaction request body: $body');
    debugPrint('Transaction request body: $body');

    final dynamic response = await api.apiJsonRequest(
      body,
      api.Transaction,
      token,
    );

    debugPrint('Transaction response: $response');

    if (response is! Map) {
      if (context.mounted) {
        Utils.showToast('Invalid server response', context);
      }
      return false;
    }

    final int statusCode =
        int.tryParse('${response['statusCode'] ?? 0}') ?? 0;

    if (statusCode == 200 || statusCode == 201) {
      if (context.mounted) {
        Utils.showToast('Transaction added successfully', context);
      }
      return true;
    }

    final dynamic message = response['message'];
    if (context.mounted) {
      Utils.showToast(
        message is String ? message : 'Transaction failed',
        context,
      );
    }
    return false;
  } catch (e, stackTrace) {
    debugPrint('Transaction error: $e');
    debugPrintStack(stackTrace: stackTrace);
    if (context.mounted) {
      Utils.showToast('Something went wrong', context);
    }
    return false;
  } finally  {
    controller.isLoading = false;
    controller.update();
  }
}