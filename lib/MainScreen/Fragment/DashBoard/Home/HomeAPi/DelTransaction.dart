import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:groot/APi/Api.dart';
import 'package:groot/utility/Utils.dart';
import '../HomeController.dart';

Future<void> deleteTransactionApi({
  required BuildContext context,
  required HomeController controller,
  required String transactionId,
  String filter = 'TODAY',
  int? targetCardIndex,
  VoidCallback? onFailure,
}) async {
  final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());

  String token = await api.getSavedAccessToken();
  final String refreshToken = await api.getSavedRefreshToken();

  final BuildContext safeContext =
  context.mounted ? context : (Get.context ?? context);

  if (token.isEmpty && refreshToken.isEmpty) {
    debugPrint('[DELETE TRANSACTION] Token is empty!');
    onFailure?.call();
    if (safeContext.mounted) {
      Utils.showToast(
        'Token not found. Please log in again.',
        safeContext,
        true,
      );
    }
    return;
  }

  final String endpoint = api.delTransactions.isNotEmpty
      ? api.delTransactions
      : '/user-dashboard/transaction/delete';
  final String requestPath = endpoint.startsWith('http')
      ? endpoint
      : (endpoint.startsWith('/') ? endpoint : '/$endpoint');

  final Map<String, dynamic> body = {
    'transactionId': transactionId,
    'filter': filter,
  };

  debugPrint(' [DELETE TRANSACTION REQUEST]');
  debugPrint(' URL: ${api.apiUrl}$requestPath');
  debugPrint(' Method: DELETE');
  debugPrint(' Body: $body');

  bool isLoaderOpen = false;
  if (!(Get.isDialogOpen ?? false)) {
    isLoaderOpen = true;
    Get.dialog(
      const Center(
        child: CircularProgressIndicator(),
      ),
      barrierDismissible: false,
    );
  }

  void closeLoading() {
    if (!isLoaderOpen) return;
    isLoaderOpen = false;
    if (Get.isDialogOpen ?? false) {
      try {
        Navigator.of(Get.overlayContext ?? safeContext, rootNavigator: true)
            .pop();
      } catch (_) {
        try {
          Get.back();
        } catch (_) {}
      }
    }
  }

  try {
    final Response res = await api.dio.delete(
      requestPath,
      data: body,
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty)
            'Authorization':
            token.startsWith('Bearer ') ? token : 'Bearer $token',
        },
      ),
    );

    closeLoading();

    final dynamic responseData = res.data;
    final int statusCode = res.statusCode ?? 0;

    debugPrint('DELETE TRANSACTION RESPONSE');
    debugPrint('Status Code: $statusCode');
    debugPrint('Response Body: $responseData');

    final int? bodyStatus = responseData is Map
        ? int.tryParse('${responseData['statusCode'] ?? ''}')
        : null;
    final bool isErrorBody = bodyStatus != null && bodyStatus >= 400;

    if ((statusCode == 200 || statusCode == 201 || bodyStatus == 200) &&
        !isErrorBody) {
      final String msg = (responseData is Map
          ? (responseData['message'] ?? responseData['messsage'])
          : null)
          ?.toString() ??
          'Transaction deleted successfully';
      if (safeContext.mounted) {
        Utils.showToast(msg, safeContext);
      }

      if (controller.isControllerDisposed) return;

      final int cardIdx = targetCardIndex ?? controller.safeCurrentPage;

      if (responseData is Map) {
        final Map<String, dynamic> data = responseData['data'] is Map
            ? Map<String, dynamic>.from(responseData['data'] as Map)
            : Map<String, dynamic>.from(responseData);

        final dynamic rawRecord = data['transactionRecord'] ?? data;
        final Map<String, dynamic> record = rawRecord is Map
            ? Map<String, dynamic>.from(rawRecord)
            : data;

        double parseAmount(dynamic val) {
          if (val == null) return 0.0;
          if (val is num) return val.toDouble();
          return double.tryParse(val.toString().trim()) ?? 0.0;
        }

        final dynamic rawBalance = record['totalBalance'] ??
            record['total_balance'] ??
            record['availableAmount'] ??
            record['available_amount'] ??
            data['totalBalance'] ??
            data['total_balance'] ??
            data['availableAmount'] ??
            data['available_amount'] ??
            responseData['totalBalance'] ??
            responseData['total_balance'] ??
            responseData['availableAmount'];

        if (rawBalance != null && controller.balanceCards.isNotEmpty) {
          final double newBalance = parseAmount(rawBalance);
          final String targetCardId = (record['cardId'] ??
              data['cardId'] ??
              controller.selectedCardId)
              .toString()
              .trim();
          controller.setCardBalanceFromApi(
            targetCardId,
            newBalance,
            fallbackCardIndex: cardIdx,
          );
        }

        final dynamic rawCredit = record['totalCredit'] ??
            record['total_credit_amount'] ??
            data['totalCredit'];
        final dynamic rawDebit = record['totalDebit'] ??
            record['total_debit_amount'] ??
            data['totalDebit'];
        if (rawCredit != null) {
          controller.todayIncome = parseAmount(rawCredit);
        }
        if (rawDebit != null) {
          controller.todayExpense = parseAmount(rawDebit);
        }
      }

      controller.transactions.removeWhere(
            (t) =>
        (t['_id'] ?? t['id'] ?? t['transactionId'])?.toString() ==
            transactionId,
      );

      if (controller.selectedCardId.isNotEmpty) {
        controller.cardTransactionsCache[controller.selectedCardId] =
        List<Map<String, dynamic>>.from(controller.transactions);
      }

      controller.saveCardBalances();
      controller.update();

      unawaited(
        controller.refreshCardsInBackground(preferredPageIndex: cardIdx),
      );
    } else {
      debugPrint(
        '[DELETE TRANSACTION] Backend returned error status: $statusCode',
      );
      onFailure?.call();
      final String errorMsg = (responseData is Map
          ? (responseData['message'] ?? responseData['messsage'])
          : null)
          ?.toString() ??
          'Delete failed';
      if (safeContext.mounted) {
        Utils.showToast(errorMsg, safeContext, true);
      }
    }
  } on DioException catch (dioErr) {
    closeLoading();

    debugPrint(' Error Type: ${dioErr.type}');
    debugPrint(' Message: ${dioErr.message}');
    debugPrint(' Status Code: ${dioErr.response?.statusCode}');
    debugPrint(' Error Response Body: ${dioErr.response?.data}');

    onFailure?.call();
    String errorMsg = 'Failed to delete transaction';
    if (dioErr.response?.data is Map) {
      errorMsg = (dioErr.response!.data['message'] ??
          dioErr.response!.data['messsage'])
          ?.toString() ??
          errorMsg;
    } else if (dioErr.type == DioExceptionType.connectionTimeout ||
        dioErr.type == DioExceptionType.receiveTimeout) {
      errorMsg = 'Connection timed out. Please try again.';
    } else if (dioErr.type == DioExceptionType.connectionError) {
      errorMsg = 'No internet connection.';
    }
    if (safeContext.mounted) {
      Utils.showToast(errorMsg, safeContext, true);
    }
  } catch (e, stack) {
    closeLoading();

    debugPrint(' [GENERAL ERROR IN DELETE TRANSACTION]: $e');
    debugPrint(' Stack Trace: $stack');

    onFailure?.call();
    if (safeContext.mounted) {
      Utils.showToast(
        'Something went wrong. Please try again.',
        safeContext,
        true,
      );
    }
  } finally {
    closeLoading();
  }
}