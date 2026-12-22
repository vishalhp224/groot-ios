import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/MyearnedMooney/MyeaarnMoneyController.dart';
import 'package:groot/Model/ReferralModel.dart';

Future<void> getReferralUsers(MyEarnMoneyController controller) async {
  debugPrint('Calling Get Referral Users api');

  try {
    controller.isLoadingData = true;
    controller.errorMessage = '';
    controller.update();

    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
    final String token = await api.getSavedAccessToken();

    if (token.isEmpty) {
      controller.errorMessage = 'accessToken not found';
      return;
    }

    final dynamic response = await api.apiJsonRequestGet(
      <String, dynamic>{},
      api.getreferraldetails,
      token,
    );

    if (response is! Map) return;

    final model = ReferralResponseModel.fromJson(
      Map<String, dynamic>.from(response),
    );

    if ((model.statusCode != 200 && model.statusCode != 201) ||
        model.data == null) {
      controller.errorMessage = model.message;
      return;
    }

    final data = model.data!;
    controller.referralResponse = model;
    controller.totalReferred = data.totalReferred;
    controller.totalReferredUsers = data.totalReferred;
    controller.myRewardPoints = data.myRewardPoints;
    controller.totalBalance = data.myRewardPoints;
    controller.referredUsers = data.referredUsers;
    controller.completedReferredUsers = data.referredUsers
        .where((u) => u.status.toUpperCase() == 'COMPLETED')
        .length;
  } catch (e, stackTrace) {
    debugPrint('GET REFERRAL API ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
    controller.errorMessage = e.toString();
  } finally {
    controller.isLoadingData = false;
    controller.update();
  }
}