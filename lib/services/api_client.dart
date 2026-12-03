import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const String _accessTokenKey = 'trada_access_token';
  static const String _refreshTokenKey = 'trada_refresh_token';
  static const String _userJsonKey = 'trada_user_json';

  final Map<String, ({dynamic data, DateTime expiresAt})> _getCache = {};
  Future<bool>? _refreshInFlight;

  void Function()? onUnauthorized;

  Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  Future<Map<String, dynamic>?> getCachedUserMap() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userJsonKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession({
    String? accessToken,
    String? refreshToken,
    Map<String, dynamic>? userMap,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (accessToken != null && accessToken.isNotEmpty) {
      await prefs.setString(_accessTokenKey, accessToken);
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await prefs.setString(_refreshTokenKey, refreshToken);
    }
    if (userMap != null) {
      await prefs.setString(_userJsonKey, jsonEncode(userMap));
    }
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userJsonKey);
    _getCache.clear();
  }

  void clearCache() => _getCache.clear();

  Future<bool> refreshAccessToken() {
    if (_refreshInFlight != null) {
      return _refreshInFlight!;
    }
    _refreshInFlight = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    return _refreshInFlight!;
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final baseUrl = await AppConfig.getApiBaseUrl();
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/refresh'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode < 200 || res.statusCode >= 300) {
        return false;
      }

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      final session = data?['session'] as Map<String, dynamic>?;
      final user = data?['user'] as Map<String, dynamic>?;

      final newAccess = session?['access_token']?.toString();
      final newRefresh = session?['refresh_token']?.toString();
      if (newAccess == null || newAccess.isEmpty) {
        return false;
      }

      await saveSession(
        accessToken: newAccess,
        refreshToken: newRefresh ?? refreshToken,
        userMap: user,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? params,
    bool forceRefresh = false,
  }) =>
      request('GET', endpoint, params: params, forceRefresh: forceRefresh);

  Future<dynamic> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool skipAuthRefresh = false,
  }) =>
      request(
        'POST',
        endpoint,
        body: body,
        skipAuthRefresh: skipAuthRefresh,
      );

  Future<dynamic> delete(
    String endpoint, {
    Map<String, dynamic>? body,
    bool skipAuthRefresh = false,
  }) =>
      request(
        'DELETE',
        endpoint,
        body: body,
        skipAuthRefresh: skipAuthRefresh,
      );

  Future<dynamic> request(
    String method,
    String endpoint, {
    Map<String, String>? params,
    Map<String, dynamic>? body,
    bool forceRefresh = false,
    bool skipAuthRefresh = false,
    bool isRetry = false,
  }) async {
    final baseUrl = await AppConfig.getApiBaseUrl();
    var uri = Uri.parse('$baseUrl$endpoint');
    if (params != null && params.isNotEmpty) {
      final clean = <String, String>{};
      params.forEach((k, v) {
        if (v.isNotEmpty) clean[k] = v;
      });
      if (clean.isNotEmpty) {
        uri = uri.replace(queryParameters: clean);
      }
    }

    final isGet = method.toUpperCase() == 'GET';
    final cacheKey = uri.toString();
    if (isGet && !forceRefresh) {
      final cached = _getCache[cacheKey];
      if (cached != null && cached.expiresAt.isAfter(DateTime.now())) {
        return cached.data;
      }
    } else if (!isGet) {
      _getCache.clear();
    }

    final token = await getAccessToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    late http.Response res;
    try {
      final encodedBody = body != null ? jsonEncode(body) : null;
      switch (method.toUpperCase()) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 20));
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 20));
          break;
        case 'DELETE':
          res = await http
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 20));
          break;
        default:
          res = await http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 20));
      }
    } on TimeoutException {
      throw ApiException('Request timed out. Check your backend connection.');
    } catch (e) {
      throw ApiException('Unable to reach server: $e');
    }

    if (res.statusCode == 401 && !skipAuthRefresh && !isRetry) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        return request(
          method,
          endpoint,
          params: params,
          body: body,
          forceRefresh: forceRefresh,
          skipAuthRefresh: true,
          isRetry: true,
        );
      } else {
        await clearSession();
        onUnauthorized?.call();
      }
    }

    Map<String, dynamic>? decoded;
    try {
      final parsed = jsonDecode(res.body);
      if (parsed is Map<String, dynamic>) {
        decoded = parsed;
      }
    } catch (_) {}

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = decoded?['message']?.toString() ??
          'API Error (${res.statusCode})';
      throw ApiException(msg, statusCode: res.statusCode);
    }

    if (isGet) {
      _getCache[cacheKey] = (
        data: decoded ?? res.body,
        expiresAt: DateTime.now().add(const Duration(seconds: 15)),
      );
    }

    return decoded;
  }
}
