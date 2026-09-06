import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:stacked/stacked.dart';
import '../../../core/services/socket_service.dart';
import '../../../core/services/call_service.dart';
import '../../../data/models/call_log_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/sources/local_data_source.dart';
import '/core/utils/logger.dart';

class CallViewModel extends BaseViewModel with WidgetsBindingObserver {
  final _socketService = SocketService();
  final _callService = CallService();
  final _chatRepository = ChatRepository();
  
  String? peerIp;
  String? peerName;
  String? peerAvatar;
  bool isConnected = false;
  bool isCalling = false;
  bool isReceiving = false;
  bool isInCall = false;
  bool isMuted = false;
  bool isSpeakerOn = false;
  bool isVideo = false;
  bool isVideoOff = false;
  bool _wasConnected = false;
  String callStatus = "Initializing...";
  VoidCallback? onCallEndedCallback;
  bool _isDisposed = false;
  bool _hasFinalized = false;
  bool _initializedService = false;

  bool permissionDenied = false;
  String? deniedPermissionName;

  RTCVideoRenderer get localRenderer => _callService.localRenderer;
  RTCVideoRenderer get remoteRenderer => _callService.remoteRenderer;

  Timer? _timer;
  int _callSeconds = 0;
  String get callDuration {
    final minutes = (_callSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_callSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  Future<void> initConnection(String ip, {String? name, bool isIncoming = false, bool isVideo = false, VoidCallback? onCallEnded}) async {
    peerIp = ip;
    peerName = name;
    if (peerName == null || peerName!.isEmpty) {
      final savedName = await LocalDataSource().getPeerName(ip);
      peerName = (savedName != null && savedName.isNotEmpty) ? savedName : ip;
    }
    peerAvatar = await LocalDataSource().getPeerAvatar(ip);
    isReceiving = isIncoming;
    this.isVideo = isVideo;
    onCallEndedCallback = onCallEnded;
    notifyListeners();

    WidgetsBinding.instance.addObserver(this);
    await _checkPermissionsAndConnect();
  }

  Future<void> _checkPermissionsAndConnect() async {
    final micStatus = await Permission.microphone.request();
    if (micStatus != PermissionStatus.granted) {
      permissionDenied = true;
      deniedPermissionName = "Microphone";
      callStatus = "Microphone permission denied";
      notifyListeners();
      return;
    }

    if (isVideo) {
      final camStatus = await Permission.camera.request();
      if (camStatus != PermissionStatus.granted) {
        permissionDenied = true;
        deniedPermissionName = "Camera";
        callStatus = "Camera permission denied";
        notifyListeners();
        return;
      }
      isSpeakerOn = true;
      _callService.toggleSpeaker(true);
    }

    permissionDenied = false;
    deniedPermissionName = null;
    notifyListeners();

    if (!_initializedService) {
      await _proceedWithConnection();
    }
  }

  Future<void> _proceedWithConnection() async {
    if (_initializedService || peerIp == null) return;
    _initializedService = true;

    // Ensure connection to peer is active before sending signaling
    if (!SocketService.isConnected) {
      try {
        await _socketService.connectToHost(peerIp!);
      } catch (e) {
        Logger.log("Call pre-connection to $peerIp: $e");
      }
    }

    await _callService.init(
      isVideo: isVideo,
      onRemote: (stream) {
        Logger.log("Remote stream attached in ViewModel");
        notifyListeners();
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

    if (isReceiving) {
      acceptCall();
    } else {
      callPeer(peerIp!);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && permissionDenied) {
      _checkPermissionsAndConnect();
    }
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }

  void switchToAudioCall() {
    isVideo = false;
    permissionDenied = false;
    deniedPermissionName = null;
    notifyListeners();
    _checkPermissionsAndConnect();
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
      await _callService.startCall(isVideo: isVideo);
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
    _socketService.sendCallRequest(ip, isVideo: isVideo);
  }

  void acceptCall() {
    _socketService.acceptCall(isVideo: isVideo);
    isReceiving = false;
    callStatus = "Waiting for connection...";
    notifyListeners();
  }

  void toggleMute() {
    isMuted = !isMuted;
    _callService.toggleMute(isMuted);
    notifyListeners();
  }

  void toggleVideo() {
    isVideoOff = !isVideoOff;
    _callService.toggleVideo(isVideoOff);
    notifyListeners();
  }

  void switchCamera() async {
    await _callService.switchCamera();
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
        peerName: (peerName != null && peerName!.isNotEmpty) ? peerName! : peerIp!,
        timestamp: DateTime.now(),
        duration: callDuration,
        isIncoming: isReceiving,
        wasAccepted: _wasConnected,
        isVideo: isVideo,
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
    WidgetsBinding.instance.removeObserver(this);
    _isDisposed = true;
    _stopCallTimer();
    _callService.dispose();
    super.dispose();
  }
}
