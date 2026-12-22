import 'package:flutter/cupertino.dart';
import 'package:groot/ForgotpasswordOtp/ForgotPassControllerOtp.dart';
import 'package:groot/utility/Utils.dart';
import '../../APi/Api.dart';

Future<void> reSendOtp(
    BuildContext context,
    ForgotPassOtpController controller,
    ) async {
  controller.isLoading = true;
  controller.update();
  try {
    Api api = Api();
    var body = {
      "email": controller.email.toString(),
      "OtpType": controller.type.toString(),
    };
    dynamic apiResponse = await api.apiJsonRequest(body, api.resendotp, '');
    debugPrint('Resend OTP Response: $apiResponse');
    if (apiResponse != null) {
      String message =
          apiResponse['message'] ??
              apiResponse['details'] ??
              'OTP sent successfully';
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