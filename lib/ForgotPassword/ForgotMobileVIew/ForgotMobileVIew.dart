
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/ForgotPassword/ForgotApi/ResendOtpForPasswordForgot.dart';
import 'package:groot/ForgotPassword/ForgotController.dart';
import 'package:groot/utility/ColorCode.dart';

class ForgotMobileView extends GetView<ForgotController> {
  const ForgotMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ForgotController>(
      builder: (controller) {
        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          appBar: CommonAppBar(
            backgroundColor: ColorCode.backgroundColor,
            title: 'Reset Password',
            centerTitle: true,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   SizedBox(height: 20),
                   Icon(
                    Icons.lock_reset_rounded,
                    size: 85,
                    color: Color(0xFF4285F4),
                  ),
                   SizedBox(height: 24),
                   Text(
                    'Reset Your Password',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: ColorCode.whiteColor,
                    ),
                  ),
                   SizedBox(height: 10),
                   Text(
                    'Enter your email and choose a new password '
                    'for your account.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Colors.grey,
                    ),
                  ),
                   SizedBox(height: 32),
                   Text(
                    'Email Address',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: ColorCode.whiteColor,
                    ),
                  ),
                   SizedBox(height: 8),
                  TextField(
                    controller: controller.emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: 'Enter email address',
                      hintStyle: const TextStyle(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.email_outlined,
                        color: Colors.white70,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 17,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: ColorCode.whiteColor,
                          width: 1.5,
                        ),
                      ),
                    ),

                  ),


                   SizedBox(height: 40),

                  SizedBox(height: 8),

                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: controller.isLoading
                          ? null
                          : () {
                        reSendOtpPasswordreset(context, controller);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4285F4),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFF4285F4),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: controller.isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Reset Password',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.grey),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF4285F4), width: 1.5),
      ),
    );
  }
}
