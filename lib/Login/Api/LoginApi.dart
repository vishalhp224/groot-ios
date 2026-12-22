import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/CountryHelper/CountryHelper.dart';
import 'package:groot/Login/LoginController.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> userLogin(
    BuildContext context,
    LoginController controller,
    ) async {
  final String email = controller.emailController.text.trim();
  final String password = controller.passwordController.text;
  if (email.isEmpty) {
    Utils.showToast('Please enter your email', context);
    return;
  }
  if (password.isEmpty) {
    Utils.showToast('Please enter your password', context);
    return;
  }

  controller.isLoading = true;
  controller.update();

  try {
    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    String fcmToken = (prefs.getString('fcmToken') ?? '').trim();
    if (fcmToken.isEmpty) {
      try {
        fcmToken = (await FirebaseMessaging.instance.getToken() ?? '').trim();
        if (fcmToken.isNotEmpty) {
          await prefs.setString('fcmToken', fcmToken);
        }
      } catch (e) {
        debugPrint('Error getting FCM token on login: $e');
      }
    }
    debugPrint('login time fcm token: $fcmToken');

    final Map<String, dynamic> body = {
      'fcmToken': fcmToken,
      'platform': Utils.currentPlatform,
      'email': email,
      'password': password,
      'googleIdToken': '',
      'authProvider': 'MANUAL',

    };

    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.login,
      '',
    );

    if (apiResponse is! Map) {
      if (context.mounted) {
        Utils.showToast('Invalid response from server', context);
      }
      return;
    }

    final Map<String, dynamic> responseMap =
    Map<String, dynamic>.from(apiResponse);

    final int statusCode =
        int.tryParse('${responseMap['statusCode'] ?? 0}') ?? 0;

    final dynamic rawMessage = responseMap['message'] ?? 'Login failed';
    final String messageText =
    rawMessage is List ? rawMessage.join(', ') : rawMessage.toString();

    final Map<String, dynamic> dataMap = responseMap['data'] is Map
        ? Map<String, dynamic>.from(responseMap['data'] as Map)
        : <String, dynamic>{};

    String extractToken(dynamic val) {
      if (val is Map) {
        return (val['accessToken'] ?? val['access_token'] ?? val['token'] ?? '')
            .toString()
            .trim();
      }
      return (val ?? '').toString().trim();
    }

    final String token = extractToken(
      responseMap['accessToken'] ??
          responseMap['access_token'] ??
          dataMap['accessToken'] ??
          dataMap['access_token'] ??
          responseMap['token'] ??
          dataMap['token'],
    );

    final bool isSuccess = statusCode == 200 ||
        statusCode == 201 ||
        (statusCode == 0 &&
            token.isNotEmpty &&
            responseMap['error'] == null &&
            responseMap['success'] != false);

    if (isSuccess) {
      if (token.isEmpty) {
        if (context.mounted) {
          Utils.showToast(
            messageText.isNotEmpty ? messageText : 'Access token missing',
            context,
          );
        }
        return;
      }

      final dynamic rawUser = responseMap['user'] ??
          dataMap['user'] ??
          responseMap['data'] ??
          responseMap['userData'];

      final Map<String, dynamic> userMap =
      rawUser is Map ? Map<String, dynamic>.from(rawUser) : <String, dynamic>{};

      final String refreshToken = (responseMap['refreshToken'] ??
          responseMap['refresh_token'] ??
          dataMap['refreshToken'] ??
          dataMap['refresh_token'] ??
          '')
          .toString()
          .trim();

      final int expiresIn = int.tryParse(
        '${responseMap['expiresIn'] ?? dataMap['expiresIn'] ?? 900}',
      ) ??
          900;

      final Map<String, dynamic> jwtPayload = controller.decodeJwtPayload(token);

      final String userId =
      (userMap['id'] ?? jwtPayload['sub'] ?? jwtPayload['id'] ?? '').toString();
      final String userEmail =
      (userMap['email'] ?? jwtPayload['email'] ?? email).toString();
      final String firstName =
      (userMap['firstName'] ?? jwtPayload['firstName'] ?? '').toString();
      final String lastName =
      (userMap['lastName'] ?? jwtPayload['lastName'] ?? '').toString();
      final String fullName = '$firstName $lastName'.trim();

      final GetStorage storage = GetStorage();

      final String backendCountry =
      (userMap['country'] ?? jwtPayload['country'] ?? '').toString().trim();
      final String storedCountry =
      (storage.read('country') ?? prefs.getString('country') ?? '')
          .toString()
          .trim();

      String finalCountry = '';
      if (backendCountry.isNotEmpty) {
        finalCountry = CountryHelper.formatCountry(backendCountry);
      } else if (storedCountry.isNotEmpty) {
        finalCountry = CountryHelper.formatCountry(storedCountry);
      }

      final String resolvedCountry =
      finalCountry.isNotEmpty ? finalCountry : CountryHelper.getCountry();
      final String currencySymbol =
      CountryHelper.getCurrencySymbol(resolvedCountry);
      final String currencyCode = (userMap['currency'] ??
          CountryHelper.getCurrencyCode(resolvedCountry))
          .toString();

      final int? jwtExpMs = api.getJwtExpiryMs(token);
      final int finalExpiryMs = jwtExpMs ??
          (DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000));

      await storage.write('accessToken', token);
      await storage.write('token', token);
      if (refreshToken.isNotEmpty) {
        await storage.write('refreshToken', refreshToken);
      } else {
        await storage.remove('refreshToken');
      }
      await storage.write('tokenExpiryMs', finalExpiryMs);
      await storage.write('backendUserId', userId);
      await storage.write('userEmail', userEmail);
      await storage.write('email', userEmail);
      await storage.write('firstName', firstName);
      await storage.write('lastName', lastName);
      await storage.write('fullName', fullName);
      await storage.write('name', fullName);
      await storage.write('loginType', 'MANUAL');
      await storage.write('authProvider', 'MANUAL');
      await storage.write('isLoggedIn', true);
      await storage.write('country', resolvedCountry);
      await storage.write('currencySymbol', currencySymbol);
      await storage.write('currencyCode', currencyCode);

      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('accessToken', token);
      await prefs.setString('token', token);
      if (refreshToken.isNotEmpty) {
        await prefs.setString('refreshToken', refreshToken);
      } else {
        await prefs.remove('refreshToken');
      }
      await prefs.setString('savedEmail', userEmail);
      await prefs.setString('country', resolvedCountry);
      await prefs.setString('currencySymbol', currencySymbol);
      await prefs.setString('currencyCode', currencyCode);

      Get.offAllNamed(RouteInfo.mainScreenView);
    } else if (statusCode == 403 &&
        messageText.toLowerCase().contains('not verified')) {
      final GetStorage storage = GetStorage();
      await storage.write('userEmail', email);
      await storage.write('email', email);
      if (context.mounted) {
        Utils.showToast(messageText, context);
      }
      Get.toNamed(
        RouteInfo.otp,
        arguments: {
          'email': email,
          'fromLogin': true,
        },
      );
    } else {
      if (context.mounted) {
        Utils.showToast(messageText, context);
      }
    }
  } on DioException catch (e) {
    final dynamic data = e.response?.data;
    final dynamic rawMsg = data is Map ? data['message'] : null;
    final String msg = rawMsg is List
        ? rawMsg.join(', ')
        : (rawMsg?.toString() ?? 'Login failed. Please try again.');
    if (context.mounted) {
      Utils.showToast(msg, context);
    }
  } catch (e, stackTrace) {
    debugPrint('Login error: $e\n$stackTrace');
    if (context.mounted) {
      Utils.showToast('Something went wrong. Please try again.', context);
    }
  } finally {
    controller.isLoading = false;
    controller.update();
  }
}