import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/Setting/SettingController.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';

Future<void> Changepassword(
    BuildContext context,
    SettingsController controller,
    ) async {
  debugPrint('1. Forgot API function started');

  String email = controller.emailController.text.trim();
  if (email.isEmpty) {
    email = controller.emailForOtpController.text.trim();
  }
  if (email.isEmpty) {
    email = controller.email.trim();
  }
  if (email.isEmpty) {
    email = controller.userEmail.trim();
  }

  debugPrint('Retrieved email: $email');

  if (email.isEmpty) {
    debugPrint('ERROR: Email field is empty');
    Utils.showToast('Please enter your email address', context);
    return;
  }

  final String newPass = controller.newPasswordController.text.trim();
  final String confirmPass = controller.confirmPasswordController.text.trim();

  if (newPass.isEmpty || confirmPass.isEmpty) {
    Utils.showToast('Please enter both passwords', context);
    return;
  }

  if (newPass != confirmPass) {
    Utils.showToast('Passwords do not match', context);
    return;
  }

  controller.isLoading = true;
  controller.update();

  bool navigateToLogin = false;

  try {
    Api api = Api();

    var body = {
      "email": email,
      "newpassword": newPass,
      "confirmPassword": confirmPass,
    };
    debugPrint('2. Request email: $email');
    debugPrint('3. API endpoint: ${api.Forgot}');
    dynamic apiResponse = await api.apiJsonRequest(body, api.Forgot, '');
    if (apiResponse != null) {
      final int statusCode = (apiResponse['statusCode'] as num?)?.toInt() ??
          (apiResponse['status'] as num?)?.toInt() ??
          (apiResponse['error'] == null ? 200 : 0);
      debugPrint('4. Status code: $statusCode');
      final dynamic rawMsg =
          apiResponse['message'] ?? apiResponse['details'];
      String message = 'Password updated successfully';
      if (rawMsg is List) {
        message = rawMsg.join(', ');
      } else if (rawMsg != null) {
        message = rawMsg.toString();
      }

      if (statusCode == 200 || statusCode == 201) {
        if (context.mounted) {
          Utils.showToast(message, context);
        }
        debugPrint('Password updated successfully');
        navigateToLogin = true;
      } else {
        if (context.mounted) {
          Utils.showToast(message, context);
        }
        debugPrint('Forgot Password failed: $message');
      }
    } else {
      debugPrint('ERROR: API response is null');
      if (context.mounted) {
        Utils.showToast('No response from server', context);
      }
    }
  } catch (e, stackTrace) {
    debugPrint('FORGOT API ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
    if (context.mounted) {
      Utils.showToast('Something went wrong. Please try again.', context);
    }
  } finally {
    controller.isLoading = false;
    controller.update();
    debugPrint('5. Forgot API function finished');
  }

  if (navigateToLogin) {
    if (Get.isDialogOpen ?? false) {
      Get.back();
    }
    try {
      Get.offAllNamed(RouteInfo.login);
    } catch (_) {}
  }
}