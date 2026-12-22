import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:groot/ForgotpasswordOtp/ForgotAPi/Resendop.dart';
import 'package:groot/ForgotpasswordOtp/ForgotPassControllerOtp.dart';
import 'package:groot/utility/ColorCode.dart';

import '../ForgotAPi/PassverifyOTP.dart';

class ForgotPassOtpMobileView
    extends GetView<ForgotPassOtpController> {
  const ForgotPassOtpMobileView({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<ForgotPassOtpController>(
      builder: (controller) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final horizontalPadding = screenWidth < 360 ? 16.0 : 25.0;
        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          body: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: 16,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 450),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Get.back(),
                          icon: Icon(
                            Icons.arrow_back_ios_new,
                            color: ColorCode.whiteColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20), Text(
                        controller.email.isEmpty
                            ? 'Verify your email'
                            : controller.email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 24),
                      Container(
                        height: 100,
                        width: 100,
                        decoration: BoxDecoration(
                          color: ColorCode.whiteColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_read_outlined,
                          size: 55,
                          color: ColorCode.primaryColor,
                        ),
                      ),
                      SizedBox(height: 28),
                       Text(
                        'OTP Verification',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Enter the 6-digit verification code',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ColorCode.whiteColor.withValues(
                            alpha: 0.7,
                          ),
                          fontSize: 15,
                        ),
                      ),

                       SizedBox(height: 36),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const spacing = 8.0;
                          final boxWidth =
                              (constraints.maxWidth - spacing * 5) / 6;

                          return SizedBox(
                            height: 55,
                            child: Stack(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: List.generate(6, (index) {
                                    final digits =
                                        controller.otpController.text;
                                    final hasDigit = index < digits.length;

                                    final focusedIndex =
                                    digits.length < 6 ? digits.length : 5;

                                    final isFocused =
                                        controller.otpFocus.hasFocus &&
                                            index == focusedIndex;

                                    return Container(
                                      width: boxWidth,
                                      height: 55,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius:
                                        BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isFocused
                                              ? ColorCode.primaryColor
                                              : Colors.white.withValues(
                                            alpha: 0.2,
                                          ),
                                          width: isFocused ? 2 : 1,
                                        ),
                                      ),
                                      child: Text(
                                        hasDigit ? digits[index] : '',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    );
                                  }),
                                ),

                                Positioned.fill(
                                  child: TextField(
                                    controller: controller.otpController,
                                    focusNode: controller.otpFocus,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    maxLength: 6,
                                    showCursor: false,
                                    style: const TextStyle(
                                      color: Colors.transparent,
                                      fontSize: 1,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(6),
                                    ],
                                    decoration: const InputDecoration(
                                      counterText: '',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      filled: false,
                                    ),
                                    onTap: () {
                                      controller.otpController.selection =
                                          TextSelection.collapsed(
                                            offset: controller
                                                .otpController.text.length,
                                          );
                                      controller.update();
                                    },
                                    onChanged: controller.onOtpChanged,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Resend OTP in ',
                            style: TextStyle(
                              color: ColorCode.whiteColor.withValues(
                                alpha: 0.7,
                              ),
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            controller.timerText,
                            style: const TextStyle(
                              color: ColorCode.primaryColor,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: controller.canResendOtp && !controller.isLoading
                            ? () async {
                          await reSendOtp(context, controller);
                          controller.onOtpResent();
                        }
                        : null,
                        child: Text(
                          'Resend OTP',
                          style: TextStyle(
                            color: controller.canResendOtp
                                ? ColorCode.blue
                                : Colors.white38,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: controller.isLoading
                              ? null
                              : () async {
                            FocusScope.of(context).unfocus();

                            if (controller.enteredOtp.length != 6) {
                              Get.snackbar(
                                'Invalid OTP',
                                'Please enter all 6 digits.',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Colors.red,
                                colorText: Colors.white,
                              );
                              return;
                            }
                            await PassotpVerifyApi(context, controller);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorCode.primaryColor,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: ColorCode.primaryColor.withValues(
                              alpha: 0.7,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: controller.isLoading
                              ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                              : const Text(
                            'Verify OTP',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      TextButton(
                        onPressed: controller.isLoading
                            ? null
                            : controller.clearOtp,
                        child: const Text(
                          'Clear OTP',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),

                      SizedBox(height: 20),

                      Text(
                        'Please do not share your OTP with anyone.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ColorCode.whiteColor.withValues(
                            alpha: 0.55,
                          ),
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
