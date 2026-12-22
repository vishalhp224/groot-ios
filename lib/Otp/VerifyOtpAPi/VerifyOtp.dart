import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Otp/OtpController.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../APi/Api.dart';

Future<void> otpVerifyApi(
    BuildContext context,
    OtpController controller,
    ) async {
  if (controller.otpController.text.trim().isEmpty) {
    Utils.showToast('Please enter OTP', context);
    return;
  }
  controller.isLoading = true;
  controller.update();
  bool navigateToLogin = false;
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String email = (prefs.getString('savedEmail') ?? '').trim();
    if (email.isEmpty) {
      if (context.mounted) {
        Utils.showToast('Registered email not found', context);
      }
      return;
    }
    final String otp = controller.otpController.text.trim();
    final String otpType = controller.type.toString();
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
    if (apiResponse != null) {
      final dynamic userData = apiResponse['user'];
      final bool isVerified =
          userData is Map && userData['isVerified'] == true;
      final String? accessToken = apiResponse['accessToken']?.toString();
      if (isVerified) {
        final GetStorage storage = GetStorage();
        if (accessToken != null && accessToken.isNotEmpty) {
          await storage.write('accessToken', accessToken);
        }
        final String userId = userData['id']?.toString() ?? '';
        final String userEmail = userData['email']?.toString() ?? email;
        await storage.write('userId', userId);
        await storage.write('userEmail', userEmail);
        await storage.write('isEmailVerified', true);
        await prefs.setString('savedEmail', userEmail);
        debugPrint('Email verified successfully');
        debugPrint('User ID saved: $userId');
        debugPrint('User email saved successfully');
        final String message =
            apiResponse['message']?.toString() ??
                'Email verified successfully';
        if (context.mounted) {
          Utils.showToast(message, context);
        }
        navigateToLogin = true;
      } else {
        final String message =
            apiResponse['message']?.toString() ?? 'OTP verification failed';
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
  if (navigateToLogin) {
    FocusManager.instance.primaryFocus?.unfocus();
    debugPrint('Navigating to Login screen');
    Get.offAllNamed(RouteInfo.login);
  }
}