import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../APi/Api.dart';

class CPCOntroller extends GetxController {
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  final FocusNode newPasswordFocus = FocusNode();
  final FocusNode confirmPasswordFocus = FocusNode();

  bool isNewPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  bool isLoading = false;

  String email = '';

  @override
  void onInit() {
    super.onInit();
    getEmailData();
  }

  Future<void> getEmailData() async {
    if (Get.arguments != null) {
      if (Get.arguments is Map && Get.arguments['email'] != null) {
        email = Get.arguments['email'].toString();
      } else if (Get.arguments is String) {
        email = Get.arguments.toString();
      }
    }

    if (email.isEmpty) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      email = prefs.getString('savedEmail') ??
          prefs.getString('user_email') ??
          '';
    }
    update();
  }

  void toggleNewPasswordVisibility() {
    isNewPasswordVisible = !isNewPasswordVisible;
    update();
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible = !isConfirmPasswordVisible;
    update();
  }

  void clearPasswords() {
    newPasswordController.clear();
    confirmPasswordController.clear();
    update();
  }
  Future<void> submitNewPassword(BuildContext context) async {
    final String newPassword = newPasswordController.text.trim();
    final String confirmPassword = confirmPasswordController.text.trim();

    if (newPassword.isEmpty) {
      Utils.showToast('Please enter new password', context);
      return;
    }

    if (newPassword.length < 6) {
      Utils.showToast('Password must be at least 6 characters long', context);
      return;
    }

    if (confirmPassword.isEmpty) {
      Utils.showToast('Please confirm your password', context);
      return;
    }

    if (newPassword != confirmPassword) {
      Utils.showToast('Passwords do not match', context);
      return;
    }

    if (email.isEmpty) {
      Utils.showToast('User email not found. Please try again.', context);
      return;
    }

    isLoading = true;
    update();

    try {
      final Api api = Api();

      final body = {
        "email": email,
        "newpassword": newPassword,
        "confirmPassword": confirmPassword,
      };

      debugPrint('Reset password request: $body');

      final dynamic apiResponse = await api.apiJsonRequest(
        body,
        api.Forgot,
        '',
      );

      debugPrint('Reset password response: $apiResponse');

      if (apiResponse != null) {
        final int statusCode =
            (apiResponse['statusCode'] as num?)?.toInt() ??
                (apiResponse['status'] as num?)?.toInt() ??
                0;

        final String message = apiResponse['message']?.toString() ??
            'Password updated successfully';

        if (statusCode == 200 || statusCode == 201) {
          if (context.mounted) {
            Utils.showToast(message, context);
          }

          clearPasswords();

          Get.offAllNamed(RouteInfo.login);
        } else {
          if (context.mounted) {
            Utils.showToast(message, context);
          }
        }
      } else {
        if (context.mounted) {
          Utils.showToast('No response from server', context);
        }
      }
    } catch (e, stackTrace) {
      debugPrint('[RESET PASSWORD ERROR]: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (context.mounted) {
        Utils.showToast('Something went wrong. Please try again.', context);
      }
    } finally {
      isLoading = false;
      update();
    }
  }
  @override
  void onClose() {
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    newPasswordFocus.dispose();
    confirmPasswordFocus.dispose();
    super.onClose();
  }
}