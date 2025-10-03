import 'dart:io';
import 'dart:async';
import '/core/utils/logger.dart';

class PeerDiscoveryHelper {
  static const int port = 5050;

  /// Scans the local network for active peers.
  static Future<List<String>> discoverPeers() async {
    final List<String> peers = [];

    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );

      if (interfaces.isEmpty) {
        Logger.log("No network interface found.");
        return peers;
      }

      final localIp = interfaces.first.addresses.first.address;
      final subnet = localIp.substring(0, localIp.lastIndexOf('.'));
      Logger.log("Scanning subnet: $subnet.x ...");

      final futures = <Future>[];

      for (int i = 1; i < 255; i++) {
        final testIp = '$subnet.$i';
        futures.add(_checkPeer(testIp).then((found) {
          if (found) peers.add(testIp);
        }));
      }

      await Future.wait(futures);
      Logger.log("Peer discovery complete. Found: ${peers.length}");
    } catch (e) {
      Logger.log("Error discovering peers: $e");
    }

    return peers;
  }

  static Future<bool> _checkPeer(String ip) async {
    try {
      final socket = await Socket.connect(ip, port, timeout: const Duration(milliseconds: 200));
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }
}
