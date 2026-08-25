// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboards/admin_dashboard.dart';
import 'screens/dashboards/approver_dashboard.dart';
import 'screens/dashboards/procurement_dashboard.dart';
import 'screens/dashboards/driver_dashboard.dart';

// 🔔 1. Runs when phone is LOCKED or app is CLOSED in background
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("🔔 [LOCKED/BACKGROUND] Notification: ${message.notification?.title}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Initialize Firebase
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // 3. Request permissions explicitly
  final messaging = FirebaseMessaging.instance;
  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    criticalAlert: true,
  );
  print('🔔 Notification Permission status: ${settings.authorizationStatus}');

  // 4. Subscribe to the topic
  try {
    await messaging.subscribeToTopic('admin_approver_alerts');
    print('✅ Subscribed to admin_approver_alerts topic!');

    // Print device FCM Token for debugging:
    final token = await messaging.getToken();
    print('📱 Device FCM Token: $token');
  } catch (e) {
    print('⚠️ Topic subscription error: $e');
  }

  // 5. Check if user is already logged in
  final bool isLoggedIn = await AuthService.loadSavedSession();

  runApp(TransitTrackingApp(isLoggedIn: isLoggedIn));
}

class TransitTrackingApp extends StatefulWidget {
  final bool isLoggedIn;
  const TransitTrackingApp({super.key, required this.isLoggedIn});

  @override
  State<TransitTrackingApp> createState() => _TransitTrackingAppState();
}

class _TransitTrackingAppState extends State<TransitTrackingApp> {
  @override
  void initState() {
    super.initState();

    // 🔔 6. Show Banner & Sound when app is OPEN in foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('🔔 [FOREGROUND ALERT]: ${message.notification?.title}');
      if (mounted) {
        NotificationService.triggerAlert(
          context: context,
          title: message.notification?.title ?? '🚨 New Trip Alert',
          message:
              message.notification?.body ?? 'A driver has created a new trip.',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Transportation Tracking System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
      ),
      home: widget.isLoggedIn ? _getRoleDashboard() : const LoginScreen(),
    );
  }

  Widget _getRoleDashboard() {
    final role = (AuthService.currentUserRole ?? '').toLowerCase();
    switch (role) {
      case 'driver':
        return const DriverDashboard();
      case 'procurement':
        return const ProcurementDashboard();
      case 'approver':
        return const ApproverDashboard();
      case 'admin':
      default:
        return const AdminDashboard();
    }
  }
}
