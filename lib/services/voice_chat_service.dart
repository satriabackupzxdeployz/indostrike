import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../models/game_event.dart';
import 'firebase_service.dart';

abstract class VoiceChatService {
  Future<void> initialize(
      {required String roomCode,
      required String playerId,
      required List<String> peers});
  Future<void> ensurePeer(String peerId);
  Future<void> setPushToTalk(bool pressed);
  Future<void> shout(String lineId, String playerName);
  Future<void> dispose();
  bool get isTalking;
}

/// Voice chat P2P WebRTC. Firebase TETAP cuma membawa JSON signaling
/// (offer / answer / ICE), bukan audio. Audio mengalir langsung peer-to-peer.
/// Kalau mic tidak diizinkan, layanan tetap hidup lewat teriakan cepat (event sfx).
class WebRtcVoiceChatService implements VoiceChatService {
  WebRtcVoiceChatService(this._firebase);

  final FirebaseService _firebase;
  final Map<String, RTCPeerConnection> _connections = {};
  final Map<String, MediaStream> _remoteStreams = {};
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Set<String> _offered = {};
  MediaStream? _localStream;
  String _roomCode = '';
  String _playerId = '';
  bool _talking = false;
  bool _disposed = false;

  @override
  bool get isTalking => _talking;

  @override
  Future<void> initialize({
    required String roomCode,
    required String playerId,
    required List<String> peers,
  }) async {
    _roomCode = roomCode;
    _playerId = playerId;
    try {
      _localStream =
          await navigator.mediaDevices.getUserMedia(<String, dynamic>{
        'audio': <String, dynamic>{
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
      for (final track in _localStream!.getAudioTracks()) {
        track.enabled = false;
      }
    } catch (_) {
      _localStream = null;
    }

    _subscriptions.add(
      _firebase.voiceSignalStream(roomCode, playerId).listen(_onSignal),
    );
    for (final peer in peers) {
      unawaited(ensurePeer(peer));
    }
  }

  @override
  Future<void> ensurePeer(String peerId) async {
    if (_disposed ||
        _roomCode.isEmpty ||
        peerId.isEmpty ||
        peerId == _playerId) {
      return;
    }
    if (_playerId.compareTo(peerId) > 0) return;
    if (!_offered.add(peerId)) return;
    unawaited(_createOffer(peerId));
  }

  Future<RTCPeerConnection> _buildConnection(String peerId) async {
    final existing = _connections[peerId];
    if (existing != null) return existing;
    final connection = await createPeerConnection(<String, dynamic>{
      'iceServers': [
        {
          'urls': [
            'stun:stun.l.google.com:19302',
            'stun:stun1.l.google.com:19302',
          ],
        },
      ],
      'sdpSemantics': 'unified-plan',
    });
    connection.onIceCandidate = (RTCIceCandidate candidate) {
      unawaited(_firebase.sendVoiceSignal(_roomCode, peerId, <String, dynamic>{
        'from': _playerId,
        'kind': 'ice',
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      }));
    };
    connection.onAddStream = (MediaStream stream) {
      _remoteStreams[peerId] = stream;
    };
    if (_localStream != null) {
      await connection.addStream(_localStream!);
    }
    _connections[peerId] = connection;
    return connection;
  }

  Future<void> _createOffer(String peerId) async {
    if (_disposed) return;
    final connection = await _buildConnection(peerId);
    final offer = await connection.createOffer(<String, dynamic>{
      'offerToReceiveAudio': 1,
      'offerToReceiveVideo': 0,
    });
    await connection.setLocalDescription(offer);
    await _firebase.sendVoiceSignal(_roomCode, peerId, <String, dynamic>{
      'from': _playerId,
      'kind': 'offer',
      'sdp': offer.sdp,
      'type': offer.type,
    });
  }

  Future<void> _onSignal(Map<String, dynamic> signal) async {
    if (_disposed) return;
    final peerId = (signal['from'] as String?) ?? '';
    if (peerId.isEmpty || peerId == _playerId) return;
    final connection = await _buildConnection(peerId);
    switch (signal['kind']) {
      case 'offer':
        await connection.setRemoteDescription(
          RTCSessionDescription(
              signal['sdp'] as String, signal['type'] as String),
        );
        final answer = await connection.createAnswer(<String, dynamic>{
          'offerToReceiveAudio': 1,
          'offerToReceiveVideo': 0,
        });
        await connection.setLocalDescription(answer);
        await _firebase.sendVoiceSignal(_roomCode, peerId, <String, dynamic>{
          'from': _playerId,
          'kind': 'answer',
          'sdp': answer.sdp,
          'type': answer.type,
        });
      case 'answer':
        await connection.setRemoteDescription(
          RTCSessionDescription(
              signal['sdp'] as String, signal['type'] as String),
        );
      case 'ice':
        await connection.addCandidate(
          RTCIceCandidate(
            signal['candidate'] as String? ?? '',
            signal['sdpMid'] as String?,
            (signal['sdpMLineIndex'] as num?)?.toInt() ?? 0,
          ),
        );
    }
  }

  @override
  Future<void> setPushToTalk(bool pressed) async {
    _talking = pressed;
    final stream = _localStream;
    if (stream == null) return;
    for (final track in stream.getAudioTracks()) {
      track.enabled = pressed;
    }
  }

  /// Teriakan otomatis: event sfx + file audio lokal yang sama di semua HP.
  @override
  Future<void> shout(String lineId, String playerName) async {
    if (_roomCode.isEmpty) return;
    await _firebase.sendEvent(
      _roomCode,
      GameEvent.voiceShout(
          senderId: _playerId, senderName: playerName, lineId: lineId),
    );
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    for (final connection in _connections.values) {
      await connection.close();
    }
    _connections.clear();
    _offered.clear();
    _remoteStreams.clear();
    await _localStream?.dispose();
    _localStream = null;
  }
}
