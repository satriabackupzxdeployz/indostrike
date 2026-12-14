import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector4;

import 'vec3.dart';

/// Snapshot pose kamera ARCore yang dikirim native ke Dart (20 Hz).
class ArFrame {
  const ArFrame({
    required this.timestamp,
    required this.tracking,
    required this.fallback,
    required this.fps,
    required this.planes,
    required this.width,
    required this.height,
    required this.camera,
    required this.forward,
    required this.right,
    required this.viewProjection,
  });

  final int timestamp;
  final String tracking;
  final bool fallback;
  final double fps;
  final int planes;
  final int width;
  final int height;
  final Vec3 camera;
  final Vec3 forward;
  final Vec3 right;
  final Matrix4 viewProjection;

  bool get isTracking => tracking == 'TRACKING' || tracking == 'FALLBACK';

  static final Matrix4 _identity = Matrix4.identity();

  factory ArFrame.fromMap(dynamic map) {
    if (map is! Map) {
      return ArFrame(
        timestamp: 0,
        tracking: 'FALLBACK',
        fallback: true,
        fps: 0,
        planes: 0,
        width: 1,
        height: 1,
        camera: Vec3.zero,
        forward: const Vec3(0, 0, -1),
        right: const Vec3(1, 0, 0),
        viewProjection: _identity,
      );
    }
    final rawMatrix = map['viewProjection'];
    Matrix4 matrix;
    if (rawMatrix is List && rawMatrix.length == 16) {
      matrix = Matrix4.fromList(
          rawMatrix.map((e) => (e as num).toDouble()).toList());
    } else {
      matrix = _identity;
    }
    return ArFrame(
      timestamp: (map['ts'] as num?)?.toInt() ?? 0,
      tracking: (map['tracking'] as String?) ?? 'FALLBACK',
      fallback: map['fallback'] == true,
      fps: (map['fps'] as num?)?.toDouble() ?? 0,
      planes: (map['planes'] as num?)?.toInt() ?? 0,
      width: (map['width'] as num?)?.toInt() ?? 1,
      height: (map['height'] as num?)?.toInt() ?? 1,
      camera: Vec3.from(map['camera']),
      forward: Vec3.tryFrom(map['forward']) ?? const Vec3(0, 0, -1),
      right: Vec3.tryFrom(map['right']) ?? const Vec3(1, 0, 0),
      viewProjection: matrix,
    );
  }

  /// Proyeksi titik dunia nyata ke koordinat layar untuk billboard nama + HP bar.
  Offset? project(Vec3 world, Size size) {
    final clip =
        viewProjection.transform(Vector4(world.x, world.y, world.z, 1));
    if (clip.w <= 0.0001) return null;
    final ndcX = clip.x / clip.w;
    final ndcY = clip.y / clip.w;
    return Offset(
        (ndcX + 1) * 0.5 * size.width, (1 - ndcY) * 0.5 * size.height);
  }

  double distanceTo(Vec3 world) => camera.distanceTo(world);

  double billboardScale(Vec3 world) {
    final distance = distanceTo(world).clamp(0.5, 30).toDouble();
    return (2.4 / (distance + 1.2)).clamp(0.35, 1.6);
  }

  /// Arah serangan relatif terhadap kamera, dalam derajat, untuk Hit Direction Indicator.
  double directionDegrees(Vec3 attackerPosition) {
    final toAttacker = (attackerPosition - camera).normalized();
    final forwardFlat = Vec3(forward.x, 0, forward.z).normalized();
    final rightFlat = Vec3(right.x, 0, right.z).normalized();
    final dotForward = toAttacker.dot(forwardFlat);
    final dotRight = toAttacker.dot(rightFlat);
    return (math.atan2(dotRight, dotForward) * 180 / math.pi);
  }
}
