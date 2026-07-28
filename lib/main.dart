import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:near_link/ui/screens/splash/splash_view.dart';
import 'package:near_link/ui/screens/call/incoming_call.dart';
import 'package:near_link/ui/screens/chat/chat_view.dart';
import 'package:near_link/core/services/call_service.dart';
import 'core/constants/light_theme.dart';
import 'core/services/socket_service.dart';

final FlutterLocalNotificationsPlugin notifications =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: android);
  await notifications.initialize(initSettings);

  // Initialization of Background Service, Socket Service, and Connection Manager
  // is now deferred to SplashView after permissions are granted.

  // Listen for incoming calls
  SocketService().callStream.listen((data) {
    if (data['type'] == 'call' && Get.overlayContext != null) {
      if (Get.currentRoute.contains('IncomingCallScreen') || CallService().isBusy) {
        return; // Already handling a call
      }
      Get.to(
        () => IncomingCallScreen(
          callerName: data['fromName'] ?? data['fromIp'] ?? 'Unknown',
          callerIp: data['fromIp'] ?? 'unknown',
          callId: data['callId'] ?? 'unknown',
        ),
      );
    }
  });

  // Listen for incoming messages
  SocketService().messageStream.listen((msg) {
    if (msg.senderId == SocketService.currentChatPeerIp) return;
    if (Get.overlayContext == null) return; // Wait for UI to initialize

    try {
      Get.snackbar(
        msg.senderName,
        msg.content,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        margin: const EdgeInsets.all(10),
        borderRadius: 10,
        icon: const Icon(Icons.message, color: Colors.greenAccent),
        duration: const Duration(seconds: 4),
        onTap: (_) {
          Get.to(() => ChatView(peerIp: msg.senderId, peerName: msg.senderName));
        },
      );
    } catch (e) {
      // Ignore snackbar errors if UI is not fully ready or in background
      debugPrint("Could not show snackbar: $e");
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
