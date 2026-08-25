// lib/services/approver_service.dart
import 'dart:convert';
import 'dart:io';
import 'auth_service.dart';

class ApproverService {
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

  /// Fetch trips for approver ('pending' or 'approved')
  static Future<List<dynamic>> getTrips({required String status}) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/approver/trips/?status=$status');
      final HttpClientRequest request = await client.getUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));

      final HttpClientResponse response = await request.close();
      final String responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode == 200) {
        final decoded = jsonDecode(responseBody);
        return decoded is List ? decoded : (decoded['results'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching approver trips: $e');
      return [];
    } finally {
      client.close();
    }
  }

  /// Approve a trip by ID
  static Future<bool> approveTrip(int tripId) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/approver/trips/$tripId/approve/');
      final HttpClientRequest request = await client.postUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));

      final HttpClientResponse response = await request.close();
      return response.statusCode == 200;
    } catch (e) {
      print('Error approving trip: $e');
      return false;
    } finally {
      client.close();
    }
  }

  /// Reject a trip by ID
  static Future<bool> rejectTrip(int tripId) async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('$baseUrl/api/approver/trips/$tripId/reject/');
      final HttpClientRequest request = await client.postUrl(uri);
      _getHeaders().forEach((k, v) => request.headers.set(k, v));

      final HttpClientResponse response = await request.close();
      return response.statusCode == 200;
    } catch (e) {
      print('Error rejecting trip: $e');
      return false;
    } finally {
      client.close();
    }
  }

  // lib/services/approver_service.dart inside class ApproverService:

  // /// Approve trip with assigned amount
  // static Future<bool> approveTripWithAmount({
  //   required int tripId,
  //   required double amount,
  // }) async {
  //   final HttpClient client = HttpClient();
  //   client.badCertificateCallback = ((cert, host, port) => true);

  //   try {
  //     final Uri uri = Uri.parse('$baseUrl/api/approver/trips/$tripId/approve/');
  //     final HttpClientRequest request = await client.postUrl(uri);

  //     final body = utf8.encode(jsonEncode({'trip_amount': amount}));

  //     request.contentLength = body.length;
  //     _getHeaders().forEach((k, v) => request.headers.set(k, v));
  //     request.add(body);

  //     final response = await request.close();
  //     return response.statusCode == 200;
  //   } catch (e) {
  //     return false;
  //   } finally {
  //     client.close();
  //   }
  // }
}
