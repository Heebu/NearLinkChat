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

  // Use a simple configuration. Local-first; STUN optional.
  final Map<String, dynamic> _iceServers = {
    "iceServers": [
      {"urls": "stun:stun.l.google.com:19302"}
    ]
  };

  bool _initialized = false;

  /// Initialize: register signaling handler to receive SDP/ICE via SocketService
  Future<void> init({OnRemoteStream? onRemote, OnCallState? onState}) async {
    if (_initialized) return;

    // assign to the class fields explicitly (avoid shadowing)
    this.onRemoteStream = onRemote;
    this.onCallState = onState;

    // Register handler to receive Map<String, dynamic> messages from SocketService
    SocketService.setOnMessageHandler(_onSignalingMessageMap);
    Logger.log("CallService initialized & listening for signaling messages.");
    _initialized = true;
  }

  Future<void> dispose() async {
    await hangUp();
    _initialized = false;
    // reset handler to a no-op that accepts Map<String,dynamic>
    SocketService.setOnMessageHandler((_) {});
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

    // When a remote track/stream is added
    _pc!.onTrack = (RTCTrackEvent event) {
      if (event.streams.isNotEmpty) {
        Logger.log("Remote stream received (onTrack).");
        onRemoteStream?.call(event.streams[0]);
      }
    };

    // Fallback for older API: onAddStream (some platforms)
    try {
      _pc!.onAddStream = (MediaStream stream) {
        Logger.log("Remote stream (onAddStream) received.");
        onRemoteStream?.call(stream);
      };
    } catch (_) {
      // ignore if not supported on some platforms
    }

    // ICE candidate discovered locally -> send to remote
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
        SocketService.sendSignalingMessage(jsonEncode(payload));
        Logger.log("Local ICE candidate sent.");
      }
    };

    // Connection state changes
    try {
      _pc!.onConnectionState = (RTCPeerConnectionState state) {
        Logger.log("PeerConnection state: $state");
        onCallState?.call(state.toString());
      };
    } catch (_) {
      // Some versions/platforms may expose different events — ignore if missing
    }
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
        // Add each audio track
        for (var track in _localStream!.getAudioTracks()) {
          try {
            _pc!.addTrack(track, _localStream!);
          } catch (e) {
            // Some versions may require addStream fallback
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

  /// Caller: create an offer and send via socket signaling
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

      SocketService.sendSignalingMessage(jsonEncode(payload));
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
      SocketService.sendSignalingMessage(jsonEncode(payload));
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
      if (candidateData == null) return;
      // Accept either nested or flat candidate object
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

  Future<void> _handleHangup() async {
    Logger.log("Remote requested hangup.");
    await hangUp();
  }

  // ---------------------- Signaling message entry point ----------------------

  /// SocketService will call this with parsed JSON Map
  void _onSignalingMessageMap(Map<String, dynamic> msg) {
    try {
      if (msg.isEmpty) return;
      final type = msg['type']?.toString();

      Logger.log("Signaling message received: $type");

      if (type == 'offer') {
        final sdp = msg['sdp']?.toString() ?? '';
        _handleOffer(sdp);
      } else if (type == 'answer') {
        final sdp = msg['sdp']?.toString() ?? '';
        _handleAnswer(sdp);
      } else if (type == 'candidate') {
        final candidateData = msg['candidate'] ?? msg;
        if (candidateData is Map<String, dynamic>) {
          _handleCandidate(candidateData);
        } else {
          Logger.log("Candidate data is not a map: $candidateData");
        }
      } else if (type == 'hangup') {
        _handleHangup();
      } else {
        // Unknown / other message types can be handled by UI
        Logger.log("Unhandled signaling type: $type");
      }
    } catch (e) {
      Logger.log("Signaling parse error: $e");
    }
  }

  // ---------------------- Hangup & Cleanup ----------------------

  Future<void> hangUp() async {
    try {
      // notify remote
      final hang = jsonEncode({'type': 'hangup'});
      SocketService.sendSignalingMessage(hang);

      // cleanup local media & pc
      try {
        await _localStream?.dispose();
      } catch (_) {}
      _localStream = null;

      try {
        await _pc?.close();
      } catch (_) {}
      _pc = null;

      onCallState?.call('ended');
      Logger.log("Call ended and resources cleaned.");
    } catch (e) {
      Logger.log("Hangup error: $e");
    }
  }
}
