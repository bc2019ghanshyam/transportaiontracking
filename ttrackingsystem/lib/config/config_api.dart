// lib/config/config_api.dart
import 'dart:convert';
import 'dart:io';
import '../services/auth_service.dart';

class Trips {
  final String baseUrl = AuthService.baseUrl;

  Map<String, String> _getHeaders() {
    return {
      HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.connectionHeader: 'close',
      if (AuthService.accessToken != null)
        HttpHeaders.authorizationHeader: 'Bearer ${AuthService.accessToken}',
    };
  }

  /// 1. Fetch available destination dropdown options
  Future<List<dynamic>> getLocations() async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);
    try {
      final Uri uri = Uri.parse('$baseUrl/api/locations/');
      final HttpClientRequest request = await client.getUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) {
        final decoded = jsonDecode(body);
        return decoded is List ? decoded : (decoded['results'] ?? []);
      }
      return [];
    } catch (e) {
      return [];
    } finally {
      client.close();
    }
  }

  /// 2. Fetch driver trips
  Future<List<dynamic>> getTrips() async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);
    try {
      final Uri uri = Uri.parse('$baseUrl/api/trips/');
      final HttpClientRequest request = await client.getUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) {
        final decoded = jsonDecode(body);
        return decoded is List ? decoded : (decoded['results'] ?? []);
      }
      return [];
    } catch (e) {
      return [];
    } finally {
      client.close();
    }
  }

  /// 3. Create Multi-Destination Trip
  // lib/config/config_api.dart inside class Trips:
  Future<bool> createMultiStopTrip({
    required String startLocation,
    required List<String> destinations,
    required String remarks,
  }) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/trips/');
      final HttpClientRequest request = await client.postUrl(uri);

      final Map<String, dynamic> requestBody = {
        'start_location': startLocation,
        'destinations':
            destinations, // List of location strings e.g. ["Maitighar", "Koteshwor", "Bhaktapur"]
        'remarks': remarks,
      };

      final List<int> bodyBytes = utf8.encode(jsonEncode(requestBody));

      request.contentLength = bodyBytes.length;
      _getHeaders().forEach((key, value) {
        request.headers.set(key, value);
      });

      request.add(bodyBytes);
      final HttpClientResponse response = await request.close();
      final String responseBody = await response.transform(utf8.decoder).join();

      print('Create Multi-Stop Status: ${response.statusCode}');
      print('Create Multi-Stop Body: $responseBody');

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error creating trip: $e');
      return false;
    } finally {
      client.close();
    }
  }

  /// 4. Delete Mistaken Trip (Driver feature)
  Future<bool> deleteTrip(int tripId) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);
    try {
      final Uri uri = Uri.parse('$baseUrl/api/trips/$tripId/');
      final HttpClientRequest request = await client.deleteUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));

      final response = await request.close();
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      print('Error deleting trip: $e');
      return false;
    } finally {
      client.close();
    }
  }
}
