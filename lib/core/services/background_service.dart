import 'dart:async';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:near_link/core/services/socket_service.dart';
import 'package:near_link/core/utils/logger.dart';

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
  // NOTE: Do NOT call DartPluginRegistrant.ensureInitialized() here.
  // It causes flutter_background_service_android to throw because it detects
  // it is being initialized in the wrong isolate, which breaks NetworkInterface.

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
  await SocketService().init(isServiceMode: true, serviceInstance: service);

  // Automatically start discovery so peers can detect this device without waiting for UI triggers
  SocketService().startDiscovery();

  // Handle Commands from UI
  service.on('connect_to_host').listen((event) {
    if (event != null) {
      final ip = event['ip'];
      final port = event['port'] ?? 5050;
      SocketService().connectToHost(ip, port: port);
    }
  });

  // Listen for local IP sent from UI isolate
  // (NetworkInterface.list() is unreliable in background isolates)
  service.on('set_local_ip').listen((event) {
    if (event != null && event['ip'] != null) {
      SocketService().setLocalIp(event['ip'] as String);
    }
  });

  service.on('set_name').listen((event) {
    if (event != null && event['name'] != null) {
      SocketService().deviceName = event['name'] as String;
    }
  });

  // Note: send_message, start_discovery, start_server etc are handled
  // INSIDE SocketService.init() because SocketService checks _isServiceMode
  // and sets up listeners there.

  Logger.log("[BackgroundService] Service Started");
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  // iOS Background Fetch or Processing logic if needed
  return true;
}
