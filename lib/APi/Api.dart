import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:dio/src/form_data.dart' as dioFormData;
import 'package:dio/src/multipart_file.dart' as dioMultipart;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Response;
import 'package:get_storage/get_storage.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Api extends GetxController {
  // Base Url
  var apiUrl = 'https://groot-app-backend-5wgt.onrender.com';

  var register = '/auth/register';
  var otp = '/auth/verify-otp';
  var resendotp = '/auth/resend-otp';
  var login = '/auth/login';
  var refreshTokenUrl = '/auth/refresh-token';
  var Forgot = '/auth/forgot-password';
  var Home = '/user-dashboard';
  var CreateCard = '/user-dashboard/card/create';
  var GetCard = '/user-dashboard/card';
  var UpdateCard = '/user-dashboard/card';
  var Transaction = '/user-dashboard/transaction/create';
  var GetTransaction = '/user-dashboard/transaction';
  var GetCategories = '/user-dashboard/category';
  var addCategory = '/user-dashboard/category/create';
  var delCategory = '/user-dashboard/category/delete';
  var delTransactions = '/user-dashboard/transaction/delete';
  var delCard = '/user-dashboard/card/delete';
  var UpdateCategory = '/user-dashboard/category/update';
  var getGraph = '/user-dashboard/analytics';
  var createGoal = '/user-dashboard/saving-goals/create';
  var getGoal = '/user-dashboard/saving-goals';
  var delGoal = '/user-dashboard/saving-goals/delete';
  var deduction = '/user-dashboard/saving-goals/card-allocations';
  var verifyreferal = '/auth/verify-referralcode';
  var getreferraldetails = '/user-dashboard/referral-code';


  static Completer<String?>? _refreshCompleter;
  static bool _isRedirectingToLogin = false;
  static bool _lastRefreshRejectedByServer = false;
  static Dio? _sharedDio;

  Dio get dio => _sharedDio ??= _createDio();

  bool get lastRefreshRejectedByServer => _lastRefreshRejectedByServer;

  bool _isPublicAuthPath(String path) {
    return path.contains(login) ||
        path.contains(register) ||
        path.contains(otp) ||
        path.contains(resendotp) ||
        path.contains(Forgot) ||
        path.contains(refreshTokenUrl);
  }

  Future<String> getSavedAccessToken() async {
    final storage = GetStorage();
    String token =
    (storage.read('accessToken') ?? storage.read('token') ?? '')
        .toString()
        .trim();
    if (token.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      token =
          (prefs.getString('accessToken') ?? prefs.getString('token') ?? '')
              .trim();
      if (token.isNotEmpty) {
        await storage.write('accessToken', token);
        await storage.write('token', token);
      }
    }
    return token;
  }

  Future<String> getSavedRefreshToken() async {
    final storage = GetStorage();
    String rt = (storage.read('refreshToken') ?? '').toString().trim();
    if (rt.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      rt = (prefs.getString('refreshToken') ?? '').trim();
      if (rt.isNotEmpty) {
        await storage.write('refreshToken', rt);
      }
    }
    return rt;
  }

  int? getJwtExpiryMs(String token) {
    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        final normalized = base64Url.normalize(parts[1]);
        final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)));
        if (payload is Map && payload['exp'] != null) {
          final int? expSec = int.tryParse('${payload['exp']}');
          if (expSec != null) return expSec * 1000;
        }
      }
    } catch (_) {}
    return null;
  }

  String _describeTokenExpiry(
      String token, {
        int? expiresInSec,
        int? storedExpiryMs,
      }) {
    final int? jwtExpMs = getJwtExpiryMs(token);
    final int? expMs = jwtExpMs ??
        storedExpiryMs ??
        (expiresInSec != null && expiresInSec > 0
            ? DateTime.now().millisecondsSinceEpoch + (expiresInSec * 1000)
            : null);

    if (expMs == null) {
      return expiresInSec != null
          ? 'expiresIn: ${expiresInSec}s'
          : 'expiry unknown (opaque / non-JWT token)';
    }

    final DateTime expTime = DateTime.fromMillisecondsSinceEpoch(expMs);
    final int remainingSec =
    ((expMs - DateTime.now().millisecondsSinceEpoch) / 1000).round();
    final String source = jwtExpMs != null
        ? 'JWT exp'
        : (storedExpiryMs != null
        ? 'stored tokenExpiryMs'
        : 'backend expiresIn');
    return '$expTime | remaining: ${remainingSec}s | source: $source';
  }

  bool isAccessTokenExpiredOrExpiring(String token, {int bufferSeconds = 30}) {
    final String clean = token.trim();
    if (clean.isEmpty) return true;

    final int? jwtExpMs = getJwtExpiryMs(clean);
    if (jwtExpMs != null) {
      return DateTime.now().millisecondsSinceEpoch >=
          jwtExpMs - (bufferSeconds * 1000);
    }

    final dynamic rawExpiry = GetStorage().read('tokenExpiryMs');
    final int? expiryMs =
    rawExpiry is int ? rawExpiry : int.tryParse('$rawExpiry');
    if (expiryMs != null) {
      return DateTime.now().millisecondsSinceEpoch >=
          expiryMs - (bufferSeconds * 1000);
    }

    return false;
  }

  Future<void> _saveTokens({
    required String accessToken,
    String? refreshToken,
    int? expiresInSeconds,
  }) async {
    final storage = GetStorage();
    await storage.write('accessToken', accessToken);
    await storage.write('token', accessToken);

    if (refreshToken != null && refreshToken.isNotEmpty) {
      await storage.write('refreshToken', refreshToken);
    }

    final int? jwtExpMs = getJwtExpiryMs(accessToken);
    final int resolvedExpiresInSec =
    (expiresInSeconds != null && expiresInSeconds > 0)
        ? expiresInSeconds
        : (jwtExpMs != null
        ? ((jwtExpMs - DateTime.now().millisecondsSinceEpoch) / 1000)
        .round()
        : 900);
    final int expMs = jwtExpMs ??
        (DateTime.now().millisecondsSinceEpoch + (resolvedExpiresInSec * 1000));
    await storage.write('tokenExpiryMs', expMs);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accessToken', accessToken);
    await prefs.setString('token', accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await prefs.setString('refreshToken', refreshToken);
    }

    if (kDebugMode) {
      debugPrint(' SAVED NEW ACCESS TOKEN: $accessToken');
      debugPrint(
        'SAVED NEW REFRESH TOKEN: ${refreshToken ?? "(kept existing)"}',
      );
      debugPrint(
        'SAVED expiresIn: ${resolvedExpiresInSec}s | '
            'Expires At: ${DateTime.fromMillisecondsSinceEpoch(expMs)}',
      );
    }
  }

  Future<void> clearSessionAndGoToLogin() async {
    if (_isRedirectingToLogin) return;
    _isRedirectingToLogin = true;
    try {
      final storage = GetStorage();
      await storage.remove('accessToken');
      await storage.remove('token');
      await storage.remove('refreshToken');
      await storage.remove('tokenExpiryMs');
      await storage.write('isLoggedIn', false);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      await prefs.remove('accessToken');
      await prefs.remove('token');
      await prefs.remove('refreshToken');

      if (Get.currentRoute != RouteInfo.login) {
        Get.offAllNamed(RouteInfo.login);
      }
    } finally {
      Future.delayed(const Duration(seconds: 2), () {
        _isRedirectingToLogin = false;
      });
    }
  }
  Future<String?> refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    final completer = Completer<String?>();
    _refreshCompleter = completer;
    _lastRefreshRejectedByServer = false;
    try {
      final String oldAccessToken = await getSavedAccessToken();
      final String oldRefreshToken = await getSavedRefreshToken();
      final dynamic rawOldExp = GetStorage().read('tokenExpiryMs');
      final int? oldStoredExpMs =
      rawOldExp is int ? rawOldExp : int.tryParse('$rawOldExp');
      if (kDebugMode) {
        debugPrint(' TEMP TOKEN REFRESH START');
        debugPrint('OLD ACCESS TOKEN : $oldAccessToken');
        debugPrint(
          'OLD ACCESS EXP   : ${_describeTokenExpiry(oldAccessToken, storedExpiryMs: oldStoredExpMs)}',
        );
        debugPrint('OLD REFRESH TOKEN: $oldRefreshToken');
        debugPrint(
          '⏱️ OLD REFRESH EXP  : ${_describeTokenExpiry(oldRefreshToken)}',
        );
      }

      if (oldRefreshToken.isEmpty) {
        debugPrint(' [REFRESH] No refreshToken found in storage.');
        _lastRefreshRejectedByServer = true;
        completer.complete(null);
        return null;
      }

      final refreshDio = Dio(
        BaseOptions(
          baseUrl: apiUrl,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 20),
          validateStatus: (status) => status != null && status <= 500,
        ),
      );

      debugPrint('️ [POST] $apiUrl$refreshTokenUrl');

      final res = await refreshDio.post(
        refreshTokenUrl,
        data: {'refreshToken': oldRefreshToken},
        options: Options(
          headers: {'Content-Type': 'application/json'},
        ),
      );

      debugPrint(' [POST] $refreshTokenUrl -> ${res.statusCode}');
      debugPrint(' [REFRESH RESPONSE] -> ${res.data}');

      if ((res.statusCode == 200 || res.statusCode == 201) && res.data is Map) {
        final Map<String, dynamic> body =
        Map<String, dynamic>.from(res.data as Map);
        final Map<String, dynamic> inner = body['data'] is Map
            ? Map<String, dynamic>.from(body['data'] as Map)
            : body;

        String extractToken(dynamic val) {
          if (val == null) return '';
          if (val is String) return val.trim();
          if (val is Map) {
            return (val['accessToken'] ??
                val['access_token'] ??
                val['token'] ??
                '')
                .toString()
                .trim();
          }
          return val.toString().trim();
        }

        final String newAccessToken = extractToken(
          inner['accessToken'] ??
              inner['access_token'] ??
              inner['token'] ??
              body['accessToken'] ??
              body['access_token'] ??
              body['token'],
        );

        final String rawNewRefresh = (inner['refreshToken'] ??
            inner['refresh_token'] ??
            body['refreshToken'] ??
            body['refresh_token'] ??
            '')
            .toString()
            .trim();
        final String newRefreshToken =
        rawNewRefresh.isNotEmpty ? rawNewRefresh : oldRefreshToken;

        final int? expiresIn = int.tryParse(
          '${inner['expiresIn'] ?? inner['expires_in'] ?? body['expiresIn'] ?? body['expires_in'] ?? ''}',
        );

        if (kDebugMode) {
          debugPrint(' NEW ACCESS TOKEN : $newAccessToken');
          debugPrint(
            'NEW ACCESS EXP   : ${_describeTokenExpiry(newAccessToken, expiresInSec: expiresIn)}',
          );
          debugPrint(
            'NEW REFRESH TOKEN: $newRefreshToken '
                '${rawNewRefresh.isNotEmpty ? "(rotated by backend)" : "(reused old refresh token)"}',
          );
          debugPrint(
            'NEW REFRESH EXP  : ${_describeTokenExpiry(newRefreshToken)}',
          );
          debugPrint(' BACKEND expiresIn : ${expiresIn ?? "(not sent by backend)"}');
          debugPrint('=======');
        }

        if (newAccessToken.isNotEmpty) {
          await _saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
            expiresInSeconds: expiresIn,
          );
          completer.complete(newAccessToken);
          return newAccessToken;
        }
      }

      if (res.statusCode == 404) {
        debugPrint(
          ' [REFRESH 404] Endpoint "$apiUrl$refreshTokenUrl" returned 404. '
              'Verify your backend route path/method or Render deployment.',
        );
      }

      if (res.statusCode == 400 ||
          res.statusCode == 401 ||
          res.statusCode == 403) {
        _lastRefreshRejectedByServer = true;
      }

      completer.complete(null);
      return null;
    } catch (e) {
      debugPrint(' Refresh token error: $e');
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
  Dio _createDio() {
    final instance = Dio(
      BaseOptions(
        baseUrl: apiUrl,
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25),
        validateStatus: (status) => status != null && status <= 500,
      ),
    );

    instance.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.extra['stopwatch'] = Stopwatch()..start();

          final bool isAuthEndpoint = _isPublicAuthPath(options.path);
          if (isAuthEndpoint) {
            if (options.headers['Authorization']?.toString().trim() ==
                'Bearer') {
              options.headers.remove('Authorization');
            }
          } else if (options.extra['retried'] != true) {
            String currentToken = await getSavedAccessToken();
            final String refreshToken = await getSavedRefreshToken();
            final dynamic rawExp = GetStorage().read('tokenExpiryMs');
            final int? storedExpMs =
            rawExp is int ? rawExp : int.tryParse('$rawExp');

            if (kDebugMode) {
              debugPrint(
                ' TEMP TOKEN LOG] [${options.path}] ACCESS TOKEN: $currentToken',
              );
              debugPrint(
                '[TEMP TOKEN LOG] [${options.path}] ACCESS EXP  : '
                    '${_describeTokenExpiry(currentToken, storedExpiryMs: storedExpMs)}',
              );
              debugPrint(
                ' [TEMP TOKEN LOG] [${options.path}] REFRESH TOKEN: $refreshToken',
              );
              debugPrint(
                '️ [TEMP TOKEN LOG] [${options.path}] EXPIRED/EXPIRING: '
                    '${isAccessTokenExpiredOrExpiring(currentToken)}',
              );
            }

            if ((currentToken.isEmpty ||
                isAccessTokenExpiredOrExpiring(currentToken)) &&
                refreshToken.isNotEmpty) {
              options.extra['refreshAttempted'] = true;
              final String? refreshed = await refreshAccessToken();
              if (refreshed != null && refreshed.isNotEmpty) {
                currentToken = refreshed;
              }
            }

            if (currentToken.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $currentToken';
            } else {
              options.headers.remove('Authorization');
            }
          }

          debugPrint('[${options.method}] ${options.uri}');
          handler.next(options);
        },
        onResponse: (response, handler) async {
          final sw = response.requestOptions.extra['stopwatch'] as Stopwatch?;
          sw?.stop();
          final int ms = sw?.elapsedMilliseconds ?? 0;
          final String sec = (ms / 1000).toStringAsFixed(3);
          debugPrint(
            '[${response.requestOptions.method}] ${response.requestOptions.uri} '
                '-> ${response.statusCode} | Time: $ms ms ($sec s)',
          );

          final RequestOptions opts = response.requestOptions;
          final bool alreadyRetried = opts.extra['retried'] == true;
          final bool refreshAlreadyAttempted =
              opts.extra['refreshAttempted'] == true;
          final bool isAuthEndpoint = _isPublicAuthPath(opts.path);

          if (response.statusCode == 401 &&
              !alreadyRetried &&
              !isAuthEndpoint &&
              opts.data is! dioFormData.FormData) {
            String? newToken;
            if (!refreshAlreadyAttempted) {
              opts.extra['refreshAttempted'] = true;
              newToken = await refreshAccessToken();
            }

            if (newToken != null && newToken.isNotEmpty) {
              opts.extra['retried'] = true;
              opts.headers['Authorization'] = 'Bearer $newToken';
              if (kDebugMode) {
                debugPrint(
                  '  RETRYING ${opts.method} ${opts.uri} WITH NEW TOKEN: $newToken',
                );
              }
              try {
                final retryResponse = await dio.fetch(opts);
                return handler.resolve(retryResponse);
              } catch (e) {
                debugPrint('Retry after refresh failed: $e');
              }
            } else if (_lastRefreshRejectedByServer) {
              await clearSessionAndGoToLogin();
            }
          }

          handler.next(response);
        },
        onError: (e, handler) async {
          final sw = e.requestOptions.extra['stopwatch'] as Stopwatch?;
          sw?.stop();
          final int ms = sw?.elapsedMilliseconds ?? 0;
          final String sec = (ms / 1000).toStringAsFixed(3);
          debugPrint(
            '[${e.requestOptions.method}] ${e.requestOptions.uri} '
                '-> ERROR ${e.response?.statusCode ?? e.type.name} | Time: $ms ms ($sec s)',
          );

          final RequestOptions opts = e.requestOptions;
          if (e.response?.statusCode == 401 &&
              opts.extra['retried'] != true &&
              opts.extra['refreshAttempted'] != true &&
              !_isPublicAuthPath(opts.path) &&
              opts.data is! dioFormData.FormData) {
            opts.extra['refreshAttempted'] = true;
            final String? newToken = await refreshAccessToken();
            if (newToken != null && newToken.isNotEmpty) {
              opts.extra['retried'] = true;
              opts.headers['Authorization'] = 'Bearer $newToken';
              if (kDebugMode) {
                debugPrint(
                  ' [TEMP TOKEN LOG] RETRYING (onError) ${opts.method} ${opts.uri} WITH NEW TOKEN: $newToken',
                );
              }
              try {
                final retryResponse = await dio.fetch(opts);
                return handler.resolve(retryResponse);
              } catch (_) {}
            } else if (_lastRefreshRejectedByServer) {
              await clearSessionAndGoToLogin();
            }
          }

          handler.next(e);
        },
      ),
    );

    return instance;
  }
  Future<dynamic> apiJsonRequest(
      dynamic body,
      String url,
      String authToken,
      ) async {
    try {
      debugPrint('$apiUrl$url');

      final response = await dio.post(
        url,
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Bearer $authToken',
            'Content-Type': 'application/json',
          },
        ),
      );
      return response.data;
    } catch (e) {
      debugPrint('POST Error occurred: $e');
      return null;
    }
  }

  Future<dynamic> apiJsonRequestGet(
      dynamic body,
      String url,
      String authToken,
      ) async {
    try {
      debugPrint('$apiUrl$url');
      debugPrint('query params : $body');

      final Map<String, dynamic>? queryParams =
      (body is Map<String, dynamic> && body.isNotEmpty) ? body : null;

      final response = await dio.get(
        url,
        queryParameters: queryParams,
        options: Options(
          headers: {
            'Authorization': 'Bearer $authToken',
            'Content-Type': 'application/json',
          },
        ),
      );
      debugPrint('response : ${response.data}');
      if (response.statusCode == 401) {
        return null;
      } else {
        return response.data;
      }
    } catch (e) {
      debugPrint('Error occurred: $e');
      return null;
    }
  }

  Future<dynamic> apiJsonRequestPatch(
      dynamic body,
      String url,
      String authToken,
      ) async {
    try {
      debugPrint('PATCH URL: $apiUrl$url');
      debugPrint('PATCH BODY: $body');

      final response = await dio.patch(
        url,
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Bearer $authToken',
            'Content-Type': 'application/json',
          },
        ),
      );

      debugPrint('PATCH STATUS: ${response.statusCode}');
      debugPrint('PATCH RESPONSE: ${response.data}');

      return response.data;
    } on DioException catch (e) {
      debugPrint('PATCH STATUS: ${e.response?.statusCode}');
      debugPrint('PATCH ERROR RESPONSE: ${e.response?.data}');
      debugPrint('PATCH ERROR: ${e.message}');
      return e.response?.data;
    } catch (e) {
      debugPrint('PATCH ERROR: $e');
      return null;
    }
  }

  Future<dynamic> apiJsonRequestPut(
      dynamic body,
      String url,
      String authToken,
      ) async {
    try {
      debugPrint('PUT URL: $apiUrl$url');
      debugPrint('PUT BODY: $body');

      final response = await dio.put(
        url,
        data: body,
        options: Options(
          validateStatus: (status) => status != null && status < 600,
          headers: {
            'Authorization': 'Bearer $authToken',
            'Content-Type': 'application/json',
          },
        ),
      );

      debugPrint('PUT STATUS: ${response.statusCode}');
      debugPrint('PUT RESPONSE: ${response.data}');

      return response.data;
    } catch (e) {
      debugPrint('PUT ERROR: $e');
      return null;
    }
  }

  Future<dynamic> apiJsonRequestMultipart(
      Map<String, dynamic> body,
      String url,
      String authToken,
      String headerImageBytesList,
      String headerImageNames,
      ) async {
    try {
      debugPrint(headerImageNames);
      final data = dioFormData.FormData.fromMap({
        'files': await dioMultipart.MultipartFile.fromFile(
          headerImageBytesList,
          filename: headerImageNames.split(r'\').last,
        ),
        'body': json.encode(body),
      });
      debugPrint('$apiUrl$url');
      debugPrint('DP : $body');
      debugPrint('DP ImagePath: $headerImageNames');

      final response = await dio.post(
        url,
        data: data,
        options: Options(
          headers: {
            'Authorization': 'Bearer $authToken',
          },
        ),
      );
      debugPrint('${response.data}');
      if (response.statusCode == 200) {
        return response.data;
      }
      return null;
    } catch (e) {
      debugPrint('Error occurred: $e');
      return null;
    }
  }

  Future<dynamic> apiJsonRequestDelete(
      String url,
      dynamic body,
      String authToken,
      String token,
      ) async {
    try {
      debugPrint('DELETE URL → $apiUrl$url');
      final response = await dio.delete(
        url,
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Bearer $authToken',
            'Content-Type': 'application/json',
          },
        ),
      );
      debugPrint('DELETE STATUS → ${response.statusCode}');
      debugPrint('DELETE RESPONSE → ${response.data}');
      return response.data;
    } catch (e) {
      debugPrint('DELETE ERROR → $e');
      return null;
    }
  }
}