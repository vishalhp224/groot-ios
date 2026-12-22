import 'package:flutter/material.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/Services/NotificationService.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../HomeController.dart';

bool _isCardHidden(Map<String, dynamic> card) {
  final dynamic raw = card['isHide'] ??
      card['is_hide'] ??
      card['isHidden'] ??
      card['is_hidden'] ??
      card['hidden'];
  if (raw is bool) return raw;
  if (raw is num) return raw == 1;
  final String s = (raw ?? '').toString().toLowerCase().trim();
  return s == 'true' || s == '1' || s == 'yes';
}

Future<void> getDashboardCards(HomeController controller) async {
  debugPrint('DASHBOARD API START');
  if (controller.isDashboardLoading) {
    debugPrint('STOP: Dashboard API is already loading');
    return;
  }
  controller.isDashboardLoading = true;
  controller.update();
  try {
    final Api api = Api();
    final String token =
        controller.storage.read('accessToken')?.toString() ?? '';
    if (token.isEmpty) {
      debugPrint('ERROR: accessToken is missing from storage');
      return;
    }

    final Map<String, dynamic> body = {};

    debugPrint('Endpoint: ${api.Home}');
    debugPrint('Request body: $body');

    final dynamic response =
    await api.apiJsonRequestGet(body, api.Home, token);

    debugPrint('Response type: ${response.runtimeType}');
    debugPrint('Response: $response');

    if (response is! Map) {
      debugPrint('ERROR: Response is not a Map');
      return;
    }

    final int statusCode =
        int.tryParse('${response['statusCode'] ?? 0}') ?? 0;

    if (statusCode != 200) {
      debugPrint('ERROR: ${response['message']}');
      return;
    }

    final dynamic data = response['data'];

    if (data is! Map) {
      debugPrint('ERROR: response[data] is not a Map');
      return;
    }

    controller.firstName = data['firstName']?.toString() ?? '';
    controller.lastName = data['lastName']?.toString() ?? '';
    controller.userEmail =
        data['email']?.toString() ?? controller.userEmail;

    controller.userName =
        '${controller.firstName} ${controller.lastName}'.trim();

    final String referralCode =
    (data['referralCode'] ?? '').toString().trim();
    final String referralLink =
    (data['referralLink'] ?? '').toString().trim();
    final int rewardPoints =
        int.tryParse('${data['rewardPoints'] ?? 0}') ?? 0;

    await controller.storage.write('firstName', controller.firstName);
    await controller.storage.write('lastName', controller.lastName);
    await controller.storage.write('fullName', controller.userName);
    await controller.storage.write('userEmail', controller.userEmail);
    await controller.storage.write('referralCode', referralCode);
    await controller.storage.write('referralLink', referralLink);
    await controller.storage.write('rewardPoints', rewardPoints);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('referralCode', referralCode);
    await prefs.setString('referralLink', referralLink);
    await prefs.setInt('rewardPoints', rewardPoints);

    debugPrint('First Name: ${controller.firstName}');
    debugPrint('Last Name: ${controller.lastName}');
    debugPrint('Full Name: ${controller.userName}');
    debugPrint('Referral Code: $referralCode');
    debugPrint('Referral Link: $referralLink');

    final String backendUserId = (data['id'] ?? '').toString().trim();
    final String cleanReferralCode = referralCode.toUpperCase();
    if (backendUserId.isNotEmpty) {
      await controller.storage.write('backendUserId', backendUserId);
      NotificationService.saveUserToken(explicitUserId: backendUserId);
    }
    if (cleanReferralCode.isNotEmpty) {
      await controller.storage.write('myReferralCode', cleanReferralCode);
      NotificationService.startListeningForReferrals(cleanReferralCode);
    }

    final dynamic cardsData = data['cards'];

    if (cardsData is! List) {
      debugPrint('ERROR: data[cards] is not a List');
      return;
    }

    debugPrint('Number of server cards: ${cardsData.length}');

    final dynamic rawHidden = controller.storage.read('hiddenCardIds');
    final Set<String> hiddenIds = rawHidden is List
        ? rawHidden
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        : <String>{};

    for (final dynamic item in cardsData) {
      if (item is! Map) {
        debugPrint('SKIP: Card item is not a Map');
        continue;
      }

      final Map<String, dynamic> cardData = Map<String, dynamic>.from(item);

      final String cardId = cardData['id']?.toString().trim() ?? '';
      final String cardName =
          cardData['cardName']?.toString() ?? 'My Card';

      if (cardId.isEmpty) {
        debugPrint('SKIP: Server card has no ID');
        continue;
      }

      final bool hasExplicitHide = cardData.containsKey('isHide') ||
          cardData.containsKey('is_hide') ||
          cardData.containsKey('isHidden') ||
          cardData.containsKey('is_hidden') ||
          cardData.containsKey('hidden');
      final bool isHiddenCard = hasExplicitHide
          ? _isCardHidden(cardData)
          : hiddenIds.contains(cardId);

      if (hasExplicitHide) {
        if (isHiddenCard) {
          hiddenIds.add(cardId);
        } else {
          hiddenIds.remove(cardId);
        }
      }

      if (isHiddenCard) {
        controller.balanceCards.removeWhere(
              (card) =>
          card['id']?.toString().trim() == cardId ||
              card['cardId']?.toString().trim() == cardId,
        );
        debugPrint('SKIP hidden card on Dashboard: $cardName ($cardId)');
        continue;
      }
      final double amount = controller.parseAmount(
        cardData['availableAmount'] ?? 0,
      );

      final Map<String, dynamic> apiCard = {
        'id': cardId,
        'cardId': cardId,
        'cardName': cardName,
        'title': cardName,
        'name': cardName,
        'availableAmount': amount,
        'amount': amount,
        'isHide': false,
        'type': 'api',
        'color': ColorCode.blue,
        'icon': Icons.account_balance_wallet,
        'slanted': true,
      };

      final int existingIndex = controller.balanceCards.indexWhere(
            (card) =>
        card['type'] == 'api' && card['id']?.toString().trim() == cardId,
      );

      if (existingIndex >= 0) {
        controller.balanceCards[existingIndex] = apiCard;
        debugPrint('Updated existing API card: $cardName');
      } else {
        controller.balanceCards.add(apiCard);
        debugPrint('Added new API card: $cardName');
      }
    }

    controller.balanceCards.removeWhere((card) {
      final String id = controller.getCardId(card);
      return _isCardHidden(card) || (id.isNotEmpty && hiddenIds.contains(id));
    });
    if (controller.balanceCards.isEmpty) {
      controller.selectedCardIndex = 0;
      controller.selectedCardId = '';
    } else if (controller.selectedCardIndex >= controller.balanceCards.length) {
      controller.selectedCardIndex = controller.balanceCards.length - 1;
      controller.selectedCardId = controller
          .getCardId(controller.balanceCards[controller.selectedCardIndex]);
    }

    debugPrint(
      'Total balanceCards: ${controller.balanceCards.length}',
    );
    debugPrint('Dashboard profile and cards loaded successfully.');
  } catch (e, stackTrace) {
    debugPrint('DASHBOARD API EXCEPTION: $e');
    debugPrintStack(stackTrace: stackTrace);
  } finally {
    controller.isDashboardLoading = false;
    controller.update();
    debugPrint('Dashboard loading finished.');
  }
}