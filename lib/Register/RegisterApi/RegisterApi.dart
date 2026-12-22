import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/CountryHelper/CountryHelper.dart';
import 'package:groot/CountryScreen/CountryController.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../APi/Api.dart';
import '../RegisterController.dart';

void _showRegisterTopError(String message) {
  final String cleanMsg =
  message.trim().isEmpty ? 'Registration failed' : message.trim();
  Get.snackbar(
    cleanMsg.toLowerCase().contains('refer')
        ? 'Invalid Referral Code'
        : 'Registration Failed',
    cleanMsg,
    snackPosition: SnackPosition.TOP,
    backgroundColor: Colors.redAccent,
    colorText: Colors.white,
    margin: const EdgeInsets.all(16),
    borderRadius: 12,
    duration: const Duration(seconds: 4),
    icon: const Icon(Icons.error_outline_rounded, color: Colors.white),
  );
  if (Get.isRegistered<CountrySelectController>()) {
    Get.find<CountrySelectController>().setReferralErrorFromMessage(cleanMsg);
  }
}

Future<void> userRegister(
    BuildContext context,
    RegisterController controller, [
      String? platform,
    ]) async {
  if (!controller.registerUser()) return;
  if (controller.isLoading) return;

  controller.isLoading = true;
  controller.update();

  try {
    final Api api = Api();

    final String firstName = controller.firstNameController.text.trim();
    final String lastName = controller.lastNameController.text.trim();
    final String email = controller.emailController.text.trim();
    final String password = controller.passwordController.text;
    final String country =
    CountryHelper.formatCountry(controller.selectedCountry.trim());
    final String referralCode =
    controller.referalcodeController.text.trim().toUpperCase();

    final String devicePlatform =
    (platform != null && platform.trim().isNotEmpty)
        ? platform.trim()
        : Utils.currentPlatform;

    // Fetch current device's FCM token directly from Firebase (Option A: device-wise)
    final String fcmToken = await NotificationService.getCurrentFcmToken();
    debugPrint('Detected platform before API: $devicePlatform');
    debugPrint('register time fcm token: $fcmToken');

    final Map<String, dynamic> body = {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'password': password,
      'country': country,
      'fcmToken': fcmToken,
      'platform': devicePlatform,
      'authProvider': 'MANUAL',
      if (referralCode.isNotEmpty) 'referralCode': referralCode,
    };

    debugPrint('Register API body: $body');

    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.register,
      '',
    );

    if (apiResponse is! Map) {
      _showRegisterTopError('Invalid response from server');
      return;
    }

    final int statusCode =
        int.tryParse('${apiResponse['statusCode'] ?? 0}') ?? 0;
    if (statusCode == 200 || statusCode == 201) {
      final GetStorage storage = GetStorage();
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String currencyCode = CountryHelper.getCurrencyCode(country);
      final String currencySymbol = CountryHelper.getCurrencySymbol(country);

      await storage.write('firstName', firstName);
      await storage.write('lastName', lastName);
      await storage.write('fullName', '$firstName $lastName'.trim());
      await storage.write('userEmail', email);
      await storage.write('avatarPath', 'assets/profile.png');
      await storage.write('country', country);
      await storage.write('currencyCode', currencyCode);
      await storage.write('currencySymbol', currencySymbol);
      if (referralCode.isNotEmpty) {
        await storage.write('referralCode', referralCode);
      }
      await storage.remove('isLoggedIn');
      await storage.remove('accessToken');
      await storage.remove('loginType');
      await storage.remove('googleName');
      await storage.remove('googlePhoto');

      await prefs.setString('savedEmail', email);
      await prefs.setString('country', country);
      await prefs.setString('currencyCode', currencyCode);
      await prefs.setString('currencySymbol', currencySymbol);

      // Save to Firestore to trigger Welcome & Referral notifications
      final dynamic data =
      apiResponse['data'] is Map ? apiResponse['data'] : apiResponse;
      final String userId =
      (data['_id'] ?? data['id'] ?? data['userId'] ?? email.toLowerCase())
          .toString();
      final String? myReferralCode =
      (data['referralCode'] ?? data['referral_code'])?.toString();

      await controller.saveNewUserToFirestore(
        uid: userId,
        myReferralCode: myReferralCode,
      );

      Get.toNamed(
        RouteInfo.otp,
        parameters: {'email': email},
        preventDuplicates: false,
      );
    } else {
      final dynamic message = apiResponse['message'] ?? 'Registration failed';
      final String msg =
      message is List ? message.join(', ') : message.toString();
      _showRegisterTopError(msg);
    }
  } on DioException catch (e) {
    final dynamic data = e.response?.data;
    final dynamic rawMsg = data is Map ? data['message'] : null;
    final String msg = rawMsg is List
        ? rawMsg.join(', ')
        : (rawMsg?.toString() ?? 'Something went wrong. Please try again.');
    _showRegisterTopError(msg);
  } catch (e, stackTrace) {
    debugPrint('Registration error: $e\n$stackTrace');
    if (context.mounted) {
      Utils.showToast('Something went wrong. Please try again.', context);
    }
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}