import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/Graph/GraphController.dart';
import 'package:groot/utility/ColorCode.dart';

Future<void> getAnalyticsGraphApi(
    GraphController controller, {
      BuildContext? context,
      bool showDialogLoader = false,
    }) async {
  controller.isLoadingData = true;
  try {
    (controller as dynamic).isLoading = true;
  } catch (_) {}
  controller.update();

  if (showDialogLoader) {
    Get.dialog(
      Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: ColorCode.darkNavyColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: CircularProgressIndicator(
            color: ColorCode.redColor,
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  try {
    final Api api = Api();
    final GetStorage storage = GetStorage();
    final String token = storage.read('accessToken')?.toString() ?? '';

    if (token.isEmpty) {
      debugPrint('[API ERROR] Access token not found in storage');
      return;
    }

    String backendFilter = 'ONE_MONTH';
    final period = controller.selectedPeriod.trim().toLowerCase();
    switch (period) {
      case 'yesterday':
      case 'today':
        backendFilter = 'TODAY';
        break;
      case 'week':
        backendFilter = 'WEEK';
        break;
      case 'month':
      case 'one_month':
      case '1 month':
        backendFilter = 'ONE_MONTH';
        break;
      case 'three month':
      case 'three months':
      case 'three_months':
      case '3 months':
        backendFilter = 'THREE_MONTHS';
        break;
      case 'six month':
      case 'six months':
      case 'six_months':
      case '6 months':
        backendFilter = 'SIX_MONTHS';
        break;
      case 'year':
      case 'all':
        backendFilter = 'ALL';
        break;
      default:
        backendFilter = 'ONE_MONTH';
    }

    final Map<String, dynamic> params = {
      'filter': backendFilter,
    };

    String? validCardId;
    if (controller.selectedCardId != 'OverAll' &&
        controller.selectedCardId.trim().isNotEmpty) {
      validCardId = controller.selectedCardId.trim();
    } else {
      if (controller.cards.isNotEmpty) {
        final firstCard = controller.cards.first;
        final rawId = (firstCard is Map)
            ? (firstCard['id'] ?? firstCard['cardId'] ?? firstCard['_id'])
            : (firstCard.id ?? firstCard.cardId);

        if (rawId != null &&
            rawId.toString().isNotEmpty &&
            rawId.toString() != 'OverAll') {
          validCardId = rawId.toString().trim();
        }
      }
    }

    if (validCardId != null && validCardId.isNotEmpty) {
      params['cardId'] = validCardId;
    }

    debugPrint('[API CALL] Fetching data with params: $params');

    final response = await api.apiJsonRequestGet(
      params,
      api.getGraph,
      token,
    );

    debugPrint('[API RESPONSE] API response: $response');

    bool isSuccess = false;
    if (response is Map) {
      final code = response['statusCode'] ?? response['status'];
      if (code == 200 ||
          code == '200' ||
          code == true ||
          response['success'] == true ||
          response['data'] != null) {
        isSuccess = true;
      }
    }

    if (isSuccess && response is Map) {
      controller.loadAnalyticsFromApi(Map<String, dynamic>.from(response));
    } else {
      debugPrint('[API ERROR] Server returned non-success response: $response');
    }
  } catch (e, stackTrace) {
    debugPrint('[API ERROR] Analytics API error: $e');
    debugPrintStack(stackTrace: stackTrace);
  } finally {
    if (showDialogLoader && (Get.isDialogOpen ?? false)) {
      Get.back();
    }

    controller.isLoadingData = false;
    try {
      (controller as dynamic).isLoading = false;
    } catch (_) {}
    controller.update();
  }
}