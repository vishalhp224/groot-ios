import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:url_launcher/url_launcher.dart';

class ShareAppController extends GetxController {
  final GetStorage storage = GetStorage();

  String referralCode = '';
  String referralLink = '';
  int totalReferredUsers = 0;
  int completedReferredUsers = 0;
  List<Map<String, dynamic>> referredUsers = [];

  final String appDownloadUrl = 'https://groot.example.com/invite';

  void Function()? _refCodeDispose;
  void Function()? _refLinkDispose;

  String get inviteUrl {
    if (referralLink.isNotEmpty) return referralLink;
    if (referralCode.isNotEmpty) return '$appDownloadUrl?code=$referralCode';
    return appDownloadUrl;
  }

  String get shortInviteText {
    if (referralCode.isEmpty) {
      return 'Hey! Join me on Groot.';
    }
    return 'Hey! Join me on Groot using my referral code: $referralCode.';
  }

  String get shareMessage => '$shortInviteText\nDownload here: $inviteUrl';

  String get whatsappMessage =>
      'Hey! I\'m tracking my income & expenses with Groot. '
          'Join me using my referral code *$referralCode* and earn rewards!\n'
          'Download here: $inviteUrl';

  String get telegramMessage =>
      'Track your money smarter with Groot! '
          'Use my referral code: $referralCode\n'
          'Download here: $inviteUrl';

  String get telegramShortText =>
      'Track your money smarter with Groot! Use my referral code: $referralCode';

  String get smsMessage =>
      'Hey! Join me on Groot using my referral code: $referralCode. '
          'Download here: $inviteUrl';

  String get instagramMessage =>
      'Managing my daily expenses & savings with Groot! '
          'Use my referral code: $referralCode when you sign up.\n'
          'Download: $inviteUrl';

  String get linkedinMessage =>
      'I\'ve been using Groot to organize personal finances, cards, and saving goals. '
          'If you\'d like to try it, join with my referral code: $referralCode.\n'
          'Download here: $inviteUrl';

  String get facebookMessage =>
      'Hey  My friends! Join me on Groot to track expenses and reach saving goals. '
          'Use my referral code: $referralCode.\n'
          'Download here: $inviteUrl';

  String get twitterMessage => 'Hey Connect with me on Groot and earn points and track your income and expense\n'
      'use my referral code $referralCode\n'
      'Download Now $inviteUrl';

  String get x => 'Hey Meet your new favroite app : [Groot Income Expense Tracker ]\n'
      'Ready to get started? Tap linnk below and download and try it out today!'
      '[$referralLink]';


  String get snapchatMessage => 'Exicted to share what we`ve been building\n'
      'at [Groot Income Expense Tracker ] our goal is simple: to help you easily ';





  @override
  void onInit() {
    super.onInit();
    loadReferralFromStorage();

    _refCodeDispose = storage.listenKey('referralCode', (value) {
      final String next = (value ?? '').toString().trim();
      if (next != referralCode) {
        referralCode = next;
        update();
      }
    });

    _refLinkDispose = storage.listenKey('referralLink', (value) {
      final String next = (value ?? '').toString().trim();
      if (next != referralLink) {
        referralLink = next;
        update();
      }
    });
  }

  void loadReferralFromStorage() {
    referralCode = (storage.read('referralCode') ?? '').toString().trim();
    referralLink = (storage.read('referralLink') ?? '').toString().trim();
    update();
  }

  void updateReferralCode(String newCode, {String? newLink}) {
    referralCode = newCode.trim();
    if (newLink != null) {
      referralLink = newLink.trim();
    }
    update();
  }

  bool _ensureReferralReady() {
    if (referralCode.isEmpty || referralLink.isEmpty) {
      loadReferralFromStorage();
    }
    if (referralCode.isEmpty && referralLink.isEmpty) {
      Get.snackbar(
        'Loading',
        'Referral details are still loading. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
    return true;
  }

  void copyReferralCode() {
    if (!_ensureReferralReady()) return;
    Clipboard.setData(ClipboardData(text: referralCode));
    Get.snackbar(
      'Copied!',
      'Referral code copied to clipboard',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void copyReferralLink() {
    if (!_ensureReferralReady()) return;
    Clipboard.setData(ClipboardData(text: inviteUrl));
    Get.snackbar(
      'Copied!',
      'Referral link copied to clipboard',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> _launchSocialLink({
    required String appSchemeUrl,
    required String webFallbackUrl,
  }) async {
    final Uri appUri = Uri.parse(appSchemeUrl);
    final Uri webUri = Uri.parse(webFallbackUrl);

    try {
      final bool launchedApp = await launchUrl(
        appUri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedApp) return;
    } catch (_) {}

    try {
      final bool launchedWeb = await launchUrl(
        webUri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedWeb) return;
    } catch (_) {}

    Get.snackbar('Error', 'Could not open application');
  }

  Future<void> shareToWhatsApp() async {
    if (!_ensureReferralReady()) return;
    final String encodedText = Uri.encodeComponent(whatsappMessage);
    await _launchSocialLink(
      appSchemeUrl: 'whatsapp://send?text=$encodedText',
      webFallbackUrl: 'https://wa.me/?text=$encodedText',
    );
  }

  Future<void> shareToTelegram() async {
    if (!_ensureReferralReady()) return;
    final String encodedFull = Uri.encodeComponent(telegramMessage);
    final String encodedShort = Uri.encodeComponent(telegramShortText);
    final String encodedUrl = Uri.encodeComponent(inviteUrl);
    await _launchSocialLink(
      appSchemeUrl: 'tg://msg?text=$encodedFull',
      webFallbackUrl:
      'https://t.me/share/url?url=$encodedUrl&text=$encodedShort',
    );
  }

  Future<void> shareToLinkedIn() async {
    if (!_ensureReferralReady()) return;
    await Clipboard.setData(ClipboardData(text: linkedinMessage));
    Get.snackbar(
      'Copied!',
      'LinkedIn post text copied! Paste if not auto-filled.',
      snackPosition: SnackPosition.BOTTOM,
    );

    final String encodedText = Uri.encodeComponent(linkedinMessage);
    final String encodedUrl = Uri.encodeComponent(inviteUrl);

    await _launchSocialLink(
      appSchemeUrl:
      'https://www.linkedin.com/feed/?shareActive=true&text=$encodedText',
      webFallbackUrl:
      'https://www.linkedin.com/sharing/share-offsite/?url=$encodedUrl',
    );
  }

  Future<void> shareToInstagram() async {
    if (!_ensureReferralReady()) return;
    await Clipboard.setData(ClipboardData(text: instagramMessage));
    Get.snackbar(
      'Copied!',
      'Instagram message copied! Paste it in your chat or story.',
      snackPosition: SnackPosition.BOTTOM,
    );

    await _launchSocialLink(
      appSchemeUrl: 'instagram://app',
      webFallbackUrl: 'https://www.instagram.com/',
    );
  }

  Future<void> shareToSnapchat() async {
    if (!_ensureReferralReady()) return;
    await Clipboard.setData(ClipboardData(text: snapchatMessage));
    Get.snackbar(
      'Copied!',
      'Snapchat message copied! Paste it on Snapchat.',
      snackPosition: SnackPosition.BOTTOM,
    );

    await _launchSocialLink(
      appSchemeUrl: 'snapchat://',
      webFallbackUrl: 'https://www.snapchat.com/',
    );
  }

  Future<void> shareViaSMS() async {
    if (!_ensureReferralReady()) return;
    final Uri smsUri = Uri.parse(
      'sms:?body=${Uri.encodeComponent(smsMessage)}',
    );

    try {
      final bool launched = await launchUrl(
        smsUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        Get.snackbar('Error', 'Unable to open SMS app');
      }
    } catch (e) {
      Get.snackbar('Error', 'Could not launch SMS app');
    }
  }

  @override
  void onClose() {
    _refCodeDispose?.call();
    _refLinkDispose?.call();
    super.onClose();
  }
}