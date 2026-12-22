import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart' as official_google;

enum GoogleSignInExceptionCode {
  clientConfigurationError,
  providerConfigurationError,
  cancelled,
  networkError,
  unknown,
}

class GoogleSignInException implements Exception {
  final GoogleSignInExceptionCode code;
  final String? description;

  GoogleSignInException({required this.code, this.description});

  @override
  String toString() => 'GoogleSignInException($code: $description)';
}

class GoogleSignInResult {
  final String id;
  final String email;
  final String displayName;
  final String photoUrl;
  final String idToken;
  final String accessToken;
  final String serverAuthCode;

  GoogleSignInResult({
    required this.id,
    required this.email,
    required this.displayName,
    required this.photoUrl,
    required this.idToken,
    required this.accessToken,
    required this.serverAuthCode,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'displayName': displayName,
    'photoUrl': photoUrl,
    'idToken': idToken,
    'accessToken': accessToken,
    'serverAuthCode': serverAuthCode,
  };
}

class GoogleAuthService {
  GoogleAuthService._();
  static final GoogleAuthService instance = GoogleAuthService._();

  static const String _webClientId = '921060937859-81i63pbodutrl99hvu5csol1q071jlee.apps.googleusercontent.com';
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await official_google.GoogleSignIn.instance.initialize(
      serverClientId: _webClientId,
    );
    _initialized = true;
  }

  Map<String, dynamic> _decodeJwt(String? token) {
    if (token == null || token.trim().isEmpty) return {};
    try {
      final parts = token.split('.');
      if (parts.length < 2) return {};
      final normalized = base64Url.normalize(parts[1]);
      return Map<String, dynamic>.from(
        jsonDecode(utf8.decode(base64Url.decode(normalized))) as Map,
      );
    } catch (_) {
      return {};
    }
  }

  Future<GoogleSignInResult?> signIn() async {
    try {
      await _ensureInitialized();

      try {
        await official_google.GoogleSignIn.instance.signOut();
      } catch (_) {}

      final official_google.GoogleSignInAccount account =
      await official_google.GoogleSignIn.instance.authenticate();

      final official_google.GoogleSignInAuthentication googleAuth =
          account.authentication;

      final String idToken = (googleAuth.idToken ?? '').trim();

      String accessToken = '';
      try {
        final official_google.GoogleSignInClientAuthorization? authz =
        await account.authorizationClient.authorizationForScopes(
          <String>['email', 'profile'],
        );
        accessToken = (authz?.accessToken ?? '').trim();
      } catch (e) {
        debugPrint('authorizationForScopes failed: $e');
      }

      final payload = _decodeJwt(idToken);
      final int nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      debugPrint(
        'GOOGLE TOKENS -> hasIdToken=${idToken.isNotEmpty}, '
            'hasAccessToken=${accessToken.isNotEmpty}, '
            'iss=${payload['iss']}, aud=${payload['aud']}, '
            'iat=${payload['iat']}, exp=${payload['exp']}, nowSec=$nowSec',
      );

      if (idToken.isEmpty) {
        throw GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description:
          'Google did not return an ID token. Check that _webClientId is your Web Client ID (client_type: 3 in google-services.json) and SHA-1 is added in Firebase.',
        );
      }

      return GoogleSignInResult(
        id: account.id,
        email: account.email.trim(),
        displayName: (account.displayName ?? '').trim(),
        photoUrl: (account.photoUrl ?? '').trim(),
        idToken: idToken,
        accessToken: accessToken,
        serverAuthCode: '',
      );
    } on official_google.GoogleSignInException catch (e) {
      debugPrint(
        'REAL GOOGLE ERROR -> code: ${e.code}, description: ${e.description}',
      );
      if (e.code == official_google.GoogleSignInExceptionCode.canceled) {
        return null;
      } else if (e.code ==
          official_google.GoogleSignInExceptionCode.clientConfigurationError ||
          e.code ==
              official_google.GoogleSignInExceptionCode
                  .providerConfigurationError) {
        throw GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description:
          'Google Sign-In configuration error. Verify SHA-1 and google-services.json in Firebase.',
        );
      } else {
        throw GoogleSignInException(
          code: GoogleSignInExceptionCode.unknown,
          description: e.description ?? e.toString(),
        );
      }
    } on PlatformException catch (e) {
      debugPrint(
        'REAL GOOGLE ERROR -> code: ${e.code}, message: ${e.message}, details: ${e.details}',
      );
      if (e.code == 'sign_in_failed' || e.code == '10' || e.code == '12500') {
        throw GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description:
          'Google Sign-In configuration error. Verify SHA-1 and google-services.json in Firebase.',
        );
      } else if (e.code == 'network_error') {
        throw GoogleSignInException(
          code: GoogleSignInExceptionCode.networkError,
          description: 'Network error. Please check your internet connection.',
        );
      } else {
        throw GoogleSignInException(
          code: GoogleSignInExceptionCode.unknown,
          description: e.message ?? e.toString(),
        );
      }
    }
  }

  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await official_google.GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}