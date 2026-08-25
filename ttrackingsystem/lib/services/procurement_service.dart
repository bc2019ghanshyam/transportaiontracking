// lib/services/procurement_service.dart
import 'dart:convert';
import 'dart:io';
import 'auth_service.dart';

class ProcurementService {
  static final String baseUrl = AuthService.baseUrl;

  static Map<String, String> _getHeaders() {
    final Map<String, String> headers = {
      HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.connectionHeader: 'close',
    };

    // Attach JWT Token
    if (AuthService.accessToken != null &&
        AuthService.accessToken!.isNotEmpty) {
      headers[HttpHeaders.authorizationHeader] =
          'Bearer ${AuthService.accessToken}';
    } else {
      print(
        '⚠️ WARNING: AuthService.accessToken is NULL! User needs to log in.',
      );
    }

    return headers;
  }

  /// 1. Fetch Procurement Data
  static Future<Map<String, dynamic>> getProcurementData() async {
    // Check if user is logged in
    if (AuthService.accessToken == null) {
      return {
        'error': 'Session expired. Please log out and log in again.',
        'summary': {},
        'trips': [],
      };
    }

    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/procurement/trips/');
      final HttpClientRequest request = await client.getUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));

      final HttpClientResponse response = await request.close();
      final String responseBody = await response.transform(utf8.decoder).join();

      print('Procurement Response [${response.statusCode}]');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(responseBody);
        return decoded is Map<String, dynamic>
            ? decoded
            : {'summary': {}, 'trips': []};
      } else if (response.statusCode == 401) {
        return {
          'error': '401 Unauthorized: Please log in again.',
          'summary': {},
          'trips': [],
        };
      }
      return {'summary': {}, 'trips': []};
    } catch (e) {
      return {'error': 'Connection error: $e', 'summary': {}, 'trips': []};
    } finally {
      client.close();
    }
  }

  /// 2. Download PDF
  static Future<Map<String, dynamic>> downloadTripsPDF(String period) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse(
        '$baseUrl/api/procurement/export-pdf/?period=$period',
      );
      final HttpClientRequest request = await client.getUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));

      final HttpClientResponse response = await request.close();

      if (response.statusCode == 200) {
        final List<int> pdfBytes = [];
        await for (var chunk in response) {
          pdfBytes.addAll(chunk);
        }
        return {
          'success': true,
          'bytes': pdfBytes,
          'filename': 'procurement_trips_${period}_report.pdf',
        };
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    } finally {
      client.close();
    }
  }
}
