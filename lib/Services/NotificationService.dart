import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/MainScreen/mainscreenController.dart';
import 'package:groot/utility/RouteInfo.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();
  static final GetStorage _storage = GetStorage();

  static String? pendingRoute;
  static StreamSubscription<QuerySnapshot>? _notifSub;
  static StreamSubscription<QuerySnapshot>? _referralSub;
  static StreamSubscription<String>? _tokenRefreshSub;
  static final Set<String> _handledNotificationIds = <String>{};
  static const String _historyKey = 'app_notification_history';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.max,
  );

  static String? get _currentUserId {
    final userId = (_storage.read('userId') ?? '').toString().trim();
    if (userId.isNotEmpty) return userId;

    final backendId = (_storage.read('backendUserId') ?? '').toString().trim();
    if (backendId.isNotEmpty) return backendId;

    final uid = (_storage.read('uid') ?? '').toString().trim();
    if (uid.isNotEmpty) return uid;

    final email = (_storage.read('email') ?? _storage.read('userEmail') ?? '')
        .toString()
        .trim();
    if (email.isNotEmpty) return email;

    return null;
  }

  static void handleNotificationNavigation(Map<String, dynamic> data) {
    final String route = (data['route'] ?? '').toString().trim();

    if (route.isEmpty) {
      Get.toNamed(RouteInfo.notification);
      return;
    }

    switch (route) {
      case '/NotificationView':
      case 'notification':
        Get.toNamed(RouteInfo.notification);
        break;

      case '/CreateGoalView':
      case 'goal':
        Get.toNamed(RouteInfo.createGoal);
        break;

      case '/Create Transactions':
      case '2':
        Get.toNamed(
          RouteInfo.incomeexpense,
          arguments: {'cardId': data['CardId']},
        );
        break;

      case '/transaction View':
      case 'transactions':
        _openFragmentTab(1);
        Get.toNamed(RouteInfo.transactions);
        break;

      case '/AnalyticsView':
      case 'analytics':
        _openFragmentTab(2);
        Get.toNamed(RouteInfo.graph);
        break;

      case '/ManageCards':
      case 'manageCards':
        _openFragmentTab(3);
        Get.toNamed(RouteInfo.manageCard);
        break;

      case 'ManageCategories':
      case 'manageCategories':
        _openFragmentTab(4);
        Get.toNamed(RouteInfo.categoriers);
        break;

      case 'MyearnMoney':
      case 'myearnMoney':
        Get.toNamed(RouteInfo.myearnmoney);
        break;

      case 'ShareApp':
      case 'shareApp':
        Get.toNamed(RouteInfo.shareapp);
        break;

      default:
        Get.toNamed(RouteInfo.notification);
    }
  }

  static void _openFragmentTab(int tabIndex) {
    if (Get.isRegistered<MainScreenController>()) {
      Get.find<MainScreenController>().changeTab(tabIndex);
      Get.until((route) => route.settings.name == RouteInfo.mainScreenView);
    } else {
      Get.offAllNamed(
        RouteInfo.mainScreenView,
        arguments: {'tabIndex': tabIndex},
      );
    }
  }

  static Future<String> getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();
    if (kIsWeb) {
      final webInfo = await deviceInfo.webBrowserInfo;
      return (webInfo.userAgent ?? 'web_device').replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );
    }
    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      return androidInfo.id;
    }
    if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return iosInfo.identifierForVendor ?? 'ios_device';
    }
    return 'unknown_device';
  }

  static Future<String> getCurrentFcmToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool('notifications_enabled') ?? true)) {
        return '';
      }

      if (!kIsWeb && Platform.isIOS) {
        String? apnsToken = await _messaging.getAPNSToken();
        for (int i = 0; i < 6 && apnsToken == null; i++) {
          await Future.delayed(const Duration(milliseconds: 500));
          apnsToken = await _messaging.getAPNSToken();
        }
        if (apnsToken == null) {
          debugPrint(
            'NotificationService: APNs token unavailable (Simulator or missing push entitlement).',
          );
          return '';
        }
      }

      final String? token = await _messaging.getToken();
      final String cleanToken = (token ?? '').trim();
      if (cleanToken.isNotEmpty) {
        await prefs.setString('fcm_token', cleanToken);
      }
      return cleanToken;
    } catch (e) {
      debugPrint('NotificationService: getCurrentFcmToken error: $e');
      return '';
    }
  }

  static Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();

    // A. Initialize local notifications + FOREGROUND tap handler
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final String? rawPayload = response.payload;
        if (rawPayload != null && rawPayload.isNotEmpty) {
          try {
            final Map<String, dynamic> data = Map<String, dynamic>.from(
              jsonDecode(rawPayload),
            );
            handleNotificationNavigation(data);
          } catch (_) {
            handleNotificationNavigation({'route': rawPayload});
          }
        } else {
          handleNotificationNavigation({});
        }
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
    >()
        ?.createNotificationChannel(_channel);

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // B. FOREGROUND message listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool('notifications_enabled') ?? true)) return;
      final notification = message.notification;
      if (notification != null) {
        showLocalNotification(
          title: notification.title ?? 'Groot',
          body: notification.body ?? '',
          data: message.data,
        );
      }
    });

    // C. BACKGROUND tap handler (app was minimized)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      handleNotificationNavigation(message.data);
    });

    // D. TERMINATED tap handler (app was completely closed)
    final RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      pendingRoute = (initialMessage.data['route'] ?? '').toString().trim();
      if (pendingRoute!.isEmpty) {
        pendingRoute = RouteInfo.notification;
      }
    }

    getCurrentFcmToken().then((token) {
      if (token.isNotEmpty) {
        debugPrint('FCM TOKEN: $token');
      }
    });
  }

  static Future<void> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('FCM Permission status: ${settings.authorizationStatus}');

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
    >();
    final bool? granted = await androidPlugin?.requestNotificationsPermission();
    debugPrint('Android notification permission granted: $granted');
  }

  static Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('notifications_enabled') ?? true)) return;
    await _saveNotificationToHistory(title: title, body: body, data: data);
    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          icon: '@mipmap/ic_launcher',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: data != null ? jsonEncode(data) : null,
    );
  }

  static Future<void> saveUserToken({String? explicitUserId}) async {
    final userId = (explicitUserId ?? _currentUserId ?? '').trim();
    if (userId.isEmpty) {
      debugPrint('NotificationService: No userId found, skipping token save.');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final bool notificationsEnabled =
        prefs.getBool('notifications_enabled') ?? true;
    final String deviceId = await getDeviceId();
    final String token = notificationsEnabled ? await getCurrentFcmToken() : '';
    debugPrint('FCM TOKEN (saveUserToken): $token | deviceId: $deviceId');

    if (token.isNotEmpty) {
      final savedRefCode = (_storage.read('myReferralCode') ?? '')
          .toString()
          .trim()
          .toUpperCase();

      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'email': _storage.read('email') ?? _storage.read('userEmail') ?? '',
        if (savedRefCode.isNotEmpty) 'referralCode': savedRefCode,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('devices')
          .doc(deviceId)
          .set({
        'fcmToken': token,
        'platform': defaultTargetPlatform.name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // Ensure only one onTokenRefresh listener is active
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = _messaging.onTokenRefresh.listen((newToken) async {
      final latestPrefs = await SharedPreferences.getInstance();
      if (!(latestPrefs.getBool('notifications_enabled') ?? true)) return;

      final String cleanNewToken = newToken.trim();
      if (cleanNewToken.isEmpty) return;
      await latestPrefs.setString('fcm_token', cleanNewToken);

      final activeId = (_currentUserId ?? '').trim();
      if (activeId.isEmpty) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(activeId)
          .collection('devices')
          .doc(deviceId)
          .set({
        'fcmToken': cleanNewToken,
        'platform': defaultTargetPlatform.name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  static Future<void> removeCurrentDeviceToken() async {
    final userId = (_currentUserId ?? '').trim();
    if (userId.isEmpty) return;

    final String deviceId = await getDeviceId();
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('devices')
        .doc(deviceId)
        .delete();
  }

  static Future<void> sendReferralNotification({
    required String targetReferralCode,
    required String newUserName,
  }) async {
    final cleanCode = targetReferralCode.trim().toUpperCase();
    if (cleanCode.isEmpty) return;

    String? targetUserId;
    final List<String> targetFcmTokens = [];

    try {
      final userQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('referralCode', isEqualTo: cleanCode)
          .limit(1)
          .get();

      if (userQuery.docs.isNotEmpty) {
        final doc = userQuery.docs.first;
        targetUserId = doc.id;

        final devicesSnapshot = await doc.reference.collection('devices').get();
        for (final deviceDoc in devicesSnapshot.docs) {
          final token = (deviceDoc.data()['fcmToken'] ?? '').toString().trim();
          if (token.isNotEmpty) {
            targetFcmTokens.add(token);
          }
        }
      }
    } catch (e) {
      debugPrint('Referrer lookup error: $e');
    }

    await FirebaseFirestore.instance.collection('notifications').add({
      'targetReferralCode': cleanCode,
      'targetUserId': targetUserId ?? '',
      'targetFcmTokens': targetFcmTokens,
      'title': 'New Referral! 🚀',
      'body': '$newUserName just registered using your referral code!',
      'route': '/NotificationView',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static void startListeningForReferrals(String myReferralCode) {
    final cleanCode = myReferralCode.trim().toUpperCase();
    debugPrint('Listening for referrals on code: $cleanCode');
    if (cleanCode.isEmpty) return;

    _referralSub?.cancel();
    _referralSub = FirebaseFirestore.instance
        .collection('notifications')
        .where('targetReferralCode', isEqualTo: cleanCode)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen(
          (snapshot) async {
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          if (_handledNotificationIds.contains(change.doc.id)) continue;
          final data = change.doc.data();
          if (data == null || data['isRead'] == true) continue;
          _handledNotificationIds.add(change.doc.id);
          await showLocalNotification(
            title: (data['title'] ?? 'New Referral! 🚀').toString(),
            body:
            (data['body'] ?? 'Someone joined using your referral code!')
                .toString(),
            data: {
              'route': (data['route'] ?? '/NotificationView').toString(),
            },
          );
          await change.doc.reference.update({'isRead': true});
        }
      },
      onError: (e) {
        debugPrint('Referral listener error: $e');
      },
    );
  }

  static void listenToUserNotifications({String? explicitUserId}) {
    final userId = (explicitUserId ?? _currentUserId ?? '').trim();
    if (userId.isEmpty) return;

    _notifSub?.cancel();
    _notifSub = FirebaseFirestore.instance
        .collection('user_notifications')
        .where('targetUserId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen(
          (snapshot) async {
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final data = change.doc.data();
          if (data == null) continue;

          await showLocalNotification(
            title: (data['title'] ?? 'Groot').toString(),
            body: (data['body'] ?? '').toString(),
            data: {
              'route': (data['route'] ?? '/NotificationView').toString(),
            },
          );
          await change.doc.reference.update({'isRead': true});
        }
      },
      onError: (e) {
        debugPrint('User notification listener error: $e');
      },
    );
  }

  static void stopListening() {
    _notifSub?.cancel();
    _referralSub?.cancel();
    _tokenRefreshSub?.cancel();
  }

  static Future<void> _saveNotificationToHistory({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    final list = getSavedNotifications();
    list.insert(0, {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': title,
      'body': body,
      'route': (data?['route'] ?? '').toString(),
      'timestamp': DateTime.now().toIso8601String(),
      'isRead': false,
    });
    await _storage.write(_historyKey, list);
  }

  static List<dynamic> getSavedNotifications() {
    final raw = _storage.read(_historyKey);
    if (raw is List) {
      return raw
          .whereType()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  static int get unreadNotificationsCount =>
      getSavedNotifications().where((n) => n['isRead'] != true).length;

  static Future<void> markAllNotificationsAsRead() async {
    final list = getSavedNotifications();
    for (final item in list) {
      item['isRead'] = true;
    }
    await _storage.write(_historyKey, list);
  }

  static Future<void> clearSavedNotifications() async {
    await _storage.remove(_historyKey);
  }
}