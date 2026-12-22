import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/ForgotpasswordOtp/ForgotPassControllerOtp.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../APi/Api.dart';

Future<void> ForgototpVerifyApi(
    BuildContext context,
    ForgotPassOtpController controller,
    ) async {
  if (controller.otpController.text.trim().isEmpty) {
    Utils.showToast('Please enter OTP', context);
    return;
  }

  controller.isLoading = true;
  controller.update();

  bool navigateToNext = false;

  try {
    String email = controller.email.trim();
    if (email.isEmpty) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      email = (prefs.getString('savedEmail') ??
          prefs.getString('user_email') ??
          '')
          .trim();
    }

    if (email.isEmpty) {
      if (context.mounted) {
        Utils.showToast('Registered email not found', context);
      }
      return;
    }

    final String otp = controller.otpController.text.trim();

    final String rawType = (controller.type.toString().isNotEmpty)
        ? controller.type.toString().trim().toUpperCase()
        : "PASSWORD_RESET";

    final String otpType = rawType.contains("EMAIL")
        ? "EMAIL_VERIFICATION"
        : "PASSWORD_RESET";

    final Api api = Api();

    final body = {
      "email": email,
      "otp": otp,
      "OtpType": otpType,
    };

    debugPrint('OTP verification started');
    debugPrint('Registered email: $email');
    debugPrint('OTP type: $otpType');

    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.otp,
      '',
    );

    debugPrint('Forgot OTP API Response: $apiResponse');

    if (apiResponse != null) {
      final dynamic userData = apiResponse['user'];
      final String? accessToken = apiResponse['accessToken']?.toString() ??
          apiResponse['token']?.toString();

      final bool isVerified =
          (userData is Map && userData['isVerified'] == true) ||
              apiResponse['isVerified'] == true ||
              apiResponse['success'] == true ||
              accessToken != null ||
              (apiResponse['statusCode'] != null &&
                  (apiResponse['statusCode'] == 200 ||
                      apiResponse['statusCode'] == 201));

      final dynamic rawMsg =
          apiResponse['message'] ?? apiResponse['details'];
      String message = 'Email verified successfully';
      if (rawMsg is List) {
        message = rawMsg.join(', ');
      } else if (rawMsg != null) {
        message = rawMsg.toString();
      }

      if (isVerified) {
        final GetStorage storage = GetStorage();

        if (accessToken != null && accessToken.isNotEmpty) {
          await storage.write('accessToken', accessToken);
        }

        if (userData is Map) {
          final String userId = userData['id']?.toString() ?? '';
          final String userEmail = userData['email']?.toString() ?? email;

          await storage.write('userId', userId);
          await storage.write('userEmail', userEmail);
          await storage.write('isEmailVerified', true);
        }

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('savedEmail', email);

        if (context.mounted) {
          Utils.showToast(message, context);
        }
        navigateToNext = true;
      } else {
        if (context.mounted) {
          Utils.showToast(message, context);
        }
        debugPrint('OTP verification failed: $message');
      }
    } else {
      if (context.mounted) {
        Utils.showToast('No response from server', context);
      }
      debugPrint('OTP API response is null');
    }
  } catch (e, stackTrace) {
    debugPrint('OTP verification error: $e');
    debugPrintStack(stackTrace: stackTrace);

    if (context.mounted) {
      Utils.showToast(
        'Something went wrong. Please try again.',
        context,
      );
    }
  } finally {
    controller.isLoading = false;
    controller.update();
  }

  if (navigateToNext) {
    debugPrint('Navigating to Login screen');
    Get.offAllNamed(RouteInfo.resetpassword);
  }
}