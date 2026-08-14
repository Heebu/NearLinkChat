import '/core/utils/logger.dart';

class WifiP2PService {
  static bool _initialized = false;
  static final bool _hasConnectedPeers = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    // TODO: Implement real wifi_p2p integration later
    Logger.log("WifiP2PService initialized (stub).");
    _initialized = true;
  }

  static Future<bool> hasConnectedPeers() async {
    // Placeholder for now
    return _hasConnectedPeers;
  }
}
