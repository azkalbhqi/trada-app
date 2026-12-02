import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  AppConfig._();

  static const String _prefApiUrlKey = 'trada_api_base_url';
  static const String _envApiUrl = String.fromEnvironment('API_URL');

  static const String defaultInfoImage =
      'https://rykslskqmsjkxpywegii.supabase.co/storage/v1/object/public/default/TRADA.png';

  static String get platformDefaultUrl {
    if (_envApiUrl.isNotEmpty) {
      return _envApiUrl.replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }

  static Future<String> getApiBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefApiUrlKey);
    if (saved != null && saved.trim().isNotEmpty) {
      return saved.trim().replaceAll(RegExp(r'/+$'), '');
    }
    return platformDefaultUrl;
  }

  static Future<void> setApiBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) {
      await prefs.remove(_prefApiUrlKey);
    } else {
      await prefs.setString(_prefApiUrlKey, trimmed);
    }
  }
}
