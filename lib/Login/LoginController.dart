import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:get_storage/get_storage.dart';
import 'package:groot/CountryScreen/CountryController.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../APi/Api.dart';
import '../CountryHelper/CountryHelper.dart';
import '../GoogleAuth/GoogleAuthService.dart';

class LoginController extends GetxController {
  final GetStorage storage = GetStorage();

  bool isLoading = false;
  bool isPasswordVisible = false;
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _isDisposed = false;

  bool get isControllerDisposed => _isDisposed;

  Map<String, dynamic>? _pendingGoogleRegistration;

  bool get hasPendingGoogleRegistration => _pendingGoogleRegistration != null;

  @override
  void onClose() {
    _isDisposed = true;
    super.onClose();
  }

  @override
  void update([List<Object>? ids, bool condition = true]) {
    if (_isDisposed) return;
    super.update(ids, condition);
  }

  Map<String, dynamic> decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return {'error': 'Invalid JWT token'};
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e) {
      return {'error': 'Failed to decode JWT: $e'};
    }
  }

  void logJson(String title, dynamic data) {
    const encoder = JsonEncoder.withIndent('  ');
    dev.log('\n $title ==================\n${encoder.convert(data)}\n');
  }

  void logFullJson(String label, dynamic data) {
    try {
      const encoder = JsonEncoder.withIndent('  ');
      final String pretty = encoder.convert(data);
      dev.log(
        '\n================== $label ==================\n$pretty\n',
        name: 'GOOGLE_AUTH',
      );
    } catch (e) {
      dev.log('$label: $data', name: 'GOOGLE_AUTH');
    }
  }

  String _extractToken(dynamic tokenData) {
    if (tokenData == null) return '';
    if (tokenData is String) return tokenData.trim();
    if (tokenData is Map) {
      return (tokenData['accessToken'] ??
          tokenData['access_token'] ??
          tokenData['token'] ??
          '')
          .toString()
          .trim();
    }
    return tokenData.toString().trim();
  }

  Future<String> _getFcmToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool notificationsEnabled =
          prefs.getBool('notifications_enabled') ?? true;

      if (notificationsEnabled) {
        String? token = prefs.getString('fcm_token');
        if (token == null || token.isEmpty) {
          token = await NotificationService.getCurrentFcmToken();
        }
        if (token.isNotEmpty) {
          return token;
        }
      }

      final String deviceId = await NotificationService.getDeviceId();
      return 'ios_unsigned_$deviceId';
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return 'ios_unsigned_fallback';
    }
  }
  Future<bool> completeGoogleRegistration({
    required String country,
    required String currencyCode,
    required String currencySymbol,
    String referralCode = '',
  }) async {
    final Map<String, dynamic>? pending = _pendingGoogleRegistration;
    if (pending == null) {
      _showTopError('Session Expired', 'Please sign in with Google again.');
      return false;
    }

    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
    final String fcmToken = await _getFcmToken();

    final String formattedCountry = CountryHelper.formatCountry(country);
    final String cleanReferral = referralCode.trim().toUpperCase();

    final Map<String, dynamic> body = {
      'fcmToken': fcmToken,
      'platform': Utils.currentPlatform,
      'firstName': pending['firstName'],
      'lastName': pending['lastName'],
      'email': pending['email'],
      'googleIdToken': pending['googleIdToken'],
      'password': '',
      'dob': '01-01-2000',
      'gender': 'MALE',
      'authProvider': 'GOOGLE',
      'country': formattedCountry,
      if (cleanReferral.isNotEmpty) 'referralCode': cleanReferral,
    };

    debugPrint(
      'GOOGLE FLOW [4]: Calling api.register (email=${pending['email']}, country=$formattedCountry, referral=$cleanReferral)',
    );
    logJson('GOOGLE REGISTER REQUEST', body);

    try {
      final dynamic apiResponse = await api.apiJsonRequest(
        body,
        api.register,
        '',
      );

      if (apiResponse is! Map) {
        debugPrint(
          'GOOGLE FLOW [5]: register returned non-Map response: $apiResponse',
        );
        throw Exception('Invalid response from backend.');
      }

      final Map<String, dynamic> result = Map<String, dynamic>.from(
        apiResponse,
      );
      logJson('GOOGLE REGISTER RESPONSE', result);

      final int regStatus = int.tryParse('${result['statusCode'] ?? 0}') ?? 0;

      if (regStatus != 409 &&
          (regStatus >= 400 ||
              result['error'] != null ||
              result['success'] == false)) {
        debugPrint(
          'GOOGLE FLOW [5]: register failed with status=$regStatus, message=${result['message']}',
        );
        throw Exception(
          _formatApiMessage(result['message'], 'Registration failed.'),
        );
      }

      String backendAccessToken = '';
      String backendRefreshToken = '';
      int backendExpiresIn = 900;
      Map<String, dynamic> backendUser = {};

      void captureTokens(Map<String, dynamic> map) {
        _extractAuthTokens(
          map,
          onExtracted: (at, rt, exp, u) {
            if (at.isNotEmpty) backendAccessToken = at;
            if (rt.isNotEmpty) backendRefreshToken = rt;
            if (exp > 0) backendExpiresIn = exp;
            if (u.isNotEmpty) backendUser = u;
          },
        );
      }

      captureTokens(result);

      debugPrint(
        'GOOGLE FLOW [5]: register status=$regStatus, hasToken=${backendAccessToken.isNotEmpty}',
      );

      if (backendAccessToken.isEmpty &&
          (regStatus == 0 ||
              regStatus == 200 ||
              regStatus == 201 ||
              regStatus == 409)) {
        debugPrint('GOOGLE FLOW [6]: Calling api.login after register...');
        final Map<String, dynamic> loginBody = Map<String, dynamic>.from(
          pending['loginBody'] as Map,
        );
        final dynamic loginResponse = await api.apiJsonRequest(
          loginBody,
          api.login,
          '',
        );
        if (loginResponse is Map) {
          final Map<String, dynamic> postRegLogin = Map<String, dynamic>.from(
            loginResponse,
          );
          logJson('GOOGLE POST-REGISTER LOGIN RESPONSE', postRegLogin);
          captureTokens(postRegLogin);
        }
      } else if (backendAccessToken.isEmpty && result['message'] != null) {
        throw Exception(
          _formatApiMessage(result['message'], 'Registration failed.'),
        );
      }

      if (backendAccessToken.isEmpty) {
        throw Exception('Backend did not provide a valid access token.');
      }

      debugPrint(
        'GOOGLE FLOW [7]: Registration + Login complete -> saving session and opening MainScreen',
      );
      await _saveGoogleSessionAndNavigate(
        backendAccessToken: backendAccessToken,
        backendRefreshToken: backendRefreshToken,
        backendExpiresIn: backendExpiresIn,
        backendUser: backendUser,
        uid: (pending['uid'] ?? '').toString(),
        email: (pending['email'] ?? '').toString(),
        firstName: (pending['firstName'] ?? '').toString(),
        lastName: (pending['lastName'] ?? '').toString(),
        fullName: (pending['fullName'] ?? '').toString(),
        photoUrl: (pending['photoUrl'] ?? '').toString(),
        googleIdToken: (pending['googleIdToken'] ?? '').toString(),
        explicitCountry: formattedCountry,
        explicitCurrencyCode: currencyCode,
        explicitCurrencySymbol: currencySymbol,
        referralCode: cleanReferral,
      );

      _pendingGoogleRegistration = null;
      return true;
    } on DioException catch (e) {
      debugPrint('GOOGLE REGISTER DIO ERROR status=${e.response?.statusCode}');
      final dynamic data = e.response?.data;
      if (data is Map) {
        logJson('GOOGLE REGISTER DIO ERROR', Map<String, dynamic>.from(data));
      }
      final dynamic message = data is Map ? data['message'] : null;
      final String msg = _formatApiMessage(
        message,
        'Unable to complete Google registration.',
      );
      _showTopError(
        msg.toLowerCase().contains('refer')
            ? 'Invalid Referral Code'
            : 'Registration Failed',
        msg,
      );
      return false;
    } catch (e) {
      final String msg = e.toString().replaceFirst('Exception: ', '');
      debugPrint('GOOGLE REGISTER ERROR: $msg');
      _showTopError(
        msg.toLowerCase().contains('refer')
            ? 'Invalid Referral Code'
            : 'Registration Failed',
        msg,
      );
      return false;
    }
  }

  String _limitName(String value, {int max = 15, String fallback = ''}) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return fallback;
    if (trimmed.length <= max) return trimmed;
    return trimmed.substring(0, max).trim();
  }

  String _formatApiMessage(dynamic message, String fallback) {
    if (message == null) return fallback;
    if (message is List) {
      final joined = message.map((e) => e.toString()).join('\n').trim();
      return joined.isEmpty ? fallback : joined;
    }
    final text = message.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  bool _isUserNotRegisteredError(int statusCode, dynamic message) {
    final String msg = (message is List ? message.join(' ') : (message ?? ''))
        .toString()
        .toLowerCase();
    if (msg.contains('google token') ||
        (msg.contains('invalid') && msg.contains('token')) ||
        msg.contains('expired') ||
        msg.contains('malformed') ||
        msg.contains('audience')) {
      return false;
    }
    if (statusCode == 404 || statusCode == 401) return true;
    return msg.contains('not found') ||
        msg.contains('not registered') ||
        msg.contains('does not exist') ||
        msg.contains('no user') ||
        msg.contains('no account') ||
        msg.contains('register first');
  }

  Map<String, dynamic> decodeGoogleJwt(String token) {
    try {
      final List<String> parts = token.split('.');
      if (parts.length < 2) return {};
      final String normalized = base64Url.normalize(parts[1]);
      final String decoded = utf8.decode(base64Url.decode(normalized));
      final dynamic jsonResult = jsonDecode(decoded);
      return jsonResult is Map<String, dynamic> ? jsonResult : {};
    } catch (e) {
      return {'error': 'Could not decode token: $e'};
    }
  }

  void _extractAuthTokens(
      Map<String, dynamic> map, {
        required void Function(
            String at,
            String rt,
            int exp,
            Map<String, dynamic> user,
            ) onExtracted,
      }) {
    final Map<String, dynamic> src = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : map;

    final String at = _extractToken(
      src['accessToken'] ??
          src['access_token'] ??
          src['token'] ??
          map['accessToken'] ??
          map['access_token'] ??
          map['token'],
    );
    final String rt = (src['refreshToken'] ??
        src['refresh_token'] ??
        map['refreshToken'] ??
        map['refresh_token'] ??
        '')
        .toString()
        .trim();
    final int exp = int.tryParse(
      '${src['expiresIn'] ?? src['expires_in'] ?? map['expiresIn'] ?? map['expires_in'] ?? ''}',
    ) ??
        0;

    Map<String, dynamic> userMap = {};
    if (src['user'] is Map) {
      userMap = Map<String, dynamic>.from(src['user'] as Map);
    } else if (map['user'] is Map) {
      userMap = Map<String, dynamic>.from(map['user'] as Map);
    }

    onExtracted(at, rt, exp, userMap);
  }

  Future<void> _saveGoogleSessionAndNavigate({
    required String backendAccessToken,
    required String backendRefreshToken,
    required int backendExpiresIn,
    required Map<String, dynamic> backendUser,
    required String uid,
    required String email,
    required String firstName,
    required String lastName,
    required String fullName,
    required String photoUrl,
    required String googleIdToken,
    String? explicitCountry,
    String? explicitCurrencyCode,
    String? explicitCurrencySymbol,
    String referralCode = '',
  }) async {
    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());

    final String backendEmail = (backendUser['email'] ?? email).toString();
    final String backendUserId = (backendUser['id'] ?? '').toString();
    final String savedFirstName =
    (backendUser['firstName'] ?? firstName).toString();
    final String savedLastName =
    (backendUser['lastName'] ?? lastName).toString();
    final String savedFullName =
    '$savedFirstName $savedLastName'.trim().isNotEmpty
        ? '$savedFirstName $savedLastName'.trim()
        : fullName;

    final Map<String, dynamic> jwtPayload = decodeJwtPayload(
      backendAccessToken,
    );
    final String jwtCountry = (jwtPayload['country'] ?? '').toString().trim();
    final String backendCountry =
    (backendUser['country'] ?? '').toString().trim();
    final String storedCountry =
    (storage.read('country') ?? '').toString().trim();

    String finalCountry = '';
    if (explicitCountry != null && explicitCountry.trim().isNotEmpty) {
      finalCountry = CountryHelper.formatCountry(explicitCountry);
    } else if (backendCountry.isNotEmpty) {
      finalCountry = CountryHelper.formatCountry(backendCountry);
    } else if (jwtCountry.isNotEmpty) {
      finalCountry = CountryHelper.formatCountry(jwtCountry);
    } else if (storedCountry.isNotEmpty) {
      finalCountry = CountryHelper.formatCountry(storedCountry);
    }

    final String resolvedCountry =
    finalCountry.isNotEmpty ? finalCountry : CountryHelper.getCountry();

    final String currencySymbol =
    explicitCurrencySymbol?.trim().isNotEmpty == true
        ? explicitCurrencySymbol!.trim()
        : CountryHelper.getCurrencySymbol(resolvedCountry);
    final String currencyCode = explicitCurrencyCode?.trim().isNotEmpty == true
        ? explicitCurrencyCode!.trim()
        : (backendUser['currency'] ??
        CountryHelper.getCurrencyCode(resolvedCountry))
        .toString();

    final int? jwtExpMs = api.getJwtExpiryMs(backendAccessToken);
    final int finalExpiryMs = jwtExpMs ??
        (DateTime.now().millisecondsSinceEpoch + (backendExpiresIn * 1000));

    await storage.write('hasSeenOnboarding', true);
    await storage.write('accessToken', backendAccessToken);
    await storage.write('token', backendAccessToken);
    if (backendRefreshToken.isNotEmpty) {
      await storage.write('refreshToken', backendRefreshToken);
    } else {
      await storage.remove('refreshToken');
    }
    await storage.write('tokenExpiryMs', finalExpiryMs);
    await storage.write('isLoggedIn', true);

    await storage.write('uid', uid);
    await storage.write('backendUserId', backendUserId);
    await storage.write('email', backendEmail);
    await storage.write('userEmail', backendEmail);
    await storage.write('name', savedFullName);
    await storage.write('firstName', savedFirstName);
    await storage.write('lastName', savedLastName);
    await storage.write('fullName', savedFullName);
    await storage.write('photoURL', photoUrl);
    await storage.write('photoUrl', photoUrl);
    await storage.write('savedEmail', backendEmail);
    await storage.write('googleName', savedFullName);
    await storage.write('googlePhoto', photoUrl);
    if (referralCode.trim().isNotEmpty) {
      await storage.write('referralCode', referralCode.trim().toUpperCase());
    }
    await storage.write('googleIdToken', googleIdToken);
    await storage.write('country', resolvedCountry);
    await storage.write('currencySymbol', currencySymbol);
    await storage.write('currencyCode', currencyCode);
    await storage.write('loginType', 'Google');
    await storage.write('authProvider', 'Google');

    await storage.remove('hiddenCardIds');
    await storage.remove('localCardHideOverrides');

    final String ownReferralCode = (backendUser['referralCode'] ??
        backendUser['referral_code'] ??
        backendUser['myReferralCode'] ??
        jwtPayload['referralCode'] ??
        '')
        .toString()
        .trim()
        .toUpperCase();

    if (ownReferralCode.isNotEmpty) {
      await storage.write('myReferralCode', ownReferralCode);
    }

    final String resolvedUserId =
    backendUserId.isNotEmpty ? backendUserId : uid;

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('accessToken', backendAccessToken);
      await prefs.setString('token', backendAccessToken);
      if (backendRefreshToken.isNotEmpty) {
        await prefs.setString('refreshToken', backendRefreshToken);
      } else {
        await prefs.remove('refreshToken');
      }
      await prefs.setString('savedEmail', backendEmail);
      await prefs.setString('country', resolvedCountry);
      await prefs.setString('currencySymbol', currencySymbol);
      await prefs.setString('currencyCode', currencyCode);
      await prefs.setString('photoUrl', photoUrl);
    } catch (e) {
      debugPrint('SharedPreferences mirror skipped in release: $e');
    }

    unawaited(() async {
      try {
        await NotificationService.requestPermission();
        await NotificationService.saveUserToken(
          explicitUserId: resolvedUserId,
        );
        NotificationService.listenToUserNotifications(
          explicitUserId: resolvedUserId,
        );
        if (ownReferralCode.isNotEmpty) {
          NotificationService.startListeningForReferrals(ownReferralCode);
        }

        if (explicitCountry != null && explicitCountry.trim().isNotEmpty) {
          await NotificationService.showLocalNotification(
            title: 'Welcome to Groot! 🎉',
            body: 'Hi $savedFullName, thanks for joining us!',
          );
          if (referralCode.trim().isNotEmpty) {
            await NotificationService.sendReferralNotification(
              targetReferralCode: referralCode.trim().toUpperCase(),
              newUserName: savedFullName,
            );
          }
        }
      } catch (e) {
        debugPrint('Google session notification setup error: $e');
      }
    }());

    isLoading = false;
    update();

    debugPrint(
      'GOOGLE FLOW: Session saved -> navigating directly to RouteInfo.mainScreenView',
    );
    Get.offAllNamed(
      RouteInfo.mainScreenView,
      arguments: {'photoUrl': photoUrl},
    );
  }

  void onGoogleTap() {
    signInWithGoogle();
  }

  Future<void> signInWithGoogle() async {
    if (isLoading) return;

    _pendingGoogleRegistration = null;
    isLoading = true;
    update();

    String step = 'Opening Google sign-in';

    try {
      final GoogleSignInResult? g = await GoogleAuthService.instance.signIn();
      if (g == null) {
        debugPrint('Google sign-in cancelled by user.');
        return;
      }
      step = 'Reading Google profile & token';

      final String googleIdToken = g.idToken.trim();
      if (googleIdToken.isEmpty) {
        throw Exception('Google ID token could not be retrieved.');
      }

      final Map<String, dynamic> decodedGoogleData = decodeGoogleJwt(
        googleIdToken,
      );

      final String email = (g.email.isNotEmpty
          ? g.email
          : (decodedGoogleData['email'] ?? '').toString())
          .trim();
      if (email.isEmpty) {
        throw Exception('Google account email is missing.');
      }

      final String fullName = (g.displayName.isNotEmpty
          ? g.displayName
          : (decodedGoogleData['name'] ?? '').toString())
          .trim();
      final List<String> nameParts = fullName
          .split(RegExp(r'\s+'))
          .where((p) => p.isNotEmpty)
          .toList();
      final String firstName = _limitName(
        nameParts.isNotEmpty ? nameParts.first : '',
        fallback: 'User',
      );
      final String lastName = _limitName(
        nameParts.length > 1 ? nameParts.skip(1).join(' ') : '',
        fallback: firstName,
      );

      String photoUrl = g.photoUrl.trim();
      if (photoUrl.isEmpty && decodedGoogleData.containsKey('picture')) {
        photoUrl = (decodedGoogleData['picture'] ?? '').toString();
      }

      if (kDebugMode) {
        final Map<String, dynamic> fullGoogleResponse = {
          ...g.toJson(),
          'firstName': firstName,
          'lastName': lastName,
          'resolvedPhotoUrl': photoUrl,
          'googleJwtPayload': decodedGoogleData,
        };
        logFullJson('FULL GOOGLE RESPONSE', fullGoogleResponse);
        debugPrint('FULL_GOOGLE_ID_TOKEN: $googleIdToken');
        dev.log(googleIdToken, name: 'GOOGLE_ID_TOKEN');
      }

      final Api api =
      Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());
      final String fcmToken = await _getFcmToken();
      step = 'Logging in with Google';
      final Map<String, dynamic> loginBody = {
        'fcmToken': fcmToken,
        'platform': Utils.currentPlatform,
        'email': email,
        'password': '',
        'authProvider': 'GOOGLE',
        'googleIdToken': googleIdToken,
      };

      debugPrint(
        'GOOGLE FLOW [1]: Calling api.login (email=$email, authProvider=GOOGLE, aud=${decodedGoogleData['aud']})',
      );
      String backendAccessToken = '';
      String backendRefreshToken = '';
      int backendExpiresIn = 900;
      Map<String, dynamic> backendUser = {};
      bool needsRegistration = false;
      String? loginErrorMessage;

      void captureTokens(Map<String, dynamic> map) {
        _extractAuthTokens(
          map,
          onExtracted: (at, rt, exp, u) {
            if (at.isNotEmpty) backendAccessToken = at;
            if (rt.isNotEmpty) backendRefreshToken = rt;
            if (exp > 0) backendExpiresIn = exp;
            if (u.isNotEmpty) backendUser = u;
          },
        );
      }

      try {
        final dynamic loginResponse = await api.apiJsonRequest(
          loginBody,
          api.login,
          '',
        );

        if (loginResponse is Map) {
          final Map<String, dynamic> loginMap = Map<String, dynamic>.from(
            loginResponse,
          );
          logJson('GOOGLE LOGIN RESPONSE', loginMap);

          final int loginStatus =
              int.tryParse('${loginMap['statusCode'] ?? 0}') ?? 0;

          captureTokens(loginMap);
          debugPrint(
            'GOOGLE FLOW [2]: loginResponse status=$loginStatus, hasToken=${backendAccessToken.isNotEmpty}, message=${loginMap['message']}',
          );

          if (backendAccessToken.isEmpty) {
            if (_isUserNotRegisteredError(loginStatus, loginMap['message'])) {
              needsRegistration = true;
            } else {
              loginErrorMessage = _formatApiMessage(
                loginMap['message'],
                'Google login failed.',
              );
            }
          }
        }
      } on DioException catch (e) {
        final int httpCode = e.response?.statusCode ?? 0;
        final dynamic errData = e.response?.data;
        final dynamic errMsg = errData is Map ? errData['message'] : null;

        debugPrint('GOOGLE LOGIN DIO STATUS -> $httpCode');
        if (errData is Map) {
          logJson('GOOGLE LOGIN DIO ERROR', Map<String, dynamic>.from(errData));
        }

        if (_isUserNotRegisteredError(httpCode, errMsg)) {
          needsRegistration = true;
        } else {
          rethrow;
        }
      }

      if (needsRegistration) {
        _pendingGoogleRegistration = {
          'uid': g.id,
          'firstName': firstName,
          'lastName': lastName,
          'fullName': fullName,
          'email': email,
          'googleIdToken': googleIdToken,
          'photoUrl': photoUrl,
          'loginBody': loginBody,
        };

        isLoading = false;
        update();

        debugPrint(
          'GOOGLE FLOW [3]: Not registered -> opening RouteInfo.country',
        );
        Get.toNamed(
          RouteInfo.country,
          arguments: {'isGoogleRegistration': true},
        );
        return;
      }

      if (backendAccessToken.isEmpty) {
        throw Exception(
          loginErrorMessage ?? 'Backend did not provide a valid access token.',
        );
      }

      step = 'Saving user details';
      debugPrint(
        'GOOGLE FLOW [3]: Already registered -> saving session and opening MainScreen',
      );
      await _saveGoogleSessionAndNavigate(
        backendAccessToken: backendAccessToken,
        backendRefreshToken: backendRefreshToken,
        backendExpiresIn: backendExpiresIn,
        backendUser: backendUser,
        uid: g.id,
        email: email,
        firstName: firstName,
        lastName: lastName,
        fullName: fullName,
        photoUrl: photoUrl,
        googleIdToken: googleIdToken,
      );
    } on GoogleSignInException catch (e, stackTrace) {
      debugPrint('Failed at: $step');
      debugPrint('Google Sign-In error: ${e.code} - ${e.description}');
      debugPrintStack(stackTrace: stackTrace);

      Get.snackbar(
        'Google Sign-In Failed',
        e.code == GoogleSignInExceptionCode.clientConfigurationError ||
            e.code == GoogleSignInExceptionCode.providerConfigurationError
            ? 'Google Sign-In is not configured correctly for this app.'
            : (e.description ?? 'Please try again.'),
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 5),
      );
    } on DioException catch (e, stackTrace) {
      debugPrint('Failed at: $step');
      debugPrint('Backend response status: ${e.response?.statusCode}');
      debugPrintStack(stackTrace: stackTrace);
      await _signOutQuietly();

      final dynamic data = e.response?.data;
      final dynamic message = data is Map ? data['message'] : null;

      Get.snackbar(
        'Request Failed',
        message is List
            ? message.join('\n')
            : message?.toString() ?? 'Unable to contact the backend.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 5),
      );
    } catch (e, stackTrace) {
      debugPrint('Failed at: $step');
      debugPrint('Google login error: $e');
      debugPrintStack(stackTrace: stackTrace);
      await _signOutQuietly();
      Get.snackbar(
        'Google Login Failed',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 5),
      );
    } finally {
      isLoading = false;
      update();
    }
  }
  void _showTopError(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.redAccent,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 4),
      icon: const Icon(Icons.error_outline_rounded, color: Colors.white),
    );
    if (Get.isRegistered<CountrySelectController>()) {
      Get.find<CountrySelectController>().setReferralErrorFromMessage(message);
    }
  }
  Future<void> _signOutQuietly() async {
    try {
      await GoogleAuthService.instance.signOut();
    } catch (e) {
      debugPrint('Sign-out after failure also failed: $e');
    }
  }
  Future<void> logout() async {
    await GoogleAuthService.instance.signOut();
    emailController.clear();
    passwordController.clear();
    isLoading = false;
    isPasswordVisible = false;
    await storage.erase();
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
    NotificationService.stopListening();
    await storage.remove('hasSeenOnboarding');
    await storage.remove('myReferralCode');
    await storage.remove('referralCode');
    await storage.remove('backendUserId');
    await storage.remove('hiddenCardIds');
    await storage.remove('localCardHideOverrides');

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      await prefs.remove('accessToken');
      await prefs.remove('token');
      await prefs.remove('refreshToken');
    } catch (e) {
      debugPrint('SharedPreferences logout cleanup skipped: $e');
    }

    Get.offAllNamed(RouteInfo.login);
  }
}