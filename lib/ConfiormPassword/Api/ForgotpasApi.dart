import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/ForgotpasswordOtp/ForgotPassControllerOtp.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import '../../APi/Api.dart';

Future<void> forgotpass(
    BuildContext context,
    ForgotPassOtpController controller,
    ) async {
  debugPrint('1. Forgot API function started');

  final String email = controller.emailController.text.trim().isNotEmpty
      ? controller.emailController.text.trim()
      : controller.email.trim();

  debugPrint('Retrieved email: $email');

  if (email.isEmpty) {
    debugPrint('ERROR: Email field is empty');
    Utils.showToast('Please enter your email address', context);
    return;
  }

  if (controller.newPasswordController.text.isEmpty ||
      controller.confirmPasswordController.text.isEmpty) {
    Utils.showToast('Please enter both passwords', context);
    return;
  }

  if (controller.newPasswordController.text !=
      controller.confirmPasswordController.text) {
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
      "newpassword": controller.newPasswordController.text.trim(),
      "confirmPassword": controller.confirmPasswordController.text.trim(),
    };

    debugPrint('2. Request email: $email');
    debugPrint('3. API endpoint: ${api.Forgot}');

    dynamic apiResponse = await api.apiJsonRequest(body, api.Forgot, '');

    if (apiResponse != null) {
      final int statusCode = (apiResponse['statusCode'] as num?)?.toInt() ?? 0;
      debugPrint('4. Status code: $statusCode');

      if (statusCode == 200 || statusCode == 201) {
        final String message = apiResponse['message']?.toString() ??
            'Password updated successfully';

        if (context.mounted) {
          Utils.showToast(message, context);
        }
        debugPrint('Password updated successfully');
        navigateToLogin = true;
      } else {
        final String message =
            apiResponse['message']?.toString() ?? 'Password update failed';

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
    Get.offAllNamed(RouteInfo.login);
  }
}