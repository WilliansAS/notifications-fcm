import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/notifications/notification_service.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  throw UnimplementedError('NotificationService no fue inicializado');
});

final badgeCountProvider = StateProvider<int>((_) => 0);

final navigationDataProvider = StateProvider<Map<String, dynamic>?>(
  (ref) => null,
);
