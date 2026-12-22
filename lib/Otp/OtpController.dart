import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OtpController extends GetxController {
  final GetStorage box = GetStorage();

  final TextEditingController otpController = TextEditingController();
  final FocusNode otpFocus = FocusNode();

  String email = '';
  final String demoOtp = '123456';
  String type = "EMAIL_VERIFICATION";
  bool isLoading = false;


  Timer? timer;
  int remainingSeconds = 60;
  bool canResendOtp = false;

  String get enteredOtp => otpController.text;

  String get timerText {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void onInit() {
    super.onInit();
    getSavedEmail();
    startTimer();
  }


  Future<void> getSavedEmail() async {

    final dynamic args = Get.arguments;
    if (args is Map && args['email'] != null) {
      email = args['email'].toString().trim();
    } else if (args is String && args.isNotEmpty) {
      email = args.trim();
    }

    if (email.isEmpty) {
      email = (box.read('userEmail') ??
          box.read('savedEmail') ??
          box.read('email') ??
          '')
          .toString()
          .trim();
    }


    if (email.isEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        email = (prefs.getString('user_email') ??
            prefs.getString('savedEmail') ??
            '')
            .trim();
      } catch (_) {}
    }

    update();
  }

  void startTimer([int seconds = 60]) {
    timer?.cancel();

    remainingSeconds = seconds;
    canResendOtp = false;
    update();

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (remainingSeconds > 1) {
        remainingSeconds--;
        update();
      } else {
        remainingSeconds = 0;
        canResendOtp = true;
        t.cancel();
        update();
      }
    });
  }

  void onOtpChanged(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits != value) {
      otpController.value = TextEditingValue(
        text: digits.length > 6 ? digits.substring(0, 6) : digits,
        selection: TextSelection.collapsed(
          offset: digits.length > 6 ? 6 : digits.length,
        ),
      );
    }

    update();
  }

  void resendOtp() {
    if (!canResendOtp) return;

    otpController.clear();
    startTimer();
    otpFocus.requestFocus();

    Get.snackbar(
      'OTP Resent',
      'Demo OTP is 123456. Connect your SMS/email API for real OTP delivery.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
  }

  void verifyOtp() {
    if (enteredOtp.length != 6) {
      Get.snackbar(
        'Invalid OTP',
        'Please enter all 6 digits.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (enteredOtp != demoOtp) {
      Get.snackbar(
        'Incorrect OTP',
        'Please enter the correct OTP.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    timer?.cancel();

    Get.snackbar(
      'Success',
      'OTP verified successfully!',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
  }

  void clearOtp() {
    otpController.clear();
    otpFocus.requestFocus();
    update();
  }

  @override
  void onClose() {
    timer?.cancel();
    super.onClose();
  }}