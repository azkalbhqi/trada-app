import 'dart:async';
import '../models/models.dart';
import 'api_client.dart';
import 'notification_service.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final ApiClient _api = ApiClient.instance;

  Future<AuthUser?> getStoredUser() async {
    final map = await _api.getCachedUserMap();
    if (map == null) return null;
    return AuthUser.fromJson(map);
  }

  /// Attempts auto-login on app launch:
  /// 1. Uses existing access_token via GET /auth/me (ApiClient auto-refreshes if 401).
  /// 2. If only refresh_token exists, refreshes first then loads /auth/me.
  /// 3. Falls back to cached user if offline while tokens exist.
  Future<AuthUser?> tryAutoLogin() async {
    final accessToken = await _api.getAccessToken();
    final refreshToken = await _api.getRefreshToken();

    if ((accessToken == null || accessToken.isEmpty) &&
        (refreshToken == null || refreshToken.isEmpty)) {
      return null;
    }

    if (accessToken == null || accessToken.isEmpty) {
      final ok = await _api.refreshAccessToken();
      if (!ok) {
        await _api.clearSession();
        return null;
      }
    }

    try {
      return await getMe();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _api.clearSession();
        return null;
      }
      // Network/offline fallback: keep user logged in with cached profile if tokens exist
      return await getStoredUser();
    } catch (_) {
      return await getStoredUser();
    }
  }

  Future<AuthUser> login(String email, String password) async {
    final res = await _api.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
      skipAuthRefresh: true,
    ) as Map<String, dynamic>;

    final data = res['data'] as Map<String, dynamic>? ?? {};
    final session = data['session'] as Map<String, dynamic>?;
    final userMap = data['user'] as Map<String, dynamic>?;

    if (session?['access_token'] == null || userMap == null) {
      throw ApiException('Invalid authentication response from server.');
    }

    await _api.saveSession(
      accessToken: session!['access_token']?.toString(),
      refreshToken: session['refresh_token']?.toString(),
      userMap: userMap,
    );
    unawaited(NotificationService.instance.syncTokenWithBackend());

    return AuthUser.fromJson(userMap);
  }

  Future<({AuthUser? user, bool hasSession, String message})> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final res = await _api.post(
      '/auth/register',
      body: {
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
      },
      skipAuthRefresh: true,
    ) as Map<String, dynamic>;

    final data = res['data'] as Map<String, dynamic>? ?? {};
    final session = data['session'] as Map<String, dynamic>?;
    final userMap = data['user'] as Map<String, dynamic>?;

    final hasSession = session != null && session['access_token'] != null;
    if (hasSession && userMap != null) {
      await _api.saveSession(
        accessToken: session['access_token']?.toString(),
        refreshToken: session['refresh_token']?.toString(),
        userMap: userMap,
      );
      unawaited(NotificationService.instance.syncTokenWithBackend());
    }

    return (
      user: userMap != null ? AuthUser.fromJson(userMap) : null,
      hasSession: hasSession,
      message: res['message']?.toString() ?? 'Registration successful.',
    );
  }

  Future<AuthUser> getMe() async {
    final res = await _api.get('/auth/me', forceRefresh: true)
        as Map<String, dynamic>;
    final data = res['data'] as Map<String, dynamic>? ?? {};
    final userMap = data['user'] as Map<String, dynamic>?;
    if (userMap == null) {
      throw ApiException('User profile missing from response.');
    }
    await _api.saveSession(userMap: userMap);
    unawaited(NotificationService.instance.syncTokenWithBackend());
    return AuthUser.fromJson(userMap);
  }

  Future<void> logout() async {
    await NotificationService.instance.unregisterFromBackend();
    try {
      await _api.post('/auth/logout', skipAuthRefresh: true);
    } catch (_) {
      // Clear local session regardless of network errors
    } finally {
      await _api.clearSession();
    }
  }
}
