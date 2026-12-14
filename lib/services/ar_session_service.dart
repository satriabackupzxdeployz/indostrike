import 'dart:async';

import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../game/ar/ar_anchor.dart';
import '../models/ar_frame.dart';
import '../models/vec3.dart';

class ArCapability {
  const ArCapability({
    required this.arCoreSupported,
    required this.hasRearCamera,
    required this.availability,
    required this.device,
    required this.sdkInt,
  });

  final bool arCoreSupported;
  final bool hasRearCamera;
  final String availability;
  final String device;
  final int sdkInt;

  bool get canUseAr => arCoreSupported && hasRearCamera && sdkInt >= 26;

  factory ArCapability.fromMap(dynamic map) {
    if (map is! Map) {
      return const ArCapability(
        arCoreSupported: false,
        hasRearCamera: false,
        availability: 'UNKNOWN',
        device: '',
        sdkInt: 0,
      );
    }
    return ArCapability(
      arCoreSupported: map['arCoreSupported'] == true,
      hasRearCamera: map['hasRearCamera'] == true,
      availability: (map['availability'] as String?) ?? 'UNKNOWN',
      device: (map['device'] as String?) ?? '',
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Jembatan MethodChannel/EventChannel ke GLSurfaceView ARCore di MainActivity.
class ArSessionService {
  ArSessionService();

  final MethodChannel _device = const MethodChannel(AppConstants.deviceChannel);
  final StreamController<ArFrame> _frames =
      StreamController<ArFrame>.broadcast();
  MethodChannel? _ar;
  StreamSubscription<dynamic>? _frameSubscription;
  ArFrame _latest = ArFrame.fromMap(null);
  bool _attached = false;
  Map<String, dynamic>? _pendingFallbackPose;
  Map<String, dynamic>? _pendingHands;
  Map<String, dynamic>? _pendingOrigin;
  Map<String, dynamic>? _pendingShrinkCircle;
  Map<String, dynamic>? _pendingQuality;
  Map<String, dynamic>? _pendingOriginMarker;

  Stream<ArFrame> get frames => _frames.stream;
  ArFrame get latest => _latest;

  Future<ArCapability> checkSupport() async {
    try {
      final result =
          await _device.invokeMethod<Map<dynamic, dynamic>>('checkArSupport');
      return ArCapability.fromMap(result);
    } on PlatformException {
      return const ArCapability(
        arCoreSupported: false,
        hasRearCamera: false,
        availability: 'PLATFORM_ERROR',
        device: '',
        sdkInt: 0,
      );
    }
  }

  void attachView(int viewId) {
    _attached = true;
    _ar = MethodChannel('${AppConstants.arMethodChannelPrefix}$viewId');
    final channel = EventChannel('${AppConstants.arFrameChannelPrefix}$viewId');
    _frameSubscription?.cancel();
    _frameSubscription = channel.receiveBroadcastStream().listen(
      (payload) {
        _latest = ArFrame.fromMap(payload);
        if (!_frames.isClosed) _frames.add(_latest);
      },
      onError: (Object error) {
        _latest = ArFrame.fromMap(null);
        if (!_frames.isClosed) _frames.add(_latest);
      },
    );
  }

  Future<bool> start({required bool fallback}) async {
    final channel = _ar;
    if (channel == null) return true;
    try {
      final result = await channel
          .invokeMethod<Map<dynamic, dynamic>>('start', {'fallback': fallback});
      await channel.invokeMethod<void>('resume');
      await _replayPending();
      return result?['fallback'] == true;
    } on PlatformException {
      return true;
    }
  }

  Future<void> pause() async {
    try {
      await _ar?.invokeMethod<void>('pause');
    } on PlatformException {
      return;
    }
  }

  Future<void> resume() async {
    try {
      await _ar?.invokeMethod<void>('resume');
    } on PlatformException {
      return;
    }
  }

  Future<void> stop() async {
    try {
      await _ar?.invokeMethod<void>('stop');
    } on PlatformException {
      return;
    }
  }

  Future<Vec3?> hitTest({required double x, required double y}) async {
    if (!_attached || _ar == null) return null;
    try {
      final result = await _ar!
          .invokeMethod<Map<dynamic, dynamic>>('hitTest', {'x': x, 'y': y});
      return Vec3.tryFrom(result);
    } on PlatformException {
      return null;
    }
  }

  Future<void> setSharedOrigin(Vec3 position, double yaw) async {
    try {
      _pendingOrigin = {
        'x': position.x,
        'y': position.y,
        'z': position.z,
        'yaw': yaw,
      };
      await _ar?.invokeMethod<void>('setOrigin', _pendingOrigin!);
    } on PlatformException {
      return;
    }
  }

  Future<void> setFallbackPose({
    required Vec3 position,
    required double yaw,
    required double pitch,
  }) async {
    try {
      _pendingFallbackPose = {
        'x': position.x,
        'y': position.y,
        'z': position.z,
        'yaw': yaw,
        'pitch': pitch,
      };
      await _ar?.invokeMethod<void>('setFallbackPose', _pendingFallbackPose!);
    } on PlatformException {
      return;
    }
  }

  Future<void> setAnchors(List<ArAnchor> anchors) async {
    if (_ar == null) return;
    try {
      await _ar!.invokeMethod<void>(
        'setAnchors',
        {'anchors': anchors.map((anchor) => anchor.toChannel()).toList()},
      );
    } on PlatformException {
      return;
    }
  }

  Future<void> removeAnchor(String id) async {
    try {
      await _ar?.invokeMethod<void>('removeAnchor', {'id': id});
    } on PlatformException {
      return;
    }
  }

  Future<void> setHands({
    required String weaponId,
    required String state,
    required double progress,
    required bool aim,
    List<double>? color,
  }) async {
    try {
      _pendingHands = {
        'weaponId': weaponId,
        'state': state,
        'progress': progress,
        'aim': aim,
        if (color != null) 'color': color,
      };
      await _ar?.invokeMethod<void>('setHands', _pendingHands!);
    } on PlatformException {
      return;
    }
  }

  Future<void> setShrinkCircle(double radius) async {
    try {
      _pendingShrinkCircle = {'radius': radius};
      await _ar?.invokeMethod<void>('setShrinkCircle', _pendingShrinkCircle!);
    } on PlatformException {
      return;
    }
  }

  Future<void> setOriginMarkerVisible(bool visible) async {
    try {
      _pendingOriginMarker = {'visible': visible};
      await _ar?.invokeMethod<void>(
          'setOriginMarkerVisible', _pendingOriginMarker!);
    } on PlatformException {
      return;
    }
  }

  Future<void> setQuality(int level) async {
    try {
      _pendingQuality = {'level': level};
      await _ar?.invokeMethod<void>('setQuality', _pendingQuality!);
    } on PlatformException {
      return;
    }
  }

  Future<void> _replayPending() async {
    final channel = _ar;
    if (channel == null) return;
    for (final entry in <MapEntry<String, Map<String, dynamic>?>>[
      MapEntry('setFallbackPose', _pendingFallbackPose),
      MapEntry('setOrigin', _pendingOrigin),
      MapEntry('setHands', _pendingHands),
      MapEntry('setShrinkCircle', _pendingShrinkCircle),
      MapEntry('setQuality', _pendingQuality),
      MapEntry('setOriginMarkerVisible', _pendingOriginMarker),
    ]) {
      final payload = entry.value;
      if (payload == null) continue;
      try {
        await channel.invokeMethod<void>(entry.key, payload);
      } on PlatformException {
        continue;
      }
    }
  }

  Future<void> dispose() async {
    await _frameSubscription?.cancel();
    _frameSubscription = null;
    await _frames.close();
  }
}
