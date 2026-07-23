import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:near_link/ui/screens/splash/splash_view.dart';
import 'package:near_link/ui/screens/call/incoming_call.dart';
import 'core/constants/light_theme.dart';
import 'core/services/background_service.dart';
import 'core/services/socket_service.dart';
import 'logic/managers/connection_manager.dart';

final FlutterLocalNotificationsPlugin notifications =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: android);
  await notifications.initialize(initSettings);

  await initializeBackgroundService();
  await SocketService().init();
  await ConnectionManager.initialize();

  // Listen for incoming calls
  SocketService().callStream.listen((data) {
    if (data['type'] == 'call') {
      Get.to(
        () => IncomingCallScreen(
          callerName: data['from'] ?? 'Unknown',
          callId: data['callId'] ?? 'unknown',
        ),
      );
    }
  });

  runApp(const NearLinkApp());
}

class NearLinkApp extends StatelessWidget {
  const NearLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'NearLink',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      home: const SplashView(),
    );
  }
}
