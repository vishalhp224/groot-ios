import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' as getx;
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import 'package:groot/Transactions/TransactionController.dart';
import 'package:groot/utility/Utils.dart';
import 'package:groot/utility/sharedPref.dart';

Future<void> deleteTransactionApi({
  required BuildContext context,
  required TransactionsController controller,
  required String transactionId,
  required String? filter,
  VoidCallback? onFailure,
}) async {
  final Api api = Api();
  final GetStorage storage = GetStorage();

  String token = sharedPref.getStringPref("token").trim();
  if (token.isEmpty) {
    token = (storage.read('accessToken') ?? storage.read('token') ?? '')
        .toString()
        .trim();
  }

  void showToastSafe(String msg, {bool? isError}) {
    final BuildContext? target = context.mounted
        ? context
        : (getx.Get.context?.mounted == true ? getx.Get.context : null);
    if (target == null) return;
    if (isError != null) {
      Utils.showToast(msg, target, isError);
    } else {
      Utils.showToast(msg, target);
    }
  }

  if (token.isEmpty) {
    onFailure?.call();
    showToastSafe('Token not found. Please log in again.', isError: true);
    return;
  }

  controller.isLoading = true;
  controller.update();

  final Map<String, dynamic> body = {
    "transactionId": transactionId,
    if (filter != null && filter.trim().isNotEmpty) "filter": filter.trim(),
  };

  final String rawBaseUrl = api.apiUrl.trim();
  final String baseUrl = rawBaseUrl.endsWith('/')
      ? rawBaseUrl.substring(0, rawBaseUrl.length - 1)
      : rawBaseUrl;
  final String endpoint = api.delTransactions.isNotEmpty
      ? api.delTransactions
      : '/user-dashboard/transaction/delete';

  final String fullUrl = endpoint.startsWith('http')
      ? endpoint
      : '$baseUrl${endpoint.startsWith('/') ? '' : '/'}$endpoint';

  debugPrint('Full Delete Transaction URL: $fullUrl');
  debugPrint('Delete Transaction Body: $body');

  try {
    final Dio dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25),
      ),
    );

    final Response res = await dio.delete(
      fullUrl,
      data: body,
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': token.startsWith('Bearer ') ? token : 'Bearer $token',
        },
      ),
    );

    debugPrint('Delete Transaction Response: ${res.data}');

    final dynamic responseData = res.data;
    final int statusCode = res.statusCode ?? 0;

    if (statusCode == 200 ||
        statusCode == 201 ||
        (responseData is Map && responseData['statusCode'] == 200)) {
      final String msg = (responseData is Map
          ? (responseData['message'] ?? responseData['messsage'])
          : null)
          ?.toString() ??
          'Transaction deleted successfully';
      showToastSafe(msg);

      if (responseData is Map && responseData['data'] is Map) {
        final Map<String, dynamic> data =
        Map<String, dynamic>.from(responseData['data']);

        // --- KEY FIX: Extract from transactionRecord ---
        final dynamic rawRecord = data['transactionRecord'] ?? data;
        final Map<String, dynamic> record =
        rawRecord is Map ? Map<String, dynamic>.from(rawRecord) : data;

        double parseAmount(dynamic val) {
          if (val == null) return 0.0;
          if (val is num) return val.toDouble();
          return double.tryParse(val.toString()) ?? 0.0;
        }

        if (record['totalCredit'] != null) {
          controller.totalCreditAmount = parseAmount(record['totalCredit']);
        }
        if (record['totalDebit'] != null) {
          controller.totalDebitAmount = parseAmount(record['totalDebit']);
        }

        try {
          if (getx.Get.isRegistered<HomeController>()) {
            final homeCtrl = getx.Get.find<HomeController>();
            if (!homeCtrl.isControllerDisposed) {
              homeCtrl.transactions.removeWhere((t) =>
              (t['_id'] ?? t['id'] ?? t['transactionId'])?.toString() ==
                  transactionId);

              if (record['availableAmount'] != null) {
                Map<String, dynamic>? targetCard;
                if (controller.cardId.isNotEmpty) {
                  targetCard = homeCtrl.findCard(controller.cardId);
                }
                if (targetCard == null && homeCtrl.balanceCards.isNotEmpty) {
                  final int activeIndex = homeCtrl.safeCurrentPage
                      .clamp(0, homeCtrl.balanceCards.length - 1);
                  targetCard = homeCtrl.balanceCards[activeIndex];
                }

                if (targetCard != null) {
                  final double newBalance =
                  parseAmount(record['availableAmount']);
                  targetCard['availableAmount'] = newBalance.toStringAsFixed(2);
                  targetCard['amount'] = newBalance;
                }
              }
              if (record['totalCredit'] != null) {
                homeCtrl.todayIncome = parseAmount(record['totalCredit']);
              }
              if (record['totalDebit'] != null) {
                homeCtrl.todayExpense = parseAmount(record['totalDebit']);
              }
              homeCtrl.update();
            }
          }
        } catch (e) {
          debugPrint('Error syncing HomeController: $e');
        }
      }

      controller.transactions.removeWhere((t) {
        final String currentId =
        (t['_id'] ?? t['id'] ?? t['transactionId'] ?? '').toString().trim();
        return currentId == transactionId;
      });

      controller.update();
    } else {
      onFailure?.call();
      final String errorMsg = (responseData is Map
          ? (responseData['message'] ?? responseData['messsage'])
          : null)
          ?.toString() ??
          'Delete failed';
      showToastSafe(errorMsg, isError: true);
    }
  } on DioException catch (dioErr) {
    onFailure?.call();
    String errorMsg = 'Failed to delete transaction';
    if (dioErr.response?.data != null && dioErr.response!.data is Map) {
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
    showToastSafe(errorMsg, isError: true);
  } catch (e, stackTrace) {
    onFailure?.call();
    debugPrint('DELETE TRANSACTION ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
    showToastSafe('Something went wrong. Please try again.', isError: true);
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}