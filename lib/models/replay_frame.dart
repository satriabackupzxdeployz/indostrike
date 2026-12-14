import 'vec3.dart';

/// Ring buffer 3 detik untuk Kill Cam dari POV si pembunuh.
class ReplayFrame {
  const ReplayFrame({
    required this.at,
    required this.camera,
    required this.forward,
    required this.yaw,
    required this.weaponId,
    required this.victimPosition,
  });

  final DateTime at;
  final Vec3 camera;
  final Vec3 forward;
  final double yaw;
  final String weaponId;
  final Vec3 victimPosition;
}
