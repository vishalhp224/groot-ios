import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/ConfiormPassword/ConfirmpasMobileVIew/ConfPassMobileVIew.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../APi/Api.dart';

Future<bool> PassotpVerifyApi(
    BuildContext context,
    dynamic controller,
    ) async {
  final String otp = (controller.otpController?.text ??
      controller.enteredOtp ??
      '')
      .toString()
      .trim();
  if (otp.isEmpty) {
    Utils.showToast('Please enter OTP', context);
    return false;
  }
  controller.isLoading = true;
  controller.update();
  bool isSuccess = false;
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String email = '';
    if (controller.emailController != null &&
        controller.emailController.text.trim().isNotEmpty) {
      email = controller.emailController.text.trim();
    } else if (controller.email != null &&
        controller.email.toString().trim().isNotEmpty) {
      email = controller.email.toString().trim();
    } else {
      email = (prefs.getString('savedEmail') ??
          prefs.getString('user_email') ??
          '')
          .trim();
    }
    if (email.isEmpty) {
      if (context.mounted) {
        Utils.showToast('Registered email not found', context);
      }
      return false;
    }
    final String otpType = (controller.type != null &&
        controller.type.toString().isNotEmpty)
        ? controller.type.toString()
        : "PASSWORD_RESET";
    final Api api = Api();
    final body = {
      "email": email,
      "otp": otp,
      "OtpType": otpType,
    };
    debugPrint('OTP verification started');
    debugPrint('Registered email: $email');
    debugPrint('OTP: $otp');
    debugPrint('OTP type: $otpType');
    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.otp,
      '',
    );
    if (apiResponse != null) {
      final int statusCode = (apiResponse['statusCode'] as num?)?.toInt() ??
          (apiResponse['status'] as num?)?.toInt() ??
          (apiResponse['error'] == null ? 200 : 0);

      final dynamic userData = apiResponse['user'];
      final bool isVerified =
          (userData is Map && userData['isVerified'] == true) ||
              statusCode == 200 ||
              statusCode == 201;
      final String? accessToken = apiResponse['accessToken']?.toString();
      if (isVerified) {
        final GetStorage storage = GetStorage();
        if (accessToken != null && accessToken.isNotEmpty) {
          await storage.write('accessToken', accessToken);
        }
        final String userId =
        userData is Map ? (userData['id']?.toString() ?? '') : '';
        final String userEmail =
        userData is Map ? (userData['email']?.toString() ?? email) : email;
        if (userId.isNotEmpty) {
          await storage.write('userId', userId);
        }
        await storage.write('userEmail', userEmail);
        await storage.write('isEmailVerified', true);
        await prefs.setString('savedEmail', userEmail);
        await prefs.setString('user_email', userEmail);

        debugPrint('Email verified successfully');
        debugPrint('User ID saved: $userId');
        debugPrint('User email saved successfully');

        final String message = apiResponse['message']?.toString() ??
            'Email verified successfully';

        if (context.mounted) {
          Utils.showToast(message, context);
        }

        isSuccess = true;

        Get.to(
              () => const CPMobileVIew(),
          arguments: {
            'email': userEmail,
          },
        );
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

  return isSuccess;
}