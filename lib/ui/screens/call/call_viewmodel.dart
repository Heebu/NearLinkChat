import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:stacked/stacked.dart';
import '../../../core/services/socket_service.dart';
import '../../../core/services/call_service.dart';
import '../../../data/models/call_log_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '/core/utils/logger.dart';

class CallViewModel extends BaseViewModel {
  final _socketService = SocketService();
  final _callService = CallService();
  final _chatRepository = ChatRepository();
  
  String? peerIp;
  bool isConnected = false;
  bool isCalling = false;
  bool isReceiving = false;
  bool isInCall = false;
  bool isMuted = false;
  bool isSpeakerOn = false;
  bool _wasConnected = false;
  String callStatus = "Initializing...";
  VoidCallback? onCallEndedCallback;
  bool _isDisposed = false;
  bool _hasFinalized = false;

  Timer? _timer;
  int _callSeconds = 0;
  String get callDuration {
    final minutes = (_callSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_callSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  Future<void> initConnection(String ip, {bool isIncoming = false, VoidCallback? onCallEnded}) async {
    peerIp = ip;
    isReceiving = isIncoming;
    onCallEndedCallback = onCallEnded;
    notifyListeners();

    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      callStatus = "Microphone permission denied";
      notifyListeners();
      return;
    }

    await _callService.init(
      onRemote: (stream) {
        Logger.log("Remote stream attached in ViewModel");
      },
      onState: (state) {
        _handleCallState(state);
      },
    );

    _socketService.rawMessageStream.listen((msg) {
      if (msg['type'] == 'call_accepted' && isCalling) {
        _startWebRTCCall();
      } else if (msg['type'] == 'call_reject' && isCalling) {
        callStatus = "Call Rejected";
        notifyListeners();
        Future.delayed(const Duration(seconds: 2), () {
          _finalizeCall();
        });
      }
    });

    if (isIncoming) {
      acceptCall();
    } else {
      callPeer(ip);
    }
  }

  void _handleCallState(String state) {
    callStatus = state;
    final lowerState = state.toLowerCase();
    if (lowerState.contains('connected')) {
      isInCall = true;
      isCalling = false;
      isReceiving = false;
      _wasConnected = true;
      _startCallTimer();
    } else if (lowerState == 'ended' || lowerState.contains('closed') || lowerState.contains('failed')) {
      _finalizeCall();
    }
    notifyListeners();
  }

  void _startWebRTCCall() async {
    callStatus = "Connecting WebRTC...";
    notifyListeners();
    try {
      await _callService.startCall();
    } catch (e) {
      callStatus = "WebRTC Error: $e";
      notifyListeners();
      _callService.hangUp();
    }
  }

  void callPeer(String ip) async {
    isCalling = true;
    callStatus = "Ringing...";
    notifyListeners();
    _socketService.sendCallRequest(ip);
  }

  void acceptCall() {
    _socketService.acceptCall();
    isReceiving = false;
    callStatus = "Waiting for connection...";
    notifyListeners();
  }

  void toggleMute() {
    isMuted = !isMuted;
    _callService.toggleMute(isMuted);
    notifyListeners();
  }

  void toggleSpeaker() {
    isSpeakerOn = !isSpeakerOn;
    _callService.toggleSpeaker(isSpeakerOn);
    notifyListeners();
  }

  void rejectCall() {
    _callService.hangUp();
  }

  void endCall() {
    _callService.hangUp();
  }

  void _finalizeCall() async {
    if (_hasFinalized) return;
    _hasFinalized = true;

    if (peerIp != null) {
      final log = CallLogModel(
        peerIp: peerIp!,
        peerName: peerIp!, // ideally get from a peer manager
        timestamp: DateTime.now(),
        duration: callDuration,
        isIncoming: isReceiving,
        wasAccepted: _wasConnected,
      );
      await _chatRepository.saveCallLog(log);
    }

    _stopCallTimer();
    isInCall = false;
    isCalling = false;
    isReceiving = false;
    notifyListeners();

    if (!_isDisposed) {
      onCallEndedCallback?.call();
    }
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
    _isDisposed = true;
    _stopCallTimer();
    _callService.dispose();
    super.dispose();
  }
}
