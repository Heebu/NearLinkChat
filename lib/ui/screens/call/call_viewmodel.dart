import 'dart:async';
import 'package:stacked/stacked.dart';
import '../../../core/services/socket_service.dart';

class CallViewModel extends BaseViewModel {
  final _socketService = SocketService();
String? peerIp;
  bool isConnected = false;
  bool isCalling = false;
  bool isReceiving = false;
  bool isInCall = false;

  Timer? _timer;
  int _callSeconds = 0;
  String get callDuration {
    final minutes = (_callSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_callSeconds % 60).toString().padLeft(2, '0');
    return "00:$minutes:$seconds";
  }

  void initConnection(String ip) {
    peerIp = ip;
    _socketService.connectToHost(ip);
    _socketService.onCallAccepted = () {
      isConnected = true;
      notifyListeners();
    };
    _socketService.onCallReceived = () {
      isReceiving = true;
      notifyListeners();
    };
    _socketService.onCallAccepted = () {
      _startCallTimer();
      isInCall = true;
      isReceiving = false;
      isCalling = false;
      notifyListeners();
    };
    _socketService.onCallEnded = () {
      _stopCallTimer();
      isInCall = false;
      isReceiving = false;
      isCalling = false;
      notifyListeners();
    };
  }
  void callPeer(String peerIp) {
    if (!isConnected) return;
    isCalling = true;
    notifyListeners();
    _socketService.sendCallRequest(peerIp);
  }

  void acceptCall() {
    _socketService.acceptCall();
    _startCallTimer();
    isInCall = true;
    isReceiving = false;
    notifyListeners();
  }

  void rejectCall() {
    _socketService.rejectCall();
    isReceiving = false;
    notifyListeners();
  }

  void endCall() {
    _socketService.endCall();
    _stopCallTimer();
    isInCall = false;
    isCalling = false;
    notifyListeners();
  }

  void _startCallTimer() {
    _callSeconds = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _callSeconds++;
      notifyListeners();
    });
  }

  void _stopCallTimer() {
    _timer?.cancel();
    _timer = null;
    _callSeconds = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopCallTimer();
    super.dispose();
  }
}



