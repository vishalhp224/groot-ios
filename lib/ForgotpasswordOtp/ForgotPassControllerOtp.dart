import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';


class ForgotPassOtpController extends GetxController {
  final GetStorage box = GetStorage();

  final TextEditingController otpController = TextEditingController();
  final FocusNode otpFocus = FocusNode();
  final TextEditingController emailController = TextEditingController();
  String email = '';
  bool isOtpVerified = false;
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  final FocusNode newPasswordFocus = FocusNode();
  final FocusNode confirmPasswordFocus = FocusNode();
  bool isNewPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  bool isLoading = false;
  String type = "PASSWORD_RESET";
  Timer? timer;
  int remainingSeconds = 60;
  bool canResendOtp = false;
  String get enteredOtp => otpController.text.trim();
  int passwordStep = 1;
  bool isOtpLoading = false;
  final TextEditingController emailForOtpController = TextEditingController();
  String get timerText {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  @override
  void onInit() {
    super.onInit();
    getSavedEmail();
    startTimer();
  }
  Future<void> getSavedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    email = prefs.getString('user_email') ?? '';
    if (email.isNotEmpty) {
      emailController.text = email;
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
  void onOtpChanged(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final limitedDigits = digits.length > 6 ? digits.substring(0, 6) : digits;

    if (limitedDigits != value) {
      otpController.value = TextEditingValue(
        text: limitedDigits,
        selection: TextSelection.collapsed(
          offset: limitedDigits.length,
        ),
      );
    }
    update();

    if (limitedDigits.length == 6) {
      otpFocus.unfocus();
    }
  }
  void clearOtp() {
    otpController.clear();
    otpFocus.requestFocus();
    update();
  }
  void onOtpResent() {
    otpController.clear();
    startTimer();
    otpFocus.requestFocus();
  }
  @override
  void onClose() {
    timer?.cancel();
    otpController.dispose();
    otpFocus.dispose();
    emailController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    newPasswordFocus.dispose();
    confirmPasswordFocus.dispose();
    super.onClose();
  }
}