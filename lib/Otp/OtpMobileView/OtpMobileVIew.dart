
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:groot/Otp/OtpController.dart';
import 'package:groot/Otp/VerifyOtpAPi/VerifyOtp.dart';
import 'package:groot/utility/ColorCode.dart';
import '../VerifyOtpAPi/ResendOtp.dart';

class OtpMobileView extends GetView<OtpController> {
  const OtpMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<OtpController>(
      builder: (controller) {
        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 25,
                vertical: 20,
              ),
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
                  const SizedBox(height: 25),
                  Text(
                    controller.email.isEmpty ? ' ' : controller.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    height: 100,
                    width: 100,
                    decoration: const BoxDecoration(
                      color: ColorCode.whiteColor,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mark_email_read_outlined,
                      size: 55,
                      color: ColorCode.primaryColor,
                    ),
                  ),

                  const SizedBox(height: 30),

                  const Text(
                    'OTP Verification',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Enter the 6-digit verification code',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ColorCode.whiteColor.withValues(alpha: 0.7),
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 40),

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
                                final digits = controller.otpController.text;

                                final hasDigit = index < digits.length;

                                final isFocused =
                                    controller.otpFocus.hasFocus &&
                                        index ==
                                            (digits.length < 6
                                                ? digits.length
                                                : 5);

                                return Container(
                                  width: boxWidth,
                                  height: 55,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isFocused
                                          ? ColorCode.primaryColor
                                          : Colors.white.withValues(alpha: 0.2),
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

                  const SizedBox(height: 30),

                  if (!controller.canResendOtp) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Resend OTP in ',
                          style: TextStyle(
                            color: ColorCode.whiteColor.withValues(alpha: 0.7),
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
                  ] else ...[
                    TextButton(
                      onPressed: () {
                        reSendOtp(context, controller);
                        try {
                          controller.startTimer();
                        } catch (_) {}
                      },
                      child: Text(
                        'Resend OTP',
                        style: TextStyle(
                          color: ColorCode.blue,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: controller.isLoading
                          ? null
                          : () async {
                        await otpVerifyApi(context, controller);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorCode.primaryColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: ColorCode.primaryColor,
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

                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: controller.clearOtp,
                    child: const Text(
                      'Clear OTP',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),

                  const SizedBox(height: 25),

                  Text(
                    'Please do not share your OTP with anyone.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ColorCode.whiteColor.withValues(alpha: 0.55),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}