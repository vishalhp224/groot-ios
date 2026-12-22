import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/Setting/SettingController.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<bool> PasswordresetotpVerifyApi(
    BuildContext context,
    SettingsController controller,
    ) async {
  final String otp = controller.otpController.text.trim();
  if (otp.isEmpty) {
    Utils.showToast('Please enter OTP', context);
    return false;
  }

  String email = controller.emailForOtpController.text.trim();
  if (email.isEmpty) {
    email = controller.userEmail.trim();
  }
  if (email.isEmpty) {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      email = (prefs.getString('savedEmail') ?? '').trim();
    } catch (_) {}
  }

  if (email.isEmpty) {
    if (context.mounted) {
      Utils.showToast('Registered email not found', context);
    }
    return false;
  }

  controller.isLoading = true;
  controller.update();

  try {
    final String otpType = (controller.type.toString().isNotEmpty)
        ? controller.type.toString()
        : "PASSWORD_RESET";

    final Api api = Api();

    final body = {
      "email": email,
      "otp": otp,
      "OtpType": otpType,
    };

    debugPrint('OTP verification started');
    debugPrint('Email: $email | OTP: $otp | Type: $otpType');

    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.otp,
      '',
    );

    debugPrint('OTP API Response: $apiResponse');

    if (apiResponse != null) {
      final dynamic userData = apiResponse['user'];
      final String? accessToken = apiResponse['accessToken']?.toString() ??
          apiResponse['token']?.toString() ??
          apiResponse['resetToken']?.toString();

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
      String message = 'OTP verified successfully';
      if (rawMsg is List) {
        message = rawMsg.join(', ');
      } else if (rawMsg != null) {
        message = rawMsg.toString();
      }

      if (isVerified) {
        final GetStorage storage = GetStorage();

        if (accessToken != null && accessToken.isNotEmpty) {
          await storage.write('accessToken', accessToken);
          await storage.write('resetToken', accessToken);
        }

        if (userData is Map) {
          final String userId = userData['id']?.toString() ?? '';
          final String userEmail = userData['email']?.toString() ?? email;

          await storage.write('userId', userId);
          await storage.write('userEmail', userEmail);
          await storage.write('isEmailVerified', true);
        }

        if (context.mounted) {
          Utils.showToast(message, context);
        }

        // Move to Step 3: New Password & Confirm Password
        controller.passwordStep = 3;
        controller.update();
        return true;
      } else {
        if (context.mounted) {
          Utils.showToast(message, context);
        }
        debugPrint('OTP verification failed: $message');
        return false;
      }
    } else {
      if (context.mounted) {
        Utils.showToast('No response from server', context);
      }
      debugPrint('OTP API response is null');
      return false;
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
    return false;
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}