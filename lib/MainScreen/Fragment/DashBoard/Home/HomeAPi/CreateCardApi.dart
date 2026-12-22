/*
import 'package:flutter/cupertino.dart';
import 'package:get_storage/get_storage.dart';

import '../../../../../APi/Api.dart';
import '../../../../../utility/Utils.dart';
import '../HomeController.dart';

Future<Map<String, dynamic>?> CreateCArdApi(
  BuildContext context,
  HomeController controller,
  String cardName,
) async {
  final Api api = Api();
  final storage = GetStorage();

  final String name = cardName.trim();
  if (name.isEmpty) {
    Utils.showToast('Please enter a card name.', context);
    return null;
  }
  final String token = storage.read('accessToken')?.toString() ?? '';
  if (token.isEmpty) {
    Utils.showToast('Token not found. Please log in again.', context);
    return null;
  }
  final Map<String, dynamic> body = {'cardName': name};
  try {
    print('CREATE CARD URL: ${api.CreateCard}');
    print('CREATE CARD BODY: $body');
    final dynamic apiResponse = await api.apiJsonRequest(
      body,
      api.CreateCard,
      token,
    );

    print('CREATE CARD RESPONSE: $apiResponse');

    if (apiResponse == null || apiResponse is! Map) {
      Utils.showToast('Invalid response from server.', context);
      return null;
    }

    final Map<String, dynamic> result = Map<String, dynamic>.from(apiResponse);

    final int? statusCode = int.tryParse('${result['statusCode'] ?? ''}');

    final dynamic message = result['message'];

    if (statusCode == 200 || statusCode == 201) {
      Utils.showToast(
        message is String ? message : 'Card created successfully.',
        context,
      );

      return result;
    }

    Utils.showToast(
      message is List
          ? message.join(', ')
          : message?.toString() ?? 'Failed to create card.',
      context,
    );

    return null;
  } catch (e) {
    debugPrint('Create Card API error: $e');

    Utils.showToast('Failed to create card. Please try again.', context);

    return null;
  }
}
*/
