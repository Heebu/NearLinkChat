import 'dart:async';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:near_link/core/services/socket_service.dart';

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'nearlink_foreground', // id
    'NearLink Service', // title
    description: 'Running in background for connectivity',
    importance:
        Importance.low, // Low importance for the persistent notification
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'nearlink_foreground',
      initialNotificationTitle: 'NearLink Active',
      initialNotificationContent: 'Listening for local connections...',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );

  service.startService();
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  // DartPluginRegistrant.ensureInitialized(); // Not usually needed for newer Flutter

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  // Initialize SocketService in SERVICE MODE
  await SocketService().init(isServiceMode: true);

  // Handle Commands from UI
  service.on('connect_to_host').listen((event) {
    if (event != null) {
      final ip = event['ip'];
      final port = event['port'] ?? 5050;
      SocketService().connectToHost(ip, port: port);
    }
  });

  // Note: send_message, start_discovery etc are handled INSIDE SocketService.init()
  // because SocketService is checking _isServiceMode and setting up listeners there.
  // Wait, I put the `on('send_message')` in SocketService.init().
  // That's fine. It works on the same singleton service instance.

  print("[BackgroundService] Service Started");
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  // iOS Background Fetch or Processing logic if needed
  return true;
}
