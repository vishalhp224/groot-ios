import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/CountryScreen/CountryController.dart';
import 'package:groot/utility/ColorCode.dart';

class CountryMobileView extends GetView<CountrySelectController> {
  const CountryMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    if (Get.isRegistered<CountrySelectController>() &&
        Get.find<CountrySelectController>().isControllerDisposed) {
      Get.delete<CountrySelectController>(force: true);
    }

    return GetBuilder<CountrySelectController>(
      init: Get.isRegistered<CountrySelectController>()
          ? Get.find<CountrySelectController>()
          : CountrySelectController(),
      builder: (controller) {
        final Map<String, String> selectedCountry =
            controller.selectedCountryMap;
        final String flag = controller.getFlagEmoji(
          selectedCountry['code'] ?? 'INR',
        );

        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                // Top Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 14, 20, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed:
                        controller.isLoading ? null : () => Get.back(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Select Country',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Content
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.isPostLoginCountry
                              ? 'Choose your country and currency to continue.'
                              : 'Choose your country & currency, and optionally apply a referral code and get  Points',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),

                        const Text(
                          'Country & Currency',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Country Picker Trigger Card (opens popup)
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: controller.isLoading
                              ? null
                              : () => controller.openCountryPickerDialog(context),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: ColorCode.darkBlue,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    flag,
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        selectedCountry['name'] ?? 'India',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Tap to change country',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.55),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4347FF)
                                        .withValues(alpha: 0.20),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFF4347FF)
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Text(
                                    '${selectedCountry['code']} • ${selectedCountry['symbol']}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Colors.white70,
                                  size: 24,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!controller.isPostLoginCountry) ...[
                          const SizedBox(height: 24),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: ColorCode.darkBlue,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: ColorCode.blue
                                            .withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.card_giftcard_rounded,
                                        color: ColorCode.blue,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Expanded(
                                      child: Text(
                                        'Referral Code',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        'Optional',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.75),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Enter a referral code to earn bonus points',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ValueListenableBuilder<TextEditingValue>(
                                  valueListenable:
                                  controller.referalcodeController,
                                  builder: (context, value, _) {
                                    final bool hasError =
                                        controller.referralErrorText != null &&
                                            controller
                                                .referralErrorText!.isNotEmpty;
                                    return Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        TextField(
                                          controller:
                                          controller.referalcodeController,
                                          enabled: !controller.isLoading,
                                          onChanged: (_) =>
                                              controller.clearReferralError(),
                                          textCapitalization:
                                          TextCapitalization.characters,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.8,
                                          ),
                                          cursorColor: Colors.white,
                                          decoration: InputDecoration(
                                            hintText: 'e.g. GROOT1234',
                                            hintStyle: const TextStyle(
                                              color: Color(0xFF5B5F8C),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              letterSpacing: 0,
                                            ),
                                            prefixIcon: const Icon(
                                              Icons.confirmation_number_outlined,
                                              color: Colors.white60,
                                              size: 20,
                                            ),
                                            suffixIcon: value.text.isNotEmpty
                                                ? IconButton(
                                              onPressed: controller
                                                  .clearReferralCode,
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                color: Colors.white60,
                                                size: 20,
                                              ),
                                            )
                                                : null,
                                            filled: true,
                                            fillColor: Colors.white
                                                .withValues(alpha: 0.06),
                                            contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 15,
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                              BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: hasError
                                                    ? Colors.redAccent
                                                    : Colors.white
                                                    .withValues(alpha: 0.16),
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                              BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: hasError
                                                    ? Colors.redAccent
                                                    : ColorCode.blue,
                                                width: 1.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (hasError) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            controller.referralErrorText!,
                                            style: const TextStyle(
                                              color: Colors.redAccent,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Bottom Continue Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: controller.isLoading
                          ? null
                          : () => controller.onNextPressed(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorCode.blue,
                        disabledBackgroundColor:
                        ColorCode.blue.withValues(alpha: 0.6),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: controller.isLoading
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_rounded, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Next',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}