import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ForgotpasswordOtp/ForgotAPi/ForgotPassword.dart';
import '../ForgotpasswordOtp/ForgotAPi/PassverifyOTP.dart';
import 'ForgotApi/ResendOtpForPasswordForgot.dart';

class ForgotController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    emailController.text = Get.parameters['email'] ?? '';
  }

  final emailController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  String email = '';
  bool isLoading = false;
  bool isNewPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  String otpType = 'PASSWORD_RESET';
  final TextEditingController otpController = TextEditingController();
  final FocusNode otpFocus = FocusNode();

  String get enteredOtp => otpController.text.trim();
  String type = "PASSWORD_RESET";

  bool validateForgotPassword(BuildContext context) {
    String email = emailController.text.trim();
    String newPassword = newPasswordController.text;
    String confirmPassword = confirmPasswordController.text;

    if (email.isEmpty) {
      Get.snackbar('Validation', 'Please enter your email');
      return false;
    }

    if (!GetUtils.isEmail(email)) {
      Get.snackbar('Validation', 'Please enter a valid email');
      return false;
    }

    if (newPassword.isEmpty) {
      Get.snackbar('Validation', 'Please enter your new password');
      return false;
    }

    if (newPassword.length < 8) {
      Get.snackbar('Validation', 'Password must be at least 8 characters');
      return false;
    }

    if (confirmPassword.isEmpty) {
      Get.snackbar('Validation', 'Please confirm your password');
      return false;
    }

    if (newPassword != confirmPassword) {
      Get.snackbar('Validation', 'Passwords do not match');
      return false;
    }

    return true;
  }

  void toggleNewPasswordVisibility() {
    isNewPasswordVisible = !isNewPasswordVisible;
    update();
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible = !isConfirmPasswordVisible;
    update();
  }

  @override
  void onClose() {
    emailController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }

  Future<void> loadSavedEmail() async {
    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    emailController.text = prefs.getString('savedEmail') ?? '';

    update();
  }


  Timer? timer;
  int remainingSeconds = 60;
  bool canResendOtp = false;
  String get timerText {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
  void startTimer() {
    timer?.cancel();
    remainingSeconds = 60;
    canResendOtp = false;
    update();
    timer = Timer.periodic(const Duration(seconds: 1), (activeTimer) {
      if (remainingSeconds > 0) {
        remainingSeconds--;
      }
      if (remainingSeconds == 0) {
        canResendOtp = true;
        activeTimer.cancel();
        timer = null;
      }
      update();
    });
  }

  int passwordStep = 1;
  bool isOtpLoading = false;



  final TextEditingController emailForOtpController = TextEditingController();

  Future<void> handleSendOtp([StateSetter? setDialogState]) async {
    final String enteredEmail = emailForOtpController.text.trim().isNotEmpty
        ? emailForOtpController.text.trim()
        : emailController.text.trim();

    if (enteredEmail.isEmpty || !enteredEmail.contains('@')) {
      Get.snackbar(
        'Error',
        'Please enter a valid email address',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    email = enteredEmail;
    emailController.text = enteredEmail;

    _setLoading(true, setDialogState);

    try {
      final BuildContext safeContext = Get.overlayContext ?? Get.context!;

      final bool success = await reSendOtpPasswordreset(safeContext, this);

      if (success) {
        startTimer();
        passwordStep = 2;

        Get.snackbar(
          'OTP Sent',
          'A verification code has been sent to $enteredEmail',
          snackPosition: SnackPosition.TOP,
          backgroundColor: ColorCode.primaryColor.withValues(alpha: 0.9),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      debugPrint('[RESEND OTP ERROR]: $e');
      Get.snackbar(
        'Error',
        'Failed to send OTP. Please try again.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      _setLoading(false, setDialogState);
    }
  }


  Future<void> handleVerifyOtp([StateSetter? setDialogState]) async {
    if (enteredOtp.length != 6) {
      Get.snackbar(
        'Invalid OTP',
        'Please enter all 6 digits.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    final BuildContext safeContext = Get.overlayContext ?? Get.context!;
    _setLoading(true, setDialogState);

    try {
      final bool success = await PassotpVerifyApi(safeContext, this);
      if (success) {
        passwordStep = 3;
      }
    } catch (e) {
      debugPrint('[VERIFY OTP ERROR]: $e');
    } finally {
      _setLoading(false, setDialogState);
    }
  }

  Future<void> handleUpdatePassword([StateSetter? setDialogState]) async {
    final String newPass = newPasswordController.text.trim();
    final String confirmPass = confirmPasswordController.text.trim();

    if (newPass.length < 6) {
      Get.snackbar(
        'Error',
        'Password must be at least 6 characters long',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (newPass != confirmPass) {
      Get.snackbar(
        'Error',
        'New password and confirm password do not match',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    final String enteredEmail = emailForOtpController.text.trim().isNotEmpty
        ? emailForOtpController.text.trim()
        : email.trim();
    emailController.text = enteredEmail;
    email = enteredEmail;

    _setLoading(true, setDialogState);

    try {
      final BuildContext safeContext = Get.overlayContext ?? Get.context!;

      await forgotpass(safeContext, this);

      _setLoading(false, setDialogState);

      if (Get.isDialogOpen ?? false) {
        Get.back();
      } else {
        Get.offAllNamed(RouteInfo.login);
      }
    } catch (e) {
      debugPrint('[FORGOT PASS ERROR]: $e');
      _setLoading(false, setDialogState);
      Get.snackbar(
        'Error',
        'Failed to update password. Please try again.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _setLoading(bool value, [StateSetter? setDialogState]) {
    isOtpLoading = value;
    isLoading = value;
    if (setDialogState != null) {
      setDialogState(() {});
    }
    update();
  }

}
