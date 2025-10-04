import 'package:stacked/stacked.dart';
import '/core/services/socket_service.dart';

class DiscoveryViewModel extends BaseViewModel {
  final _socketService = SocketService();
  final List<Map<String, String>> _peers = [];
  List<Map<String, String>> get peers => _peers;

  void init() {
    _socketService.startDiscovery();
    _socketService.discoveredPeersStream.listen((peer) {
      if (!_peers.any((p) => p["ip"] == peer["ip"])) {
        _peers.add(peer);
        notifyListeners();
      }
    });
  }

  void connectToPeer(String ip) {
    _socketService.connectToHost(ip);
  }

  @override
  void dispose() {
    _socketService.stopDiscovery();
    super.dispose();
  }
}
