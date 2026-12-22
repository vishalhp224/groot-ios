import 'package:flutter/cupertino.dart';
import 'package:groot/Otp/OtpController.dart';
import 'package:groot/utility/Utils.dart';
import '../../APi/Api.dart';

Future<void> reSendOtp(BuildContext context, OtpController controller) async {
  controller.isLoading = true;
  controller.update();
  try {
    Api api = Api();
    var body = {"email": controller.email.toString(),
    "OtpType" : controller.type.toString()
    };
    dynamic apiResponse = await api.apiJsonRequest(body, api.resendotp, '');
    print('Resend OTP Response: $apiResponse');
    if (apiResponse != null) {
      String message =
          apiResponse['message'] ??
          apiResponse['details'] ??
          'OTP sent successfully';
      Utils.showToast(message, context);
    } else {
      Utils.showToast('Unable to resend OTP', context);
    }
  } catch (e) {
    print('Resend OTP Error: $e');
    Utils.showToast('Something went wrong', context);
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}
