import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:groot/APi/Api.dart';
import '../ManageCardController.dart';

bool _parseManageHideFlag(dynamic raw) {
  if (raw is bool) return raw;
  if (raw is num) return raw == 1;
  final String s = (raw ?? '').toString().toLowerCase().trim();
  return s == 'true' || s == '1' || s == 'yes';
}

({Map<String, dynamic> card, bool isHide})? _normalizeManageCard(
    dynamic item, {
      required bool defaultIsHide,
      required bool fromSplitArray,
    }) {
  if (item is! Map) return null;

  final Map<String, dynamic> cardMap = Map<String, dynamic>.from(item);
  final String rawAmount =
  (cardMap['availableAmount'] ?? cardMap['amount'] ?? '0')
      .toString()
      .replaceAll(RegExp(r'[₹$€£,\+\s]'), '')
      .trim();
  final double parsedAmount = double.tryParse(rawAmount) ?? 0.0;

  final String cardId = (cardMap['id'] ??
      cardMap['_id'] ??
      cardMap['cardId'] ??
      cardMap['card_id'] ??
      '')
      .toString()
      .trim();

  final String title =
  (cardMap['cardName'] ?? cardMap['title'] ?? cardMap['name'] ?? 'My Card')
      .toString()
      .trim();

  cardMap['id'] = cardId;
  cardMap['cardId'] = cardId;
  cardMap['cardName'] = title;
  cardMap['title'] = title;
  cardMap['name'] = title;
  cardMap['availableAmount'] = parsedAmount.toStringAsFixed(2);
  cardMap['amount'] = parsedAmount;

  bool hasHideFlag = false;
  dynamic rawHide;
  for (final key in const [
    'isHide',
    'is_hide',
    'isHidden',
    'is_hidden',
    'hidden',
  ]) {
    if (cardMap.containsKey(key) &&
        cardMap[key] != null &&
        cardMap[key].toString().trim().isNotEmpty) {
      hasHideFlag = true;
      rawHide = cardMap[key];
      break;
    }
  }

  final bool isHide =
  hasHideFlag ? _parseManageHideFlag(rawHide) : defaultIsHide;

  cardMap['_hasServerHideFlag'] = hasHideFlag || fromSplitArray;
  if (hasHideFlag || fromSplitArray) {
    cardMap['isHide'] = isHide;
  }

  return (card: cardMap, isHide: isHide);
}

Future<void> getCardsApi(ManageCardController controller) async {
  final Api api = Get.isRegistered<Api>() ? Get.find<Api>() : Get.put(Api());

  final String endpoint = api.GetCard.trim().isNotEmpty
      ? api.GetCard.trim()
      : '/user-dashboard/card';
  final String requestPath = endpoint.startsWith('http')
      ? endpoint
      : (endpoint.startsWith('/') ? endpoint : '/$endpoint');

  final String token = await api.getSavedAccessToken();
  final String refreshToken = await api.getSavedRefreshToken();

  if (token.isEmpty && refreshToken.isEmpty) {
    debugPrint('GET CARDS ERROR: Both access and refresh tokens are empty!');
    return;
  }
  try {
    final Response response = await api.dio.get(
      requestPath,
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty)
            'Authorization':
            token.startsWith('Bearer ') ? token : 'Bearer $token',
        },
      ),
    );
    debugPrint('GET CARDS RAW RESPONSE: ${response.data}');
    if (response.statusCode != 200 && response.statusCode != 201) {
      debugPrint('GET CARDS ERROR: Non-success status ${response.statusCode}');
      return;
    }

    dynamic parsed = response.data;
    if (parsed is String && parsed.trim().isNotEmpty) {
      try {
        parsed = jsonDecode(parsed);
      } catch (_) {}
    }

    final List<Map<String, dynamic>> visibleCards = [];
    final List<Map<String, dynamic>> hiddenCards = [];

    if (parsed is List) {
      for (final item in parsed) {
        final result = _normalizeManageCard(
          item,
          defaultIsHide: false,
          fromSplitArray: false,
        );
        if (result == null) continue;
        if (result.isHide) {
          hiddenCards.add(result.card);
        } else {
          visibleCards.add(result.card);
        }
      }
    } else if (parsed is Map) {
      final Map<String, dynamic> rootMap = Map<String, dynamic>.from(parsed);
      final Map<String, dynamic> payload = rootMap['data'] is Map
          ? Map<String, dynamic>.from(rootMap['data'] as Map)
          : rootMap;

      final dynamic rawVisible = payload['visiableCard'] ??
          payload['visibleCard'] ??
          payload['visiableCards'] ??
          payload['visibleCards'];

      final dynamic rawHidden = payload['hideCard'] ??
          payload['hideCards'] ??
          payload['hiddenCard'] ??
          payload['hiddenCards'];

      if (rawVisible is List || rawHidden is List) {
        if (rawVisible is List) {
          for (final item in rawVisible) {
            final result = _normalizeManageCard(
              item,
              defaultIsHide: false,
              fromSplitArray: true,
            );
            if (result == null) continue;
            if (result.isHide) {
              hiddenCards.add(result.card);
            } else {
              visibleCards.add(result.card);
            }
          }
        }

        if (rawHidden is List) {
          for (final item in rawHidden) {
            final result = _normalizeManageCard(
              item,
              defaultIsHide: true,
              fromSplitArray: true,
            );
            if (result == null) continue;
            hiddenCards.add(result.card);
          }
        }
      } else {
        final dynamic listCandidate =
            rootMap['data'] ?? rootMap['cards'] ?? rootMap['cardList'];
        if (listCandidate is! List) {
          debugPrint(
            'GET CARDS ERROR: Unexpected response type ${parsed.runtimeType}',
          );
          return;
        }

        for (final item in listCandidate) {
          final result = _normalizeManageCard(
            item,
            defaultIsHide: false,
            fromSplitArray: false,
          );
          if (result == null) continue;
          if (result.isHide) {
            hiddenCards.add(result.card);
          } else {
            visibleCards.add(result.card);
          }
        }
      }
    } else {
      debugPrint(
        'GET CARDS ERROR: Unexpected response type ${parsed.runtimeType}',
      );
      return;
    }

    controller.balanceCards = visibleCards;
    controller.hiddenCards = hiddenCards;
  } on DioException catch (dioErr) {
    debugPrint('GET CARDS DIO ERROR: ${dioErr.type} - ${dioErr.message}');
  } catch (e) {
    debugPrint('GET CARDS ERROR: $e');
  }
}