// lib/services/notification_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'auth_service.dart';

class NotificationService {
  static Timer? _pollingTimer;
  static int _lastSeenId =
      -1; // -1 ensures the first new trip triggers an alert
  static final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  static Future<void> initialize() async {
    print('✅ Notification Service Ready');
  }

  /// 🔔 Triggers sound, heavy vibration, and a floating top banner
  static void triggerAlert({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    // 🔊 1. Play Alert Sound
    SystemSound.play(SystemSoundType.alert);

    // 📳 2. Trigger Device Vibration
    HapticFeedback.vibrate();

    // 📱 3. Show Top Floating Banner
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.of(ctx).padding.top + 10,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.amber, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active,
                    color: Colors.amber,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white54,
                    size: 18,
                  ),
                  onPressed: () => entry.remove(),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 6), () {
      if (entry.mounted) entry.remove();
    });
  }

  /// 🔄 Background Poller for Admin / Approver Phones
  static void startTripNotificationListener(BuildContext context) {
    _pollingTimer?.cancel();

    // Check every 4 seconds for new trips from Driver
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (AuthService.accessToken == null) return;

      final notifs = await fetchNotifications();
      if (notifs.isNotEmpty) {
        final int highestId = notifs
            .map<int>((n) => n['id'] as int)
            .reduce((a, b) => a > b ? a : b);

        // If we found a new notification ID
        if (_lastSeenId != -1 && highestId > _lastSeenId) {
          final latest = notifs.first;
          if (context.mounted) {
            triggerAlert(
              context: context,
              title: latest['title'] ?? '🚨 New Trip Submitted!',
              message:
                  latest['message'] ??
                  'A driver created a new multi-stop trip.',
            );
          }
        }

        _lastSeenId = highestId;
        final unread = notifs.where((n) => n['is_read'] == false).length;
        unreadCountNotifier.value = unread;
      }
    });
  }

  static void stopListener() {
    _pollingTimer?.cancel();
  }

  static Future<List<dynamic>> fetchNotifications() async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);

    try {
      final Uri uri = Uri.parse('${AuthService.baseUrl}/api/notifications/');
      final HttpClientRequest request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (AuthService.accessToken != null) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer ${AuthService.accessToken}',
        );
      }

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode == 200) {
        return jsonDecode(body) as List;
      }
      return [];
    } catch (_) {
      return [];
    } finally {
      client.close();
    }
  }

  static Future<void> markAllAsRead() async {
    final HttpClient client = HttpClient();
    client.badCertificateCallback = ((cert, host, port) => true);
    try {
      final Uri uri = Uri.parse(
        '${AuthService.baseUrl}/api/notifications/read/',
      );
      final HttpClientRequest request = await client.postUrl(uri);
      if (AuthService.accessToken != null) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer ${AuthService.accessToken}',
        );
      }
      await request.close();
      unreadCountNotifier.value = 0;
    } catch (_) {
    } finally {
      client.close();
    }
  }
}
