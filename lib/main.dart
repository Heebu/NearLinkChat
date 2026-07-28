import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:near_link/ui/screens/splash/splash_view.dart';
import 'package:near_link/ui/screens/call/incoming_call.dart';
import 'package:near_link/ui/screens/chat/chat_view.dart';
import 'package:near_link/core/services/call_service.dart';
import 'package:near_link/data/repositories/chat_repository.dart';
import 'package:near_link/data/models/message_model.dart';
import 'package:near_link/core/services/file_server_service.dart';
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

  // Listen for incoming messages — save to storage even when not on the chat screen
  final backgroundChatRepo = ChatRepository();
  SocketService().messageStream.listen((msg) async {
    // If the user is currently chatting with this sender, ChatViewModel handles it
    if (msg.senderId == SocketService.currentChatPeerIp) return;

    // Skip control messages (edits, deletes, viewed confirmations)
    if (msg.content == '[EDIT]' || msg.content == '[DELETE]' || msg.content == '[VIEWED]') return;

    // Save the message to local storage so it appears when chat is opened
    await backgroundChatRepo.saveMessage(msg.senderId, msg);

    // Send delivery receipt back to sender
    SocketService.sendMessage({
      'type': 'message_delivered',
      'id': msg.id,
      'recipientId': msg.senderId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });

    // Download attachment if present
    if (msg.attachmentName != null && msg.attachmentLocalPath == null) {
      final downloadedPath = await FileServerService.downloadFile(msg.senderId, msg.attachmentName!);
      if (downloadedPath != null) {
        final updatedMsg = MessageModel(
          id: msg.id,
          senderId: msg.senderId,
          senderName: msg.senderName,
          content: msg.content,
          timestamp: msg.timestamp,
          status: msg.status,
          replyToId: msg.replyToId,
          replyToContent: msg.replyToContent,
          replyToSender: msg.replyToSender,
          attachmentName: msg.attachmentName,
          attachmentType: msg.attachmentType,
          attachmentLocalPath: downloadedPath,
        );
        await backgroundChatRepo.updateMessage(msg.senderId, updatedMsg);
      }
    }

    // Show notification snackbar at top
    if (Get.overlayContext == null) return;

    try {
      Get.snackbar(
        msg.senderName,
        msg.content,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        margin: const EdgeInsets.all(10),
        borderRadius: 12,
        icon: const Icon(Icons.message, color: Colors.greenAccent),
        duration: const Duration(seconds: 3),
        animationDuration: const Duration(milliseconds: 400),
        forwardAnimationCurve: Curves.easeOutBack,
        onTap: (_) {
          Get.back(); // dismiss the snackbar
          Get.to(() => ChatView(peerIp: msg.senderId, peerName: msg.senderName));
        },
      );
    } catch (e) {
      debugPrint("Could not show notification: $e");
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
