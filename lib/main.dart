import 'dart:io';
import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/utility/Utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:groot/CountryScreen/CountryBinding.dart';
import 'package:groot/CountryScreen/CountryMobileView/CountryMobileVIew.dart';
import 'package:groot/DeductionAmountScreen/DeductionBinding.dart';
import 'package:groot/DeductionAmountScreen/DeductionMobileView/DeductionMobileVIew.dart';
import 'package:groot/ForgotPassword/ForgotBinding.dart';
import 'package:groot/ForgotPassword/ForgotMobileVIew/ForgotMobileVIew.dart';
import 'package:groot/ForgotpasswordOtp/ForgotPassOtpBinding.dart';
import 'package:groot/ForgotpasswordOtp/ForgotPassOtpMobileVIew/ForgotPassOtpMobileVIew.dart';
import 'package:groot/GoalCreate/GoalCreateBinding.dart';
import 'package:groot/GoalCreate/GoalCreateMobileView/GoalCreateMobileView.dart';
import 'package:groot/GoalScreen/GoalScreenBinding.dart';
import 'package:groot/GoalScreen/GoalScreenMobileVIew/GoalScreenMobileVIew.dart';
import 'package:groot/IncomeExpense/IEBinding.dart';
import 'package:groot/IncomeExpense/INcomeExpenseMobileVIew/IEMobileView.dart';
import 'package:groot/Login/LoginBinding.dart';
import 'package:groot/Login/LoginMobileView/LoginMobileVIew.dart';
import 'package:groot/MainScreen/Fragment/MyearnedMooney/MyEarnMoneyBinding.dart';
import 'package:groot/MainScreen/Fragment/MyearnedMooney/MyearnMoneyMobileVIew/MyearnMoneyMobileVIew.dart';
import 'package:groot/MainScreen/mainScreenBinding.dart';
import 'package:groot/MainScreen/mainScreenMobileView/mainScreenMobileView.dart';
import 'package:groot/NotificationScreen/NotificationBinding.dart';
import 'package:groot/NotificationScreen/NotificationMobileView/NotificationMobileView.dart';
import 'package:groot/Onboarding/OnBoardingBinnding.dart';
import 'package:groot/Onboarding/OnBoardingMobileVIew/OnBoardingMobileView.dart';
import 'package:groot/Otp/OtpBinding.dart';
import 'package:groot/Otp/OtpMobileView/OtpMobileVIew.dart';
import 'package:groot/Register/RegisterBinding.dart';
import 'package:groot/Register/RegisterMobileView/RegisterMoobileVIew.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:groot/Splash/SplashBinding.dart';
import 'package:groot/Splash/SplashMobileView/SplashMobileVIew/SplashMobieView.dart';
import 'package:groot/Transactions/TransactionMobileVIew/TransactionsMobileView.dart';
import 'package:groot/Transactions/TransactionsBinding.dart';
import 'package:groot/firebase_options.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:groot/utility/RouteInfo.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool('notifications_enabled') ?? true)) return;
    }
  } catch (_) {}
  debugPrint("Handling a background message: ${message.messageId}");
}

Future<void> _saveFcmTokenToPrefs() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final messaging = FirebaseMessaging.instance;

    if (Platform.isIOS) {
      final apnsToken = await messaging.getAPNSToken();
      if (apnsToken == null || apnsToken.isEmpty) {
        debugPrint('iOS Simulator / APNs not ready — skipping FCM token.');
        return;
      }
    }

    final String? token = await messaging.getToken();
    if (token != null && token.isNotEmpty) {
      await prefs.setString('fcm_token', token);
      debugPrint('FCM Token saved to SharedPreferences: $token');
    }

    messaging.onTokenRefresh.listen((newToken) async {
      if (newToken.isEmpty) return;
      await prefs.setString('fcm_token', newToken);
    });
  } catch (e) {
    // Expected on iOS Simulator without APNs
    debugPrint('FCM token skipped: $e');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // 1. Initialize GetStorage BEFORE any read/write calls
  try {
    await GetStorage.init();
  } catch (e, st) {
    debugPrint('GetStorage init error: $e\n$st');
  }

  final storage = GetStorage();
  final String platform = Utils.currentPlatform;
  debugPrint('App running on platform: $platform');
  await storage.write('platform', platform);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: ColorCode.backgroundColor,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // 2. Initialize Firebase & error handlers
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  runApp(const MyApp());

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await NotificationService.initialize();
      await NotificationService.requestPermission();

      await _saveFcmTokenToPrefs();

      if (storage.read('isLoggedIn') == true) {
        await NotificationService.saveUserToken();
        NotificationService.listenToUserNotifications();
        final savedCode = (storage.read('myReferralCode') ?? '')
            .toString()
            .trim();
        if (savedCode.isNotEmpty) {
          NotificationService.startListeningForReferrals(savedCode);
        }
      }
    } catch (e, st) {
      debugPrint('Post-frame NotificationService error: $e\n$st');
    }
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ColorCode.backgroundColor,
      canvasColor: ColorCode.backgroundColor,
      colorScheme: const ColorScheme.dark(
        primary: ColorCode.blue,
        secondary: ColorCode.greenColor,
        surface: ColorCode.backgroundColor,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        enableLog: true,
        locale: const Locale('en', 'US'),
        themeMode: ThemeMode.dark,
        theme: _buildDarkTheme(),
        darkTheme: _buildDarkTheme(),
        defaultTransition: Transition.cupertino,
        transitionDuration: const Duration(milliseconds: 250),
        opaqueRoute: true,
        initialRoute: RouteInfo.splash,
        routingCallback: (routing) {
          debugPrint(
            'NAV -> current: ${routing?.current} | prev: ${routing?.previous} | isBack: ${routing?.isBack}',
          );
        },
        getPages: [
          GetPage(
            name: RouteInfo.splash,
            page: () => SplashMobileView(),
            binding: SplashBinding(),
          ),
          GetPage(
            name: RouteInfo.login,
            page: () => LoginMobileView(),
            binding: LoginBinding(),
          ),
          GetPage(
            name: RouteInfo.register,
            page: () => RegisterMobileView(),
            binding: RegisterBinding(),
          ),
          GetPage(
            name: RouteInfo.mainScreenView,
            page: () => MainScreenMobileView(),
            binding: MainScreenBinding(),
          ),
          GetPage(
            name: RouteInfo.incomeexpense,
            page: () => IeMobileView(),
            binding: IeBinding(),
          ),
          GetPage(
            name: RouteInfo.country,
            page: () => CountryMobileView(),
            binding: CountryBinding(),
          ),
          GetPage(
            name: RouteInfo.otp,
            page: () => OtpMobileView(),
            binding: OtpBinding(),
          ),
          GetPage(
            name: RouteInfo.myearnmoney,
            page: () => MyearnMoneyMobileView(),
            binding: MyEarnMoneyBinding(),
          ),
          GetPage(
            name: RouteInfo.goal,
            page: () => GoalMobileVIew(),
            binding: GoalBinding(),
          ),
          GetPage(
            name: RouteInfo.deduction,
            page: () => DeductionMobileView(),
            binding: DeductionBinding(),
          ),
          GetPage(
            name: RouteInfo.newscreengoal,
            page: () => GoalCreateMobileView(),
            binding: GoalCreateBinding(),
          ),
          GetPage(
            name: RouteInfo.transactions,
            page: () => TransactionsMobileView(),
            binding: TransactionsBinding(),
          ),
          GetPage(
            name: RouteInfo.forgot,
            page: () => ForgotMobileView(),
            binding: ForgotPassBinding(),
          ),
          GetPage(
            name: RouteInfo.resetpassword,
            page: () => ForgotPassOtpMobileView(),
            binding: ForgotPassOtpBindingOtpBinding(),
          ),
          GetPage(
            name: RouteInfo.notification,
            page: () => NotificationMobileView(),
            binding: NotificationBinding(),
          ),
          GetPage(
            name: RouteInfo.onboarding,
            page: () => OnnBoardingMobileView(),
            binding: OnBoardBinding(),
          ),
        ],
      ),
      builder: (context, child) {
        return child!;
      },
    );
  }
}