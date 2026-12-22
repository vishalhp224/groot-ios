import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utility/RouteInfo.dart';

class SplashController extends GetxController {
  final GetStorage storage = GetStorage();

  @override
  void onReady() {
    super.onReady();
    checkLogin();
  }

  Future<void> _precacheCommonAssets() async {
    final BuildContext? ctx = Get.context;
    if (ctx == null || !ctx.mounted) return;

    const assets = [
      'Assets/Backicon.webp',
      'Assets/chart.webp',
      'Assets/profile.webp',
      'Assets/Income.webp',
      'Assets/Expense.webp',
    ];

    await Future.wait(
      assets.map(
            (path) => precacheImage(AssetImage(path), ctx).catchError((_) {}),
      ),
    );
  }

  Future<void> checkLogin() async {
    try {
      await Future.wait([
        Future.delayed(const Duration(seconds: 1)),
        _precacheCommonAssets().timeout(
          const Duration(seconds: 2),
          onTimeout: () {},
        ),
      ]);
      final prefs = await SharedPreferences.getInstance();
      final bool hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
      if (!hasSeenOnboarding) {
        Get.offAllNamed(RouteInfo.onboarding);
        return;
      }
      if (NotificationService.pendingRoute != null &&
          NotificationService.pendingRoute!.isNotEmpty) {
        final String target = NotificationService.pendingRoute!;
        NotificationService.pendingRoute = null;
        Future.delayed(const Duration(milliseconds: 300), () {
          NotificationService.handleNotificationNavigation({'route': target});
        });
      }

      final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
      final String token = await api
          .getSavedAccessToken()
          .timeout(const Duration(seconds: 3), onTimeout: () => '');
      final String refreshToken = await api
          .getSavedRefreshToken()
          .timeout(const Duration(seconds: 3), onTimeout: () => '');
      final bool isLoggedIn = storage.read('isLoggedIn') == true;

      if (token.isEmpty && refreshToken.isEmpty && !isLoggedIn) {
        Get.offAllNamed(RouteInfo.login);
        return;
      }

      if (token.isEmpty || api.isAccessTokenExpiredOrExpiring(token)) {
        if (refreshToken.isNotEmpty) {
          final String? newToken = await api
              .refreshAccessToken()
              .timeout(const Duration(seconds: 8), onTimeout: () => null);

          if (newToken == null &&
              (api.lastRefreshRejectedByServer ||
                  api.isAccessTokenExpiredOrExpiring(token, bufferSeconds: 0))) {
            await api.clearSessionAndGoToLogin().timeout(
              const Duration(seconds: 3),
              onTimeout: () async => Get.offAllNamed(RouteInfo.login),
            );
            return;
          }
        } else {
          await api.clearSessionAndGoToLogin().timeout(
            const Duration(seconds: 3),
            onTimeout: () async => Get.offAllNamed(RouteInfo.login),
          );
          return;
        }
      }

      Get.offAllNamed(RouteInfo.mainScreenView);
    } catch (e, stack) {
      debugPrint('Splash checkLogin error: $e\n$stack');
      Get.offAllNamed(RouteInfo.login);
    }
  }
}