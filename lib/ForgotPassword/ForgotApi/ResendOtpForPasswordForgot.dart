import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../APi/Api.dart';

Future<bool> reSendOtpPasswordreset(
    BuildContext context,
    dynamic controller,
    ) async {
  final String email = controller.emailController.text.trim().isNotEmpty
      ? controller.emailController.text.trim()
      : (controller.email?.toString().trim() ?? '');

  if (email.isEmpty) {
    Utils.showToast('Email is required', context);
    return false;
  }

  controller.isLoading = true;
  controller.update();

  bool isSuccess = false;

  try {
    Api api = Api();

    var body = {
      "email": email,
      "OtpType": (controller.type?.toString().isNotEmpty ?? false)
          ? controller.type.toString()
          : "PASSWORD_RESET",
    };

    dynamic apiResponse = await api.apiJsonRequest(body, api.resendotp, '');
    debugPrint('Resend OTP Response: $apiResponse');

    if (apiResponse != null) {
      final int statusCode = (apiResponse['statusCode'] as num?)?.toInt() ??
          (apiResponse['status'] as num?)?.toInt() ??
          (apiResponse['error'] == null ? 200 : 0);

      final dynamic rawMsg =
          apiResponse['message'] ?? apiResponse['details'];
      String message = 'OTP sent successfully';
      if (rawMsg is List) {
        message = rawMsg.join(', ');
      } else if (rawMsg != null) {
        message = rawMsg.toString();
      }

      if (statusCode == 200 || statusCode == 201) {
        if (context.mounted) {
          Utils.showToast(message, context);
        }
        isSuccess = true;

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_email', email);
        await prefs.setString('savedEmail', email);

        Get.toNamed(
          RouteInfo.resetpassword,
          arguments: {
            'email': email,
            'type': (controller.type?.toString().isNotEmpty ?? false)
                ? controller.type.toString()
                : "PASSWORD_RESET",
          },
        );
      } else {
        if (context.mounted) {
          Utils.showToast(message, context);
        }
        isSuccess = false;
      }
    } else {
      if (context.mounted) {
        Utils.showToast('Unable to resend OTP', context);
      }
      isSuccess = false;
    }
  } catch (e) {
    debugPrint('Resend OTP Error: $e');
    if (context.mounted) {
      Utils.showToast('Something went wrong', context);
    }
    isSuccess = false;
  } finally {
    controller.isLoading = false;
    controller.update();
  }

  return isSuccess;
}