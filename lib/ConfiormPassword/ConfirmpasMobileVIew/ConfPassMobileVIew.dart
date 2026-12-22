
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/ConfiormPassword/CpController.dart';
import 'package:groot/utility/ColorCode.dart';

typedef CPMobileVIew = CPMobileView;

class CPMobileView extends StatelessWidget {
  const CPMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<CPCOntroller>(
      init: Get.isRegistered<CPCOntroller>()
          ? Get.find<CPCOntroller>()
          : Get.put(CPCOntroller()),
      builder: (controller) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final horizontalPadding = screenWidth < 360 ? 18.0 : 24.0;

        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leadingWidth: 64,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: Center(
                child: InkWell(
                  onTap: () => Get.back(),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ),
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusScope.of(context).unfocus(),
            child: SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 12,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                         SizedBox(height: 12),

                        _buildHeroBadge(),

                         SizedBox(height: 28),
                         Text(
                          'Create New Password',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'Your new password must be at least 6 characters long and different from previous passwords.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 36),
                        _buildPasswordField(
                          label: 'New Password',
                          hintText: 'Enter your new password',
                          controller: controller.newPasswordController,
                          focusNode: controller.newPasswordFocus,
                          isVisible: controller.isNewPasswordVisible,
                          onToggleVisibility:
                          controller.toggleNewPasswordVisibility,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) {
                            FocusScope.of(context)
                                .requestFocus(controller.confirmPasswordFocus);
                          },
                        ),
                       SizedBox(height: 20),
                          _buildPasswordField(
                          label: 'Confirm Password',
                          hintText: 'Re-enter your new password',
                          controller: controller.confirmPasswordController,
                          focusNode: controller.confirmPasswordFocus,
                          isVisible: controller.isConfirmPasswordVisible,
                          onToggleVisibility:
                          controller.toggleConfirmPasswordVisibility,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) async {
                            FocusScope.of(context).unfocus();
                            await controller.submitNewPassword(context);
                          },
                        ),

                        const SizedBox(height: 32),


                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: controller.isLoading
                                ? null
                                : () async {
                              FocusScope.of(context).unfocus();
                              await controller.submitNewPassword(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ColorCode.primaryColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: ColorCode.primaryColor
                                  .withValues(alpha: 0.6),
                              elevation: 2,
                              shadowColor: ColorCode.primaryColor
                                  .withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: controller.isLoading
                                ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.2,
                              ),
                            )
                                : const Text(
                              'Update Password',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),


                        TextButton.icon(
                          onPressed: controller.isLoading
                              ? null
                              : controller.clearPasswords,
                          icon: Icon(
                            Icons.refresh_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                          label: Text(
                            'Reset Fields',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),


                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 15,
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Never share your password with anyone.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.45),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroBadge() {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ColorCode.primaryColor.withValues(alpha: 0.12),
        border: Border.all(
          color: ColorCode.primaryColor.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ColorCode.primaryColor.withValues(alpha: 0.2),
        ),
        child: const Icon(
          Icons.lock_reset_rounded,
          size: 38,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required String label,
    required String hintText,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isVisible,
    required VoidCallback onToggleVisibility,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: !isVisible,
          textInputAction: textInputAction,
          onFieldSubmitted: onSubmitted,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15.5,
          ),
          cursorColor: ColorCode.primaryColor,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.06),
            hintText: hintText,
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.32),
              fontSize: 14.5,
            ),
            prefixIcon: Icon(
              Icons.lock_outline_rounded,
              color: Colors.white.withValues(alpha: 0.6),
              size: 20,
            ),
            suffixIcon: IconButton(
              splashRadius: 20,
              icon: Icon(
                isVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.white.withValues(alpha: 0.6),
                size: 20,
              ),
              onPressed: onToggleVisibility,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: ColorCode.primaryColor,
                width: 1.8,
              ),
            ),
          ),
        ),
      ],
    );
  }
}