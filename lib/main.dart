import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

// Add global key for snackbars
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load user profile
  await SocketService().loadProfile();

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
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.message, color: Colors.greenAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(msg.senderName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    Text(msg.content, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(10),
          backgroundColor: Colors.black87,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: "REPLY",
            textColor: Colors.greenAccent,
            onPressed: () {
              Get.to(() => ChatView(peerIp: msg.senderId, peerName: msg.senderName));
            },
          ),
        ),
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
      scaffoldMessengerKey: scaffoldMessengerKey,
      title: 'NearLink',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      home: const SplashView(),
    );
  }
}
