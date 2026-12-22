import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';

class PrivacyPolicyController extends GetxController {
  bool isLoading = false;
  String errorMessage = '';

  String title = 'Privacy Policy for Groot';
  String effectiveDate = 'December 22, 2026';
  String lastUpdated = 'December 22, 2026';
  String intro =
      'Thank you for using Groot ("we," "our," or "us"). Groot is a personal income and expense tracking mobile application operated by Vayon labs. This Privacy Policy explains how we collect, use, store, and protect your information when you use our mobile application.';
  String copyright = '© 2026 Groot. All rights reserved.';

 List<dynamic> sections = [];
  Map<String, String> contact = {
    'appName': 'Groot',
    'developer': 'Vayon labs',
    'email': 'support@grootapp.com',
    'website': 'https://grootapp.com',
  };

  @override
  void onInit() {
    super.onInit();
    fetchPrivacyPolicyFromFirestore();
    // Or if using your REST API:
    // fetchPrivacyPolicyFromApi();
  }

  /// Option A: Fetch from Cloud Firestore (`app_content/privacy_policy`)
  Future<void> fetchPrivacyPolicyFromFirestore() async {
    try {
      isLoading = true;
      errorMessage = '';
      update();

      final doc = await FirebaseFirestore.instance
          .collection('app_content')
          .doc('privacy_policy')
          .get();

      if (doc.exists && doc.data() != null) {
        _parsePrivacyData(doc.data()!);
      }
    } catch (e) {
      errorMessage = 'Failed to load Privacy Policy: $e';
    } finally {
      isLoading = false;
      update();
    }
  }

  /// Option B: Fetch from REST API using Dio
  Future<void> fetchPrivacyPolicyFromApi() async {
    try {
      isLoading = true;
      errorMessage = '';
      update();

      final dio = Dio();
      final response = await dio.get('https://your-api-domain.com/api/privacy-policy');

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> data = response.data is Map<String, dynamic>
            ? response.data
            : Map<String, dynamic>.from(response.data['data'] ?? {});
        _parsePrivacyData(data);
      }
    } catch (e) {
      errorMessage = 'Failed to load Privacy Policy: $e';
    } finally {
      isLoading = false;
      update();
    }
  }

  void _parsePrivacyData(Map<String, dynamic> data) {
    title = data['title']?.toString() ?? title;
    effectiveDate = data['effectiveDate']?.toString() ?? effectiveDate;
    lastUpdated = data['lastUpdated']?.toString() ?? lastUpdated;
    intro = data['intro']?.toString() ?? intro;
    copyright = data['copyright']?.toString() ?? copyright;

    if (data['sections'] is List) {
      sections = (data['sections'] as List).map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        final rawBullets = map['bullets'] is List ? map['bullets'] as List : [];
        final parsedBullets = rawBullets
            .map((b) => Map<String, String>.from(
          (b as Map).map((k, v) => MapEntry(k.toString(), v.toString())),
        ))
            .toList();

        return {
          'number': map['number']?.toString() ?? '',
          'title': map['title']?.toString() ?? '',
          'description': map['description']?.toString() ?? '',
          'bullets': parsedBullets,
        };
      }).toList();
    }

    if (data['contact'] is Map) {
      final rawContact = Map<String, dynamic>.from(data['contact'] as Map);
      contact = {
        'appName': rawContact['appName']?.toString() ?? 'Groot',
        'developer': rawContact['developer']?.toString() ?? 'Vayon labs',
        'email': rawContact['email']?.toString() ?? 'support@grootapp.com',
        'website': rawContact['website']?.toString() ?? 'https://grootapp.com',
      };
    }
  }
}