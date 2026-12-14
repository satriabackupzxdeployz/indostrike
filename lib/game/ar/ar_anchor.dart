import '../../models/vec3.dart';

enum ArAnchorKind {
  player('player'),
  projectile('projectile'),
  dropBox('dropbox'),
  prop('prop'),
  effect('effect');

  const ArAnchorKind(this.wire);
  final String wire;
}

class ArAnchor {
  const ArAnchor({
    required this.id,
    required this.kind,
    required this.position,
    required this.shape,
    this.color = const [0.9, 0.9, 0.9, 1],
    this.scale = 1,
    this.yaw = 0,
  });

  final String id;
  final ArAnchorKind kind;
  final Vec3 position;
  final String shape;
  final List<double> color;
  final double scale;
  final double yaw;

  Map<String, dynamic> toChannel() => {
        'id': id,
        'kind': kind.wire,
        'x': position.x,
        'y': position.y,
        'z': position.z,
        'shape': shape,
        'color': color,
        'scale': scale,
        'yaw': yaw,
      };
}
