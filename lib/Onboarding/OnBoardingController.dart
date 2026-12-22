import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Demo transaction used by the onboarding mock screens
class DemoTxn {
  final bool isIncome;
  final double amount;
  final String category;
  final String mode;
  final String note;

  const DemoTxn({
    required this.isIncome,
    required this.amount,
    required this.category,
    required this.mode,
    required this.note,
  });
}

class OnBoardingController extends GetxController {




  static const int totalSteps = 9;
  static const String onboardingSeenKey = 'onboarding_seen';

  /// id used by GetBuilder widgets that show demo transactions
  static const String demoId = 'demo';

  late final PageController pageController;

  int currentIndex = 0;

  bool get isLast => currentIndex == totalSteps - 1;

  // ---------------- Demo transactions (plain list, no Obx) ----------------
  final List<DemoTxn> txns = <DemoTxn>[];

  double get income =>
      txns.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);

  double get expense =>
      txns.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);

  double get balance => income - expense;

  void add(DemoTxn t) {
    txns.insert(0, t);
    update([demoId]);
  }

  void clearDemo() {
    txns.clear();
    update([demoId]);
  }

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: 0);
  }

  void onPageChanged(int index) {
    if (currentIndex == index) return;
    currentIndex = index;
    update();
  }

  Future<void> nextPage() async {
    if (isLast) {
      await completeOnboarding();
      return;
    }
    if (pageController.hasClients) {
      await pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> previousPage() async {
    if (currentIndex == 0 || !pageController.hasClients) return;
    await pageController.previousPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> skipOnboarding() async {
    await completeOnboarding();
  }


  Future<void> completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasSeenOnboarding', true);
    } catch (e) {
      debugPrint('Error saving onboarding flag: $e');
    }
    Get.offAllNamed(RouteInfo.login);
  }
  static Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(onboardingSeenKey) ?? false;
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}