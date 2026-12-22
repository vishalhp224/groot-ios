import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/MainScreen/Fragment/Setting/APi/Changepassword.dart';
import 'package:groot/MainScreen/Fragment/Setting/APi/ResetPasswordOtp.dart';
import 'package:groot/MainScreen/Fragment/Setting/APi/ResetPasswordVerifyOtp.dart';
import 'package:groot/MainScreen/Fragment/Setting/SettingController.dart' as prefix0;
import 'package:groot/utility/ColorCode.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsController extends GetxController {
  final GetStorage storage = GetStorage();

  String userName = '';
  String userEmail = '';
  String dob = '';

  bool isNotificationEnabled = true;
  bool isSecondaryNotificationEnabled = false;
  String type = "PASSWORD_RESET";
  bool isLoading = false;

  int maxCardLimit = 15;
  double cardPriceLimit = 500000.0;

  final TextEditingController editNameController = TextEditingController();

  String email = '';
  final TextEditingController emailController = TextEditingController();
  int passwordStep = 1;

  bool isOtpLoading = false;
  String sentOtpCode = '';

  final TextEditingController emailForOtpController = TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool isNewPasswordVisible = false;
  bool isConfirmPasswordVisible = false;

  @override
  void onInit() {
    super.onInit();
    loadUserProfile();
    _loadNotificationSetting();
    loadCardSettings();
  }

  @override
  void onClose() {
    editNameController.dispose();
    emailForOtpController.dispose();
    otpController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }



  void loadUserProfile() {
    final String firstName = storage.read('firstName')?.toString() ?? '';
    final String lastName = storage.read('lastName')?.toString() ?? '';

    String storedName =
        storage.read('fullName')?.toString() ??
        storage.read('userName')?.toString() ??
        storage.read('googleName')?.toString() ??
        '';

    if (storedName.trim().isEmpty &&
        (firstName.isNotEmpty || lastName.isNotEmpty)) {
      storedName = '$firstName $lastName'.trim();
    }
    userName = storedName.isNotEmpty ? storedName : 'Groot User';

    userEmail =
        storage.read('userEmail')?.toString() ??
        storage.read('email')?.toString() ??
        storage.read('googleEmail')?.toString() ??
        'user@example.com';

    dob =
        storage.read('dob')?.toString() ??
        storage.read('userDob')?.toString() ??
        '';

    update();
  }

  Future<void> _loadNotificationSetting() async {
    final prefs = await SharedPreferences.getInstance();
    isNotificationEnabled = prefs.getBool('notifications_enabled') ?? true;
    update();
  }
  void loadCardSettings() {
    maxCardLimit = storage.read('maxCardLimit') ?? 5;
    final dynamic storedPrice = storage.read('cardPriceLimit');
    if (storedPrice != null) {
      cardPriceLimit = (storedPrice is num)
          ? storedPrice.toDouble()
          : (double.tryParse(storedPrice.toString()) ?? 50000.0);
    } else {
      cardPriceLimit = 50000.0;
    }
    update();
  }

  void setMaxCardLimit(String val) {
    final int? limit = int.tryParse(val.trim());
    if (limit == null || limit <= 0) {
      Get.snackbar(
        'Invalid Input',
        'Please enter a valid card limit (greater than 0).',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
        colorText: Colors.white,
      );
      return;
    }

    maxCardLimit = limit;
    storage.write('maxCardLimit', limit);
    update();
    Get.back();

    Get.snackbar(
      'Success',
      'Max card create limit set to $limit cards',
      snackPosition: SnackPosition.TOP,
      backgroundColor: ColorCode.primaryColor.withValues(alpha: 0.9),
      colorText: Colors.white,
    );
  }

  void openMaxCardLimitDialog(BuildContext context) {
    final TextEditingController limitController = TextEditingController(
      text: maxCardLimit.toString(),
    );

    Get.dialog(
      Dialog(
        backgroundColor: ColorCode.whiteColor,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: ColorCode.darkGreyColor,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(
              color: ColorCode.circleButtonBackground,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Max Card Create Limit',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  GestureDetector(
                    onTap: () => Get.back(),
                    child: const Icon(Icons.close, color: ColorCode.whiteColor),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                'Enter the maximum number of cards  can create:',
                style: TextStyle(
                  color: ColorCode.whiteColor,
                  fontSize: 12.sp,
                ),
              ),
              SizedBox(height: 18.h),
              Container(
                decoration: BoxDecoration(
                  color: ColorCode.circleButtonBackground,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: TextField(
                  controller: limitController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'ex. 10',
                    hintStyle: TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                  ),
                ),
              ),
              SizedBox(height: 22.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Get.back();
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: ColorCode.dividerColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        setMaxCardLimit(limitController.text);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorCode.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                      ),
                      child: Text(
                        'Save',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get userCurrency {
    final dynamic symbol =
        storage.read('currencySymbol') ??
        storage.read('currency') ??
        storage.read('currencyCode') ??
        storage.read('userCurrencySymbol') ??
        storage.read('selectedCurrency') ??
        '₹';
    return symbol.toString().trim();
  }

  void openEditNameDialog(BuildContext context) {
    editNameController.text = userName;

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: ColorCode.backgroundColor,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(
              color: ColorCode.circleButtonBackground,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Edit User Name',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                'Enter your updated display name below:',
                style: TextStyle(color: Colors.white54, fontSize: 12.sp),
              ),
              SizedBox(height: 18.h),
              Container(
                decoration: BoxDecoration(
                  color: ColorCode.circleButtonBackground,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: TextField(
                  controller: editNameController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Enter user name',
                    hintStyle: TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                  ),
                ),
              ),
              SizedBox(height: 22.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: ColorCode.dividerColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: saveUserName,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorCode.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                      ),
                      child: Text(
                        'Save',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void saveUserName() {
    final String newName = editNameController.text.trim();
    if (newName.isEmpty) {
      Get.snackbar(
        'Error',
        'Name cannot be empty',
        snackPosition: SnackPosition.TOP,
        colorText: Colors.white,
      );
      return;
    }

    userName = newName;
    storage.write('fullName', newName);
    storage.write('userName', newName);

    try {
      final dynamic homeCtrl = Get.find(tag: null);
      if (homeCtrl != null &&
          homeCtrl.runtimeType.toString() == 'HomeController') {
        homeCtrl.userName = newName;
        homeCtrl.update();
      }
    } catch (_) {}

    update();
    Get.back();
    Get.snackbar(
      'Success',
      'User name updated successfully',
      snackPosition: SnackPosition.TOP,
      backgroundColor: ColorCode.primaryColor.withValues(alpha: 0.9),
      colorText: Colors.white,
    );
  }

  Future<void> pickDateOfBirth(BuildContext context) async {
    final DateTime initial = DateTime(2000, 1, 1);
    final DateTime now = DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1940),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: ColorCode.primaryColor,
              onPrimary: Colors.white,
              surface: ColorCode.circleButtonBackground,
              onSurface: Colors.white,
            ), dialogTheme: DialogThemeData(backgroundColor: ColorCode.backgroundColor),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      const List<String> months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final String formattedDate =
          "${picked.day.toString().padLeft(2, '0')} ${months[picked.month - 1]} ${picked.year}";

      dob = formattedDate;
      storage.write('dob', formattedDate);
      storage.write('userDob', formattedDate);
      update();

      Get.snackbar(
        'Success',
        'Date of birth updated to $formattedDate',
        snackPosition: SnackPosition.TOP,
        backgroundColor: ColorCode.primaryColor.withValues(alpha: 0.9),
        colorText: Colors.white,
      );
    }
  }

  void openChangePasswordDialog(BuildContext context) {
    passwordStep = 1;
    isOtpLoading = false;
    sentOtpCode = '';
    emailForOtpController.text = userEmail.isNotEmpty ? userEmail : '';
    otpController.clear();
    newPasswordController.clear();
    confirmPasswordController.clear();
    isNewPasswordVisible = false;
    isConfirmPasswordVisible = false;

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return Container(
              padding: EdgeInsets.all(22.w),
              decoration: BoxDecoration(
                color: ColorCode.backgroundColor,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: ColorCode.circleButtonBackground,
                  width: 1.5,
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          passwordStep == 1
                              ? 'Change Password'
                              : passwordStep == 2
                              ? 'Verify OTP'
                              : 'New Password',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: ColorCode.circleButtonBackground,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            'Step $passwordStep of 3',
                            style: TextStyle(
                              color: ColorCode.primaryColor,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      passwordStep == 1
                          ? 'Enter your registered email address to receive an OTP code.'
                          : passwordStep == 2
                          ? 'Enter the 4-digit code sent to ${emailForOtpController.text.trim()}.'
                          : 'Create a new secure password of at least 6 characters.',
                      style: TextStyle(color: Colors.white54, fontSize: 12.sp),
                    ),
                    SizedBox(height: 20.h),

                    if (passwordStep == 1) ...[
                      Container(
                        decoration: BoxDecoration(
                          color: ColorCode.circleButtonBackground,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        child: TextField(
                          controller: emailForOtpController,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            icon: Icon(
                              Icons.email_outlined,
                              color: Colors.white60,
                            ),
                            hintText: 'Enter your email',
                            hintStyle: TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      SizedBox(height: 22.h),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Get.back(),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: ColorCode.dividerColor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 13.h),
                              ),
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14.sp,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isOtpLoading
                                  ? null
                                  : () => handleSendOtp(setDialogState),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ColorCode.primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 13.h),
                              ),
                              child: isOtpLoading
                                  ? SizedBox(
                                      width: 20.w,
                                      height: 20.w,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Send OTP',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (passwordStep == 2) ...[
                      Container(
                        decoration: BoxDecoration(
                          color: ColorCode.circleButtonBackground,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        child: TextField(
                          controller: otpController,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 6,
                          ),
                          decoration: const InputDecoration(
                            counterText: '',
                            hintText: '• • • •',
                            hintStyle: TextStyle(
                              color: Colors.white38,
                              letterSpacing: 6,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Center(
                        child: TextButton(
                          onPressed: isOtpLoading
                              ? null
                              : () => handleSendOtp(setDialogState),
                          child: Text(
                            'Resend OTP Code',
                            style: TextStyle(
                              color: ColorCode.primaryColor,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setDialogState(() => passwordStep = 1);
                              },
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: ColorCode.dividerColor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 13.h),
                              ),
                              child: Text(
                                'Back',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14.sp,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isOtpLoading
                                  ? null
                                  : () => handleVerifyOtp(setDialogState),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ColorCode.primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 13.h),
                              ),
                              child: isOtpLoading
                                  ? SizedBox(
                                      width: 20.w,
                                      height: 20.w,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Verify OTP',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (passwordStep == 3) ...[
                      Container(
                        decoration: BoxDecoration(
                          color: ColorCode.circleButtonBackground,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        child: TextField(
                          controller: newPasswordController,
                          obscureText: !isNewPasswordVisible,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'New Password',
                            hintStyle: const TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                            suffixIcon: IconButton(
                              icon: Icon(
                                isNewPasswordVisible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: Colors.white60,
                                size: 20.sp,
                              ),
                              onPressed: () => setDialogState(
                                () => isNewPasswordVisible =
                                    !isNewPasswordVisible,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Container(
                        decoration: BoxDecoration(
                          color: ColorCode.circleButtonBackground,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        child: TextField(
                          controller: confirmPasswordController,
                          obscureText: !isConfirmPasswordVisible,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Confirm New Password',
                            hintStyle: const TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                            suffixIcon: IconButton(
                              icon: Icon(
                                isConfirmPasswordVisible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: Colors.white60,
                                size: 20.sp,
                              ),
                              onPressed: () => setDialogState(
                                () => isConfirmPasswordVisible =
                                    !isConfirmPasswordVisible,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 22.h),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Get.back(),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: ColorCode.dividerColor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 13.h),
                              ),
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14.sp,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isOtpLoading
                                  ? null
                                  : () => handleUpdatePassword(setDialogState),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ColorCode.primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 13.h),
                              ),
                              child: isOtpLoading
                                  ? SizedBox(
                                      width: 20.w,
                                      height: 20.w,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Change Password',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> handleSendOtp(StateSetter setDialogState) async {
    final String enteredEmail = emailForOtpController.text.toString().trim();
    if (enteredEmail.isEmpty || !enteredEmail.contains('@')) {
      Get.snackbar(
        'Error',
        'Please enter a valid email address',
        snackPosition: SnackPosition.TOP,
        colorText: Colors.white,
      );
      return;
    }

    email = enteredEmail;
    userEmail = enteredEmail;
    emailController.text = enteredEmail;

    setDialogState(() => isOtpLoading = true);

    try {
      final BuildContext safeContext = Get.overlayContext ?? Get.context!;
      await ResendOtpForpassreset(safeContext, this as prefix0.SettingsController);

      setDialogState(() {
        isOtpLoading = false;
        passwordStep = 2;
      });

      Get.snackbar(
        'OTP Sent',
        'A verification code has been sent to $enteredEmail',
        snackPosition: SnackPosition.TOP,
        backgroundColor: ColorCode.primaryColor.withValues(alpha: 0.9),
        colorText: Colors.white,
      );
    } catch (e) {
      debugPrint('[RESEND OTP ERROR]: $e');
      setDialogState(() => isOtpLoading = false);
      Get.snackbar(
        'Error',
        'Failed to send OTP. Please try again.',
        snackPosition: SnackPosition.TOP,
        colorText: Colors.white,
      );
    }
  }

  Future<void> handleVerifyOtp(StateSetter setDialogState) async {
    final BuildContext safeContext = Get.overlayContext ?? Get.context!;

    setDialogState(() => isOtpLoading = true);

    final bool success = await PasswordresetotpVerifyApi(safeContext, this as prefix0.SettingsController);

    setDialogState(() {
      isOtpLoading = false;
      if (success) {
        passwordStep = 3;
      }
    });
  }

  Future<void> handleUpdatePassword(StateSetter setDialogState) async {
    final String newPass = newPasswordController.text.trim();
    final String confirmPass = confirmPasswordController.text.trim();

    if (newPass.length < 6) {
      Get.snackbar(
        'Error',
        'Password must be at least 6 characters long',
        snackPosition: SnackPosition.TOP,
        colorText: Colors.white,
      );
      return;
    }

    if (newPass != confirmPass) {
      Get.snackbar(
        'Error',
        'New password and confirm password do not match',
        snackPosition: SnackPosition.TOP,
        colorText: Colors.white,
      );
      return;
    }

    final String enteredEmail = emailForOtpController.text.trim();
    emailController.text = enteredEmail;
    email = enteredEmail;

    setDialogState(() => isOtpLoading = true);

    try {
      final BuildContext safeContext = Get.overlayContext ?? Get.context!;
      await Changepassword(safeContext, this as prefix0.SettingsController);

      setDialogState(() => isOtpLoading = false);

      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
    } catch (e) {
      debugPrint('[FORGOT PASS ERROR]: $e');
      setDialogState(() => isOtpLoading = false);
      Get.snackbar(
        'Error',
        'Failed to update password. Please try again.',
        snackPosition: SnackPosition.TOP,
        colorText: Colors.white,
      );
    }
  }

  Future<void> toggleNotification(bool value) async {
    isNotificationEnabled = value;
    update();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);

    if (value) {
      String? token = prefs.getString('fcm_token');
      if (token == null || token.isEmpty) {
        await FirebaseMessaging.instance.requestPermission();
        token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) {
          await prefs.setString('fcm_token', token);
        }
      }
    } else {
    }
  }  void toggleSecondaryNotification(bool value) {
    isSecondaryNotificationEnabled = value;
    storage.write('isSecondaryNotificationEnabled', value);
    update();
  }
}
