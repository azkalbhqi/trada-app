class AppConfig {
  AppConfig._();

  static const String _envApiUrl = String.fromEnvironment('API_URL');

  static const String defaultInfoImage =
      'https://rykslskqmsjkxpywegii.supabase.co/storage/v1/object/public/default/TRADA.png';

  static String get platformDefaultUrl {
    if (_envApiUrl.isNotEmpty) {
      return _envApiUrl.replaceAll(RegExp(r'/+$'), '');
    }
    return 'https://trada-backend-lime.vercel.app';
  }

  static Future<String> getApiBaseUrl() async {
    return platformDefaultUrl;
  }
}
