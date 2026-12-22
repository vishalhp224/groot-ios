import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:groot/utility/Utils.dart';
import '../CountryHelper/CountryHelper.dart';

class RegisterController extends GetxController {
  TextEditingController firstNameController = TextEditingController();
  TextEditingController lastNameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  TextEditingController referalcodeController = TextEditingController();

  bool _isDisposed = false;
  bool isPasswordVisible = false;
  bool isLoading = false;

  final List<String> countries = CountryHelper.supportedCountries;
  late String selectedCountry;

  @override
  void onInit() {
    super.onInit();
    selectedCountry = CountryHelper.getCountry();
  }

  void selectCountry(String value) {
    selectedCountry = value;
    update();
  }

  @override
  void update([List<Object>? ids, bool condition = true]) {
    if (_isDisposed) return;
    super.update(ids, condition);
  }

  void togglePasswordVisibility() {
    isPasswordVisible = !isPasswordVisible;
    update();
  }

  bool isPasswordValid(String password) {
    final regex = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$',
    );
    return regex.hasMatch(password);
  }

  bool registerUser() {
    if (firstNameController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter your first name');
      return false;
    }

    if (lastNameController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter your last name');
      return false;
    }

    if (!GetUtils.isEmail(emailController.text.trim())) {
      Get.snackbar('Error', 'Please enter a valid email address');
      return false;
    }

    if (selectedCountry.isEmpty) {
      Get.snackbar('Error', 'Please select your country');
      return false;
    }

    if (passwordController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your password');
      return false;
    }

    return true;
  }

  Future<String> getFcmToken() async {
    return await NotificationService.getCurrentFcmToken();
  }

  Future<void> saveNewUserToFirestore({
    required String uid,
    String? myReferralCode,
  }) async {
    debugPrint('--- saveNewUserToFirestore CALLED (uid: $uid) ---');

    final String fullName =
        '${firstNameController.text.trim()} ${lastNameController.text.trim()}';
    final String ownCode = (myReferralCode != null && myReferralCode.isNotEmpty)
        ? myReferralCode.trim().toUpperCase()
        : uid.substring(0, uid.length >= 6 ? 6 : uid.length).toUpperCase();
    final String enteredCode =
    referalcodeController.text.trim().toUpperCase();

    await GetStorage().write('myReferralCode', ownCode);
    NotificationService.startListeningForReferrals(ownCode);
    debugPrint(
      'Own referral code: $ownCode | Entered referral code: $enteredCode',
    );

    await NotificationService.showLocalNotification(
      title: 'Welcome to Groot! 🎉',
      body: 'Hi $fullName, thanks for joining us!',
    );

    try {
      // Save user profile metadata
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': fullName,
        'email': emailController.text.trim(),
        'country': selectedCountry,
        'platform': Utils.currentPlatform,
        'referralCode': ownCode,
        'referredBy': enteredCode,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Save FCM token device-wise under users/{uid}/devices/{deviceId}
      await NotificationService.saveUserToken(explicitUserId: uid);

      if (enteredCode.isNotEmpty) {
        await NotificationService.sendReferralNotification(
          targetReferralCode: enteredCode,
          newUserName: fullName,
        );
        debugPrint('Referral notification added to Firestore for: $enteredCode');
      }
    } catch (e) {
      debugPrint('Error saving user to Firestore: $e');
    }
  }

  void showError(String message) {
    Get.snackbar(
      'Required Field',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red,
      colorText: Colors.white,
    );
  }

  @override
  void onClose() {
    _isDisposed = true;
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    referalcodeController.dispose();
    super.onClose();
  }
}