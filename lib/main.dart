import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:near_link/ui/screens/splash/splash_view.dart';
import 'package:near_link/ui/screens/call/incoming_call.dart';
import 'package:near_link/ui/screens/chat/chat_view.dart';
import 'package:near_link/ui/screens/chat/community_chat_view.dart';
import 'package:near_link/ui/screens/group/group_chat_view.dart';
import 'package:near_link/core/services/call_service.dart';
import 'package:near_link/data/repositories/chat_repository.dart';
import 'package:near_link/data/models/message_model.dart';
import 'package:near_link/core/services/file_server_service.dart';
import 'package:near_link/data/sources/local_data_source.dart';
import 'core/constants/light_theme.dart';
import 'core/services/socket_service.dart';
import 'core/localization/app_translations.dart';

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
  SocketService().callStream.listen((data) async {
    if (data['type'] == 'call' && Get.overlayContext != null) {
      final callerIp = data['fromIp'] ?? 'unknown';
      final settings = await ChatRepository().getChatSettings(callerIp);
      if (settings.isBlocked) {
        return; // Silently ignore calls from blocked contacts
      }
      if (Get.currentRoute.contains('IncomingCallScreen') || CallService().isBusy) {
        return; // Already handling a call
      }
      final savedName = await LocalDataSource().getPeerName(callerIp);
      final savedAvatar = await LocalDataSource().getPeerAvatar(callerIp);
      final displayName = (data['fromName'] != null && (data['fromName'] as String).isNotEmpty)
          ? data['fromName']
          : (savedName ?? data['fromIp'] ?? 'Unknown');
      Get.to(
        () => IncomingCallScreen(
          callerName: displayName,
          callerIp: callerIp,
          callId: data['callId'] ?? 'unknown',
          isVideo: data['isVideo'] == true,
          callerAvatar: savedAvatar,
        ),
      );
    }
  });

  // Listen for incoming messages — save to storage even when not on the chat screen
  final backgroundChatRepo = ChatRepository();
  SocketService().messageStream.listen((msg) async {
    // Check if sender is blocked
    final settings = await backgroundChatRepo.getChatSettings(msg.senderId);
    if (settings.isBlocked) return;

    // Skip control messages (edits, deletes, viewed confirmations)
    if (msg.content == '[EDIT]' || msg.content == '[DELETE]' || msg.content == '[VIEWED]') return;

    final isCommunity = msg.groupId == "COMMUNITY_ROOM";
    final isCustomGroup = msg.groupId != null && !isCommunity;

    // If the user is currently viewing this chat, the respective ViewModel handles it
    if (isCommunity) {
      if (SocketService.currentChatPeerIp == "COMMUNITY_ROOM") return;
    } else if (isCustomGroup) {
      if (SocketService.currentChatPeerIp == msg.groupId) return;
    } else {
      if (SocketService.currentChatPeerIp == msg.senderId) return;
    }

    // Save message strictly into its designated channel
    if (isCommunity) {
      await backgroundChatRepo.saveMessage("COMMUNITY_ROOM", msg);
    } else if (isCustomGroup) {
      await backgroundChatRepo.saveGroupMessage(msg.groupId!, msg);
    } else {
      await backgroundChatRepo.saveMessage(msg.senderId, msg);

      // Send delivery receipt back to sender for 1-to-1 DMs
      SocketService.sendMessage({
        'type': 'message_delivered',
        'id': msg.id,
        'recipientId': msg.senderId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
    }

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
          groupId: msg.groupId,
        );

        if (isCommunity) {
          await backgroundChatRepo.updateMessage("COMMUNITY_ROOM", updatedMsg);
        } else if (isCustomGroup) {
          await backgroundChatRepo.updateGroupMessage(msg.groupId!, updatedMsg);
        } else {
          await backgroundChatRepo.updateMessage(msg.senderId, updatedMsg);
        }
      }
    }

    // Show notification snackbar at top
    if (Get.overlayContext == null) return;

    try {
      String notifTitle = msg.senderName;
      VoidCallback notifTap = () {
        Get.back();
        Get.to(() => ChatView(peerIp: msg.senderId, peerName: msg.senderName));
      };

      if (isCommunity) {
        notifTitle = "Community Room - ${msg.senderName}";
        notifTap = () {
          Get.back();
          Get.to(() => const CommunityChatView());
        };
      } else if (isCustomGroup) {
        final group = await backgroundChatRepo.getGroup(msg.groupId!);
        final gName = group?.name ?? "Group Chat";
        notifTitle = "$gName - ${msg.senderName}";
        notifTap = () {
          Get.back();
          Get.to(() => GroupChatView(groupId: msg.groupId!, groupName: gName));
        };
      }

      final previewContent = msg.content.isNotEmpty
          ? msg.content
          : (msg.attachmentType != null ? '[${msg.attachmentType}]' : '');

      Get.snackbar(
        notifTitle,
        previewContent,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        margin: const EdgeInsets.all(10),
        borderRadius: 12,
        icon: const Icon(Icons.message, color: Colors.greenAccent),
        duration: const Duration(seconds: 3),
        animationDuration: const Duration(milliseconds: 400),
        forwardAnimationCurve: Curves.easeOutBack,
        onTap: (_) => notifTap(),
      );
    } catch (e) {
      debugPrint("Could not show notification: $e");
    }
  });

  final initialThemeStr = await LocalDataSource().getThemeMode();
  ThemeMode initialThemeMode = ThemeMode.system;
  if (initialThemeStr == 'dark') initialThemeMode = ThemeMode.dark;
  if (initialThemeStr == 'light') initialThemeMode = ThemeMode.light;

  final initialLang = await LocalDataSource().getLanguage();
  Locale initialLocale = const Locale('en', 'US');
  if (initialLang == 'fr') initialLocale = const Locale('fr', 'FR');
  if (initialLang == 'pcm') initialLocale = const Locale('pcm', 'NG');

  runApp(NearLinkApp(
    initialThemeMode: initialThemeMode,
    initialLocale: initialLocale,
  ));
}

class NearLinkApp extends StatelessWidget {
  final ThemeMode initialThemeMode;
  final Locale initialLocale;

  const NearLinkApp({
    super.key,
    required this.initialThemeMode,
    required this.initialLocale,
  });

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      scaffoldMessengerKey: scaffoldMessengerKey,
      title: 'NearLink',
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: initialLocale,
      fallbackLocale: const Locale('en', 'US'),
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: initialThemeMode,
      home: const SplashView(),
    );
  }
}
