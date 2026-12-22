import 'package:flutter/cupertino.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/Setting/SettingController.dart';
import 'package:groot/utility/Utils.dart';

Future<void> ResendOtpForpassreset(
    BuildContext context,
    SettingsController controller,
    ) async {
  controller.isLoading = true;
  controller.update();
  try {
    Api api = Api();

    var body = {
      "email": controller.emailForOtpController.text.trim(),
      "OtpType": (controller.type.toString().isNotEmpty)
          ? controller.type.toString()
          : "PASSWORD_RESET",
    };

    dynamic apiResponse = await api.apiJsonRequest(body, api.resendotp, '');
    debugPrint('Resend OTP Response: $apiResponse');

    if (apiResponse != null) {
      final dynamic rawMsg =
          apiResponse['message'] ?? apiResponse['details'];
      String message = 'OTP sent successfully';

      if (rawMsg is List) {
        message = rawMsg.join(', ');
      } else if (rawMsg != null) {
        message = rawMsg.toString();
      }

      if (context.mounted) {
        Utils.showToast(message, context);
      }
    } else {
      if (context.mounted) {
        Utils.showToast('Unable to resend OTP', context);
      }
    }
  } catch (e) {
    debugPrint('Resend OTP Error: $e');
    if (context.mounted) {
      Utils.showToast('Something went wrong', context);
    }
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}