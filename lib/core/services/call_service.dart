import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '/core/utils/logger.dart';
import '/core/services/socket_service.dart';

typedef OnRemoteStream = void Function(MediaStream stream);
typedef OnCallState = void Function(String state);

class CallService {
  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  OnRemoteStream? onRemoteStream;
  OnCallState? onCallState;
  
  StreamSubscription? _signalingSubscription;

  bool get isBusy => _pc != null || _localStream != null;

  // Video renderers for WebRTC video calling
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();
  bool _renderersInitialized = false;

  bool _isMuted = false;
  bool _isVideoOff = false;
  bool isVideoCall = false;

  // Empty ICE servers: LAN-only, no STUN/TURN needed.
  final Map<String, dynamic> _iceServers = {
    "iceServers": []
  };

  bool _initialized = false;

  /// Initialize video renderers for local and remote streams
  Future<void> initRenderers() async {
    if (_renderersInitialized) return;
    try {
      await localRenderer.initialize();
      await remoteRenderer.initialize();
      _renderersInitialized = true;
      Logger.log("WebRTC video renderers initialized.");
    } catch (e) {
      Logger.log("Error initializing video renderers: $e");
    }
  }

  /// Initialize: register signaling handler to receive SDP/ICE via SocketService
  Future<void> init({OnRemoteStream? onRemote, OnCallState? onState, bool isVideo = false}) async {
    isVideoCall = isVideo;
    onRemoteStream = onRemote;
    onCallState = onState;

    if (isVideo) {
      await initRenderers();
    }

    if (_initialized) return;

    // Listen to rawMessageStream for signaling messages
    _signalingSubscription = SocketService().rawMessageStream.listen(_onSignalingMessageMap);
    
    Logger.log("CallService initialized & listening for signaling messages (isVideo: $isVideo).");
    _initialized = true;
  }

  Future<void> dispose() async {
    await hangUp();
    _signalingSubscription?.cancel();
    if (_renderersInitialized) {
      try {
        localRenderer.srcObject = null;
        await localRenderer.dispose();
        remoteRenderer.srcObject = null;
        await remoteRenderer.dispose();
        _renderersInitialized = false;
      } catch (e) {
        Logger.log("Error disposing renderers: $e");
      }
    }
    _initialized = false;
  }

  // ---------------------- PeerConnection & Media ----------------------

  Future<void> _createPeerConnection() async {
    if (_pc != null) return;

    _pc = await createPeerConnection(_iceServers, <String, dynamic>{
      'mandatory': {},
      'optional': [
        {'DtlsSrtpKeyAgreement': true},
      ],
    });

    _pc!.onTrack = (RTCTrackEvent event) {
      if (event.streams.isNotEmpty) {
        Logger.log("Remote stream received (onTrack).");
        final stream = event.streams[0];
        remoteRenderer.srcObject = stream;
        onRemoteStream?.call(stream);
      }
    };

    try {
      _pc!.onAddStream = (MediaStream stream) {
        Logger.log("Remote stream (onAddStream) received.");
        remoteRenderer.srcObject = stream;
        onRemoteStream?.call(stream);
      };
    } catch (_) {}

    _pc!.onIceCandidate = (RTCIceCandidate? candidate) {
      if (candidate == null) return;
      if (candidate.candidate != null && candidate.candidate!.isNotEmpty) {
        final payload = {
          'type': 'candidate',
          'candidate': {
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          }
        };
        SocketService.sendMessage(payload);
        Logger.log("Local ICE candidate sent.");
      }
    };

    _pc!.onConnectionState = (RTCPeerConnectionState state) {
      Logger.log("PeerConnection state: $state");
      onCallState?.call(state.toString());
    };
  }

  Future<void> _getUserMediaAndAdd({bool isVideo = false}) async {
    if (_localStream != null) return;
    isVideoCall = isVideo;

    final mediaConstraints = {
      'audio': true,
      'video': isVideo
          ? {
              'facingMode': 'user',
              'optional': [],
              'mandatory': {
                'minWidth': '640',
                'minHeight': '480',
                'minFrameRate': '30',
              },
            }
          : false,
    };

    try {
      _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      
      if (isVideo) {
        if (!_renderersInitialized) {
          await initRenderers();
        }
        localRenderer.srcObject = _localStream;
      }

      if (_localStream != null && _pc != null) {
        for (var track in _localStream!.getTracks()) {
          try {
            _pc!.addTrack(track, _localStream!);
          } catch (e) {
            try {
              _pc!.addStream(_localStream!);
            } catch (_) {}
          }
        }
      }

      // Apply initial state if already set
      if (_isMuted) toggleMute(true);
      if (_isVideoOff) toggleVideo(true);

      Logger.log("Local media (${isVideo ? 'video+audio' : 'audio only'}) acquired and added to PeerConnection.");
    } catch (e) {
      Logger.log("Failed to get user media: $e");
      rethrow;
    }
  }

  // ---------------------- Caller: start call ----------------------

  Future<void> startCall({bool isVideo = false}) async {
    try {
      isVideoCall = isVideo;
      if (isVideo) await initRenderers();
      await _createPeerConnection();
      await _getUserMediaAndAdd(isVideo: isVideo);

      final offer = await _pc!.createOffer();
      await _pc!.setLocalDescription(offer);

      final payload = {
        'type': 'offer',
        'sdp': offer.sdp,
        'isVideo': isVideo,
      };

      SocketService.sendMessage(payload);
      onCallState?.call('offer_sent');
      Logger.log("Offer sent (isVideo: $isVideo).");
    } catch (e) {
      Logger.log("startCall error: $e");
      rethrow;
    }
  }

  // ---------------------- Callee / Signaling handlers ----------------------

  Future<void> _handleOffer(String sdp, {bool isVideo = false}) async {
    try {
      isVideoCall = isVideo;
      if (isVideo) await initRenderers();
      await _createPeerConnection();
      await _getUserMediaAndAdd(isVideo: isVideo);

      final desc = RTCSessionDescription(sdp, 'offer');
      await _pc!.setRemoteDescription(desc);

      final answer = await _pc!.createAnswer();
      await _pc!.setLocalDescription(answer);

      final payload = {
        'type': 'answer',
        'sdp': answer.sdp,
        'isVideo': isVideo,
      };
      SocketService.sendMessage(payload);
      onCallState?.call('answer_sent');
      Logger.log("Answer sent (isVideo: $isVideo).");
    } catch (e) {
      Logger.log("handleOffer error: $e");
    }
  }

  Future<void> _handleAnswer(String sdp) async {
    try {
      final desc = RTCSessionDescription(sdp, 'answer');
      await _pc!.setRemoteDescription(desc);
      onCallState?.call('connected');
      Logger.log("Remote answer set - call established.");
    } catch (e) {
      Logger.log("handleAnswer error: $e");
    }
  }

  Future<void> _handleCandidate(Map<String, dynamic> candidateData) async {
    try {
      final cand = candidateData['candidate'] is Map<String, dynamic>
          ? candidateData['candidate'] as Map<String, dynamic>
          : candidateData;

      final candidate = RTCIceCandidate(
        cand['candidate']?.toString() ?? '',
        cand['sdpMid']?.toString(),
        cand['sdpMLineIndex'] is int
            ? cand['sdpMLineIndex'] as int
            : int.tryParse(cand['sdpMLineIndex']?.toString() ?? '') ?? 0,
      );

      await _pc?.addCandidate(candidate);
      Logger.log("Remote ICE candidate added.");
    } catch (e) {
      Logger.log("Error adding candidate: $e");
    }
  }

  void _onSignalingMessageMap(Map<String, dynamic> msg) {
    try {
      final type = msg['type']?.toString();
      if (type == 'offer') {
        final isOfferVideo = msg['isVideo'] == true || isVideoCall;
        _handleOffer(msg['sdp']?.toString() ?? '', isVideo: isOfferVideo);
      } else if (type == 'answer') {
        _handleAnswer(msg['sdp']?.toString() ?? '');
      } else if (type == 'candidate') {
        _handleCandidate(msg['candidate'] ?? msg);
      } else if (type == 'hangup') {
        hangUp(notifyRemote: false);
      }
    } catch (e) {
      Logger.log("Signaling parse error: $e");
    }
  }

  Future<void> hangUp({bool notifyRemote = true}) async {
    try {
      if (notifyRemote) {
        SocketService.sendMessage({'type': 'hangup'});
      }

      localRenderer.srcObject = null;
      remoteRenderer.srcObject = null;

      await _localStream?.dispose();
      _localStream = null;

      await _pc?.close();
      _pc = null;

      _isMuted = false;
      _isVideoOff = false;
      isVideoCall = false;

      onCallState?.call('ended');
      Logger.log("Call ended.");
    } catch (e) {
      Logger.log("Hangup error: $e");
    }
  }

  void toggleMute(bool isMuted) {
    _isMuted = isMuted;
    if (_localStream != null) {
      for (var track in _localStream!.getAudioTracks()) {
        track.enabled = !isMuted;
      }
      Logger.log(isMuted ? "Microphone muted" : "Microphone unmuted");
    }
  }

  void toggleVideo(bool isVideoOff) {
    _isVideoOff = isVideoOff;
    if (_localStream != null) {
      for (var track in _localStream!.getVideoTracks()) {
        track.enabled = !isVideoOff;
      }
      Logger.log(isVideoOff ? "Video track disabled" : "Video track enabled");
    }
  }

  Future<void> switchCamera() async {
    if (_localStream != null) {
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isNotEmpty) {
        try {
          await Helper.switchCamera(videoTracks.first);
          Logger.log("Camera switched.");
        } catch (e) {
          Logger.log("Could not switch camera: $e");
        }
      }
    }
  }

  void toggleSpeaker(bool isSpeakerOn) {
    Helper.setSpeakerphoneOn(isSpeakerOn);
    Logger.log(isSpeakerOn ? "Speakerphone ON" : "Speakerphone OFF");
  }
}
