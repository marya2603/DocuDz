import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

/// Background handler: must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM background message: ${message.messageId}');
}

class NotificationService {
  NotificationService(this.messengerKey);

  /// Used to show a SnackBar when a message arrives while the app is open.
  final GlobalKey<ScaffoldMessengerState> messengerKey;

  Future<void> init() async {
    final messaging = FirebaseMessaging.instance;

    // Android 13+ shows a permission dialog.
    await messaging.requestPermission();

    // The token identifies this device; paste it in the Firebase console
    // to send a test message.
    final token = await messaging.getToken();
    debugPrint('FCM TOKEN: $token');

    // App open (foreground): FCM shows nothing by itself, so show a SnackBar.
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      final text = [n?.title, n?.body].whereType<String>().join(': ');
      messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(text.isEmpty ? 'New notification' : text)),
      );
    });
  }
}