import 'dart:async';
import 'dart:convert';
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

  // Empty ICE servers: LAN-only, no STUN/TURN needed.
  final Map<String, dynamic> _iceServers = {
    "iceServers": []
  };

  bool _initialized = false;

  /// Initialize: register signaling handler to receive SDP/ICE via SocketService
  Future<void> init({OnRemoteStream? onRemote, OnCallState? onState}) async {
    if (_initialized) return;

    this.onRemoteStream = onRemote;
    this.onCallState = onState;

    // Listen to rawMessageStream for signaling messages
    _signalingSubscription = SocketService().rawMessageStream.listen(_onSignalingMessageMap);
    
    Logger.log("CallService initialized & listening for signaling messages.");
    _initialized = true;
  }

  Future<void> dispose() async {
    await hangUp();
    _signalingSubscription?.cancel();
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
        onRemoteStream?.call(event.streams[0]);
      }
    };

    try {
      _pc!.onAddStream = (MediaStream stream) {
        Logger.log("Remote stream (onAddStream) received.");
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

  Future<void> _getUserMediaAndAdd() async {
    if (_localStream != null) return;

    final mediaConstraints = {
      'audio': true,
      'video': false,
    };

    try {
      _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      if (_localStream != null && _pc != null) {
        for (var track in _localStream!.getAudioTracks()) {
          try {
            _pc!.addTrack(track, _localStream!);
          } catch (e) {
            try {
              _pc!.addStream(_localStream!);
            } catch (_) {}
          }
        }
      }
      Logger.log("Local media acquired and added to PeerConnection.");
    } catch (e) {
      Logger.log("Failed to get user media: $e");
      rethrow;
    }
  }

  // ---------------------- Caller: start call ----------------------

  Future<void> startCall() async {
    try {
      await _createPeerConnection();
      await _getUserMediaAndAdd();

      final offer = await _pc!.createOffer();
      await _pc!.setLocalDescription(offer);

      final payload = {
        'type': 'offer',
        'sdp': offer.sdp,
      };

      SocketService.sendMessage(payload);
      onCallState?.call('offer_sent');
      Logger.log("Offer sent.");
    } catch (e) {
      Logger.log("startCall error: $e");
      rethrow;
    }
  }

  // ---------------------- Callee / Signaling handlers ----------------------

  Future<void> _handleOffer(String sdp) async {
    try {
      await _createPeerConnection();
      await _getUserMediaAndAdd();

      final desc = RTCSessionDescription(sdp, 'offer');
      await _pc!.setRemoteDescription(desc);

      final answer = await _pc!.createAnswer();
      await _pc!.setLocalDescription(answer);

      final payload = {
        'type': 'answer',
        'sdp': answer.sdp,
      };
      SocketService.sendMessage(payload);
      onCallState?.call('answer_sent');
      Logger.log("Answer sent.");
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
          : candidateData as Map<String, dynamic>;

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
        _handleOffer(msg['sdp']?.toString() ?? '');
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

      await _localStream?.dispose();
      _localStream = null;

      await _pc?.close();
      _pc = null;

      onCallState?.call('ended');
      Logger.log("Call ended.");
    } catch (e) {
      Logger.log("Hangup error: $e");
    }
  }

  void toggleMute(bool isMuted) {
    if (_localStream != null) {
      for (var track in _localStream!.getAudioTracks()) {
        track.enabled = !isMuted;
      }
      Logger.log(isMuted ? "Microphone muted" : "Microphone unmuted");
    }
  }

  void toggleSpeaker(bool isSpeakerOn) {
    Helper.setSpeakerphoneOn(isSpeakerOn);
    Logger.log(isSpeakerOn ? "Speakerphone ON" : "Speakerphone OFF");
  }
}
