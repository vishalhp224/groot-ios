import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/CountryHelper/CountryHelper.dart';
import 'package:groot/Login/LoginController.dart';
import 'package:groot/Register/RegisterApi/RegisterApi.dart';
import 'package:groot/Register/RegisterController.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CountrySelectController extends GetxController {
  bool _isDisposed = false;
  bool get isControllerDisposed => _isDisposed;

  final TextEditingController searchTextController = TextEditingController();
  final TextEditingController referalcodeController = TextEditingController();

  final List<Map<String, String>> allCountries = [
    {'name': 'India', 'code': 'INR', 'symbol': '₹'},
    {'name': 'Australia', 'code': 'AUD', 'symbol': '\$'},
    {'name': 'Canada', 'code': 'CAD', 'symbol': '\$'},
    {'name': 'United Kingdom', 'code': 'GBP', 'symbol': '£'},
    {'name': 'United States', 'code': 'USD', 'symbol': '\$'},
  ];

  List<Map<String, String>> filteredCountries = [];
  String selectedCode = 'INR';
  bool isLoading = false;

  bool isGoogleRegistration = false;
  bool isPostLoginCountry = false;
  String postLoginPhotoUrl = '';

  Map<String, String> get selectedCountryMap => allCountries.firstWhere(
        (c) => c['code'] == selectedCode,
    orElse: () => allCountries.first,
  );

  String getFlagEmoji(String code) {
    switch (code) {
      case 'INR':
        return '🇮🇳';
      case 'AUD':
        return '🇦🇺';
      case 'CAD':
        return '🇨🇦';
      case 'GBP':
        return '🇬🇧';
      case 'USD':
        return '🇺🇸';
      default:
        return '🌍';
    }
  }


  String? referralErrorText;

  void clearReferralError() {
    if (referralErrorText != null) {
      referralErrorText = null;
      update();
    }
  }

  void clearReferralCode() {
    referalcodeController.clear();
    referralErrorText = null;
    update();
  }

  void setReferralErrorFromMessage(String message) {
    final String lower = message.toLowerCase();
    if (lower.contains('refer') || lower.contains('code')) {
      referralErrorText = message;
      update();
    }
  }

  void showTopError(String message, {String title = 'Invalid Referral Code'}) {
    if (_isDisposed) return;
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.redAccent,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
      icon: const Icon(Icons.error_outline_rounded, color: Colors.white),
    );
  }

  @override
  void update([List<Object>? ids, bool condition = true]) {
    if (_isDisposed) return;
    super.update(ids, condition);
  }

  @override
  void onInit() {
    super.onInit();
    filteredCountries = List<Map<String, String>>.from(allCountries);

    final String defaultCode =
    CountryHelper.getCurrencyCode(CountryHelper.getCountry());
    if (allCountries.any((c) => c['code'] == defaultCode)) {
      selectedCode = defaultCode;
    }

    final args = Get.arguments;
    if (args is Map) {
      isGoogleRegistration = args['isGoogleRegistration'] == true;
      isPostLoginCountry = args['isPostLoginCountry'] == true;
      postLoginPhotoUrl = (args['photoUrl'] ?? '').toString();
    }
  }

  @override
  void onClose() {
    _isDisposed = true;
    final searchCtrl = searchTextController;
    final refCtrl = referalcodeController;
    Future.delayed(const Duration(milliseconds: 600), () {
      try {
        searchCtrl.dispose();
      } catch (_) {}
      try {
        refCtrl.dispose();
      } catch (_) {}
    });
    super.onClose();
  }

  void onSearchChanged(String value) {
    final String query = value.trim().toLowerCase();
    if (query.isEmpty) {
      filteredCountries = List<Map<String, String>>.from(allCountries);
    } else {
      filteredCountries = allCountries.where((Map<String, String> country) {
        return country['name']!.toLowerCase().contains(query) ||
            country['code']!.toLowerCase().contains(query);
      }).toList();
    }
    update();
  }

  void onCountryTapped(String code) {
    selectedCode = code;
    update();
  }

  Future<void> openCountryPickerDialog(BuildContext context) async {
    searchTextController.clear();
    filteredCountries = List<Map<String, String>>.from(allCountries);
    update();

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: ColorCode.darkBlue,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.16),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420, maxHeight: 480),
            child: GetBuilder<CountrySelectController>(
              builder: (ctrl) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Dialog Header
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Choose Country',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search_rounded,
                              color: Colors.white60,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: ctrl.searchTextController,
                                onChanged: ctrl.onSearchChanged,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                ),
                                cursorColor: Colors.white,
                                decoration: const InputDecoration(
                                  hintText: 'Search country or currency',
                                  hintStyle: TextStyle(
                                    color: Color(0xFF5B5F8C),
                                    fontSize: 14,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Flexible(
                        child: ctrl.filteredCountries.isEmpty
                            ? Padding(
                          padding:
                          const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            'No matching country found',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                          ),
                        )
                            : ListView.separated(
                          shrinkWrap: true,
                          itemCount: ctrl.filteredCountries.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                          itemBuilder: (_, int index) {
                            final Map<String, String> country =
                            ctrl.filteredCountries[index];
                            final String code = country['code'] ?? '';
                            final bool isSelected =
                                ctrl.selectedCode == code;

                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                ctrl.onCountryTapped(code);
                                Navigator.pop(dialogContext);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF4347FF)
                                      .withValues(alpha: 0.16)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      ctrl.getFlagEmoji(code),
                                      style:
                                      const TextStyle(fontSize: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        '${country['name']} ($code) - ${country['symbol']}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      Container(
                                        width: 22,
                                        height: 22,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF4347FF),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> onNextPressed(
      BuildContext context, {
        String? referralCode,
      }) async
  {
    if (isLoading) return;
    if (selectedCode.isEmpty) {
      Get.snackbar('Select Country', 'Please select a country to continue');
      return;
    }

    final Map<String, String> selectedCountry = selectedCountryMap;
    final String rawCountryName = selectedCountry['name'] ?? 'India';
    final String formattedCountry =
    CountryHelper.formatCountry(rawCountryName);
    final String currencyCode = selectedCountry['code'] ??
        CountryHelper.getCurrencyCode(formattedCountry);
    final String currencySymbol = selectedCountry['symbol'] ??
        CountryHelper.getCurrencySymbol(formattedCountry);

    final String cleanReferral =
    (referralCode ?? referalcodeController.text).trim().toUpperCase();

    final GetStorage storage = GetStorage();
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await storage.write('country', formattedCountry);
    await storage.write('currencyCode', currencyCode);
    await storage.write('currencySymbol', currencySymbol);
    if (cleanReferral.isNotEmpty) {
      await storage.write('referralCode', cleanReferral);
    }

    await prefs.setString('country', formattedCountry);
    await prefs.setString('currencyCode', currencyCode);
    await prefs.setString('currencySymbol', currencySymbol);

    isLoading = true;
    update();

    try {
      if (isGoogleRegistration) {
        if (Get.isRegistered<LoginController>()) {
          final LoginController loginController = Get.find<LoginController>();
          if (loginController.hasPendingGoogleRegistration) {
            await loginController.completeGoogleRegistration(
              country: formattedCountry,
              currencyCode: currencyCode,
              currencySymbol: currencySymbol,
              referralCode: cleanReferral,
            );
            return;
          }
        }
        showTopError(
          'Please sign in with Google again.',
          title: 'Session Expired',
        );
        return;
      }

      if (isPostLoginCountry) {
        Get.offAllNamed(
          RouteInfo.mainScreenView,
          arguments: postLoginPhotoUrl.isNotEmpty
              ? {'photoUrl': postLoginPhotoUrl}
              : null,
        );
        return;
      }
      if (Get.isRegistered<RegisterController>()) {
        final RegisterController registerController =
        Get.find<RegisterController>();
        registerController.selectCountry(formattedCountry);
        registerController.referalcodeController.text = cleanReferral;
        if (context.mounted) {
          await userRegister(context, registerController);
        }
      } else {
        Get.snackbar(
          'Error',
          'Registration session expired. Please start again.',
        );
      }
    } finally {
      isLoading = false;
      update();
    }
  }
}