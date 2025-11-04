import 'dart:io';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'core/notifications/notification_service.dart';
import 'firebase_messaging_handler.dart';
import 'app.dart';
import 'package:turismo_notifications/features/home/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final RemoteMessage? initialMessage = await FirebaseMessaging.instance
      .getInitialMessage();

  final container = ProviderContainer();
  final notificationService = NotificationService();

  await notificationService.init(container);
  await _ensureFcmDefaultChannel();
  await _requestPermissions();

  _configureForegroundHandlers(notificationService, container);

  if (initialMessage?.data != null) {
    container.read(navigationDataProvider.notifier).state =
        initialMessage!.data;
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: ProviderScope(
        overrides: [
          notificationServiceProvider.overrideWithValue(notificationService),
        ],
        child: const TurismoApp(),
      ),
    ),
  );
}

Future<void> _requestPermissions() async {
  final messaging = FirebaseMessaging.instance;
  if (Platform.isIOS) {
    await messaging.requestPermission(alert: true, badge: true, sound: true);
  } else if (Platform.isAndroid) {
    final androidImpl = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();
  }
}

void _configureForegroundHandlers(
  NotificationService local,
  ProviderContainer container,
) {
  FirebaseMessaging.onMessage.listen((message) {
    log('Foreground message received: ${message.data}');
    final title = message.notification?.title ?? 'Mensaje';
    final body = message.notification?.body ?? 'Tienes una notificación';

    final Map<String, dynamic> data = message.data;
    final String? imageUrl = message.notification?.android?.imageUrl;

    if (imageUrl != null) {
      local.showBigPicture(
        title: title,
        body: body,
        imageUrl: imageUrl,
        data: data,
      );
    } else {
      local.showLocal(title: title, body: body, data: data);
    }
  });

  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    log('onMessageOpenedApp: ${message.data}');
    container.read(navigationDataProvider.notifier).state = message.data;
  });
}

Future<void> _ensureFcmDefaultChannel() async {
  const channel = AndroidNotificationChannel(
    'default_channel_fcm',
    'General (FCM)',
    description: 'Canal por defecto para mensajes FCM',
    importance: Importance.high,
    playSound: true,
  );
  final plugin = FlutterLocalNotificationsPlugin()
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  await plugin?.createNotificationChannel(channel);
}
