// lib/services/auth_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // Update with your server IP or domain:
  static const String baseUrl = 'http://192.168.74.232:8000';

  static String? accessToken;
  static String? refreshToken;
  static String? currentUserRole;
  static String? currentUsername;

  /// 1. LOAD SAVED SESSION FROM PHONE STORAGE ON APP START
  static Future<bool> loadSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    accessToken = prefs.getString('access_token');
    refreshToken = prefs.getString('refresh_token');
    currentUserRole = prefs.getString('user_role');
    currentUsername = prefs.getString('username');

    // Returns true if a valid saved session exists
    return accessToken != null && currentUserRole != null;
  }

  /// 2. SAVE SESSION TO PHONE STORAGE (Permanent Login)
  static Future<void> saveSession({
    required String access,
    required String refresh,
    required String role,
    required String username,
  }) async {
    accessToken = access;
    refreshToken = refresh;
    currentUserRole = role.toLowerCase();
    currentUsername = username;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', access);
    await prefs.setString('refresh_token', refresh);
    await prefs.setString('user_role', role.toLowerCase());
    await prefs.setString('username', username);
  }

  /// 3. LOGIN REQUEST TO DJANGO
  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    required String expectedRole,
    bool rememberMe = true,
  }) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/auth/login/');
      final HttpClientRequest request = await client.postUrl(uri);

      final Map<String, String> requestBody = {
        'username': username.trim(),
        'password': password.trim(),
      };

      final List<int> bodyBytes = utf8.encode(jsonEncode(requestBody));

      request.contentLength = bodyBytes.length;
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.connectionHeader, 'close');

      request.add(bodyBytes);
      final HttpClientResponse response = await request.close();
      final String responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(responseBody);
        final String serverRole = (data['role'] ?? '').toString().toLowerCase();

        // Check if role matches selected tab
        if (serverRole != expectedRole.toLowerCase()) {
          return {
            'success': false,
            'message':
                'Unauthorized: Your account is "$serverRole", but you selected "$expectedRole".',
          };
        }

        final String access = data['access'] ?? '';
        final String refresh = data['refresh'] ?? '';
        final String name = data['username'] ?? username;

        // 💾 Save session permanently on device
        if (rememberMe) {
          await saveSession(
            access: access,
            refresh: refresh,
            role: serverRole,
            username: name,
          );
        } else {
          accessToken = access;
          refreshToken = refresh;
          currentUserRole = serverRole;
          currentUsername = name;
        }

        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Invalid username or password.'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Cannot connect to backend: $e'};
    } finally {
      client.close();
    }
  }

  /// 4. LOGOUT AND CLEAR PHONE STORAGE
  static Future<void> logout() async {
    accessToken = null;
    refreshToken = null;
    currentUserRole = null;
    currentUsername = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user_role');
    await prefs.remove('username');
  }
}
