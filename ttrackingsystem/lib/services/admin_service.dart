// lib/services/admin_service.dart
import 'dart:convert';
import 'dart:io';
import 'auth_service.dart';

class AdminService {
  static final String baseUrl = AuthService.baseUrl;

  static Map<String, String> _getHeaders() {
    return {
      HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.connectionHeader: 'close',
      if (AuthService.accessToken != null)
        HttpHeaders.authorizationHeader: 'Bearer ${AuthService.accessToken}',
    };
  }

  /// 1. Fetch trips for Admin
  static Future<List<dynamic>> getAdminTrips({required String status}) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/admin/trips/?status=$status');
      final HttpClientRequest request = await client.getUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode == 200) {
        final decoded = jsonDecode(body);
        return decoded is List ? decoded : [];
      }
      return [];
    } catch (e) {
      print('Error fetching admin trips: $e');
      return [];
    } finally {
      client.close();
    }
  }

  /// 2. Admin: Assign or Update Trip Amount (Works on both Pending & Already Approved trips)
  static Future<bool> setTripAmount({
    required int tripId,
    required double amount,
  }) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/admin/trips/$tripId/approve/');
      final HttpClientRequest request = await client.postUrl(uri);

      final body = utf8.encode(jsonEncode({'trip_amount': amount}));
      request.contentLength = body.length;
      _getHeaders().forEach((k, v) => request.headers.set(k, v));
      request.add(body);

      final response = await request.close();
      return response.statusCode == 200;
    } catch (e) {
      print('Error setting trip amount: $e');
      return false;
    } finally {
      client.close();
    }
  }
}
