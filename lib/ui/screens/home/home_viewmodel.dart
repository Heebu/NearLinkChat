import 'package:stacked/stacked.dart';
import '/app/app.locator.dart';
import '/app/app.router.dart';
import '/core/services/socket_service.dart';
import '/core/utils/logger.dart';

class HomeViewModel extends BaseViewModel {
  final _navService = locator<NavigationService>();

  bool _isHosting = false;
  bool _isConnected = false;
  String _status = "Not connected";

  bool get isHosting => _isHosting;
  bool get isConnected => _isConnected;
  String get connectionStatus => _status;

  // ------------------------ HOSTING ------------------------

  Future<void> startHosting() async {
    setBusy(true);
    try {
      await SocketService.startServer(onMessage: _onSocketMessage);
      _isHosting = true;
      _isConnected = true;
      _status = "Hosting on local network";
      Logger.log("✅ Hosting started successfully");
      rebuildUi();
    } catch (e) {
      Logger.log("❌ Failed to start host: $e");
      _status = "Failed to start host: $e";
    } finally {
      setBusy(false);
    }
  }

  // ------------------------ CONNECTING ------------------------

  Future<void> connectToPeer(String hostIp) async {
    setBusy(true);
    try {
      await SocketService.connectToHost(
        hostIp,
        onMessage: _onSocketMessage,
      );
      _isConnected = true;
      _status = "Connected to $hostIp";
      Logger.log("🔗 Connected to $hostIp successfully");
      rebuildUi();
    } catch (e) {
      Logger.log("❌ Connection failed: $e");
      _status = "Connection failed";
    } finally {
      setBusy(false);
    }
  }

  // ------------------------ SOCKET HANDLER ------------------------

  void _onSocketMessage(Map<String, dynamic> message) {
    Logger.log("📨 Message received at HomeViewModel: $message");

    // Handle simple messages for demo purposes
    final type = message['type'];
    if (type == 'chat') {
      Logger.log("💬 Chat message received: ${message['text']}");
    } else if (type == 'signal') {
      Logger.log("📡 Signal received for call handling");
    }
  }

  // ------------------------ NAVIGATION ------------------------

  void goToChat() {
    _navService.navigateTo(Routes.chatView);
  }

  void startVoiceCall() {
    _navService.navigateTo(Routes.callView);
  }

  // ------------------------ CLEANUP ------------------------

  @override
  void dispose() {
    SocketService.disconnect();
    super.dispose();
  }
}
