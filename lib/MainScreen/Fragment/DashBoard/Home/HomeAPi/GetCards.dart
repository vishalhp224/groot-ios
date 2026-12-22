import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/utility/ColorCode.dart';
import '../HomeController.dart';

bool _parseHomeHideFlag(dynamic raw) {
  if (raw is bool) return raw;
  if (raw is num) return raw == 1;
  final String s = (raw ?? '').toString().toLowerCase().trim();
  return s == 'true' || s == '1' || s == 'yes';
}

Future<void> getCards(
    HomeController controller, {
      bool autoSelectFirstCard = true,
    }) async {
  debugPrint('Calling a Get card api');
  final Stopwatch stopwatch = Stopwatch();

  try {
    final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());

    String token = await api.getSavedAccessToken();
    if (token.isEmpty) {
      token = controller.storage.read('accessToken')?.toString() ?? '';
    }

    if (token.isEmpty) {
      debugPrint('ERROR: accessToken not found');
      return;
    }

    final Map<String, dynamic> body = {};
    stopwatch.start();

    final dynamic response = await api.apiJsonRequestGet(
      body,
      api.GetCard,
      token,
    );

    stopwatch.stop();
    if (controller.isControllerDisposed) return;

    List<dynamic>? visibleList;
    List<dynamic> hiddenList = [];

    if (response is List) {
      visibleList = response;
    } else if (response is Map) {
      final int statusCode =
          int.tryParse('${response['statusCode'] ?? 0}') ?? 0;

      // Support both root-level response and nested `data` wrapper
      final Map<String, dynamic> payload = response['data'] is Map
          ? Map<String, dynamic>.from(response['data'] as Map)
          : Map<String, dynamic>.from(response);

      final dynamic rawVisible = payload['visiableCard'] ??
          payload['visibleCard'] ??
          payload['visiableCards'] ??
          payload['visibleCards'];

      final dynamic rawHidden = payload['hideCard'] ??
          payload['hideCards'] ??
          payload['hiddenCard'] ??
          payload['hiddenCards'];

      final bool hasSplitLists = rawVisible is List || rawHidden is List;

      final bool isOk = statusCode == 200 ||
          statusCode == 201 ||
          (statusCode == 0 && (hasSplitLists || response['data'] is List));

      if (!isOk) {
        debugPrint('API ERROR: ${response['message']}');
        return;
      }

      if (rawVisible is List) {
        visibleList = rawVisible;
      } else if (response['data'] is List) {
        visibleList = response['data'] as List;
      } else if (hasSplitLists) {
        visibleList = [];
      }

      if (rawHidden is List) {
        hiddenList = rawHidden;
      }
    }

    if (visibleList == null) {
      debugPrint('ERROR: response data is not a List');
      return;
    }

    final Set<String> storedHiddenIds = controller.readHiddenCardIds();
    final List<Map<String, dynamic>> apiCards = [];
    final Set<String> reconciledHiddenIds = {...storedHiddenIds};

    // Track IDs returned inside hideCard so HomeView never renders them
    for (final dynamic hiddenItem in hiddenList) {
      if (hiddenItem is! Map) continue;
      final Map<String, dynamic> hiddenMap =
      Map<String, dynamic>.from(hiddenItem);
      final String hiddenId = controller.getCardId(hiddenMap);
      if (hiddenId.isEmpty) continue;

      controller.markServerConfirmedHideState(hiddenId, true);
      final Map<String, bool> freshOverrides =
      controller.readLocalHideOverrides();
      if (freshOverrides[hiddenId] != false) {
        reconciledHiddenIds.add(hiddenId);
      } else {
        reconciledHiddenIds.remove(hiddenId);
      }
    }

    // Parse visible cards from visiableCard
    for (final dynamic item in visibleList) {
      if (item is! Map) continue;

      final Map<String, dynamic> cardData = Map<String, dynamic>.from(item);
      final String cardId = controller.getCardId(cardData);
      if (cardId.isEmpty) continue;

      final String cardName = (cardData['cardName'] ??
          cardData['title'] ??
          cardData['name'] ??
          'My Card')
          .toString()
          .trim();

      bool hasExplicitHide = false;
      dynamic rawHide;
      for (final key in const [
        'isHide',
        'is_hide',
        'isHidden',
        'is_hidden',
        'hidden',
      ]) {
        if (cardData.containsKey(key) &&
            cardData[key] != null &&
            cardData[key].toString().trim().isNotEmpty) {
          hasExplicitHide = true;
          rawHide = cardData[key];
          break;
        }
      }

      if (hasExplicitHide) {
        final bool serverIsHide = _parseHomeHideFlag(rawHide);
        controller.markServerConfirmedHideState(cardId, serverIsHide);
      } else {
        // Returned inside visiableCard -> confirmed visible on server
        controller.markServerConfirmedHideState(cardId, false);
      }

      final Map<String, bool> freshOverrides =
      controller.readLocalHideOverrides();

      final bool isHide;
      if (freshOverrides.containsKey(cardId)) {
        isHide = freshOverrides[cardId]!;
      } else if (hasExplicitHide) {
        isHide = _parseHomeHideFlag(rawHide);
      } else {
        isHide = false;
      }

      if (isHide) {
        reconciledHiddenIds.add(cardId);
        continue;
      } else {
        reconciledHiddenIds.remove(cardId);
      }

      final double amount = controller.parseAmount(
        cardData['availableAmount'] ?? cardData['amount'] ?? 0,
      );

      final Map<String, dynamic> normalized =
      Map<String, dynamic>.from(cardData);
      normalized['id'] = cardId;
      normalized['cardId'] = cardId;
      normalized['cardName'] = cardName;
      normalized['title'] = cardName;
      normalized['name'] = cardName;
      normalized['availableAmount'] = amount;
      normalized['amount'] = amount;
      normalized['isHide'] = false;
      normalized['_hasServerHideFlag'] = hasExplicitHide;
      normalized['type'] = cardData['type'] ?? 'api';
      normalized['color'] = ColorCode.blue;
      normalized['icon'] = Icons.account_balance_wallet;
      normalized['slanted'] = true;

      apiCards.add(normalized);
    }

    await controller.storage.write(
      'hiddenCardIds',
      reconciledHiddenIds.toList(),
    );
    if (controller.isControllerDisposed) return;

    final List<Map<String, dynamic>> existingCards =
    controller.balanceCards.where((card) {
      final String id = controller.getCardId(card);
      final bool cardHidden = controller.shouldHideCard(
        card,
        hiddenIds: reconciledHiddenIds,
      );
      return card['type'] != 'api' &&
          !cardHidden &&
          (id.isEmpty || !apiCards.any((a) => a['id'] == id));
    }).toList();

    bool isDefaultCard(Map<String, dynamic> card) {
      final String name =
      (card['cardName'] ?? card['title'] ?? card['name'] ?? '')
          .toString()
          .toLowerCase()
          .trim();
      final dynamic isDefault =
          card['isDefault'] ?? card['is_default'] ?? card['default'];

      return isDefault == true ||
          isDefault == 1 ||
          isDefault?.toString() == '1' ||
          isDefault?.toString().toLowerCase() == 'true' ||
          name == 'default card' ||
          name == 'default';
    }

    final List<Map<String, dynamic>> defaultCards =
    existingCards.where(isDefaultCard).toList();
    final List<Map<String, dynamic>> otherCards =
    existingCards.where((card) => !isDefaultCard(card)).toList();

    final Set<String> serverCardNames = apiCards
        .map((card) => (card['cardName'] ?? '').toString().trim().toLowerCase())
        .toSet();

    final List<Map<String, dynamic>> uniqueOtherCards = otherCards.where((card) {
      final String name =
      (card['cardName'] ?? card['title'] ?? card['name'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      return !serverCardNames.contains(name);
    }).toList();

    controller.balanceCards.assignAll([
      ...defaultCards,
      ...uniqueOtherCards,
      ...apiCards,
    ]);

    controller.syncCardsOrderAndVisibility();
    controller.update();

    if (autoSelectFirstCard) {
      controller.onCardsLoaded();
    }
  } catch (e, stackTrace) {
    if (stopwatch.isRunning) stopwatch.stop();
    debugPrint('GET CARD API ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
  } finally {
    if (!controller.isControllerDisposed) {
      controller.isCardsLoading = false;
      controller.update();
    }
  }
}