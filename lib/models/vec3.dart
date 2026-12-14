import 'dart:math' as math;

class Vec3 {
  const Vec3(this.x, this.y, this.z);

  static const Vec3 zero = Vec3(0, 0, 0);
  static const Vec3 up = Vec3(0, 1, 0);

  final double x;
  final double y;
  final double z;

  Vec3 operator +(Vec3 other) => Vec3(x + other.x, y + other.y, z + other.z);
  Vec3 operator -(Vec3 other) => Vec3(x - other.x, y - other.y, z - other.z);
  Vec3 operator *(double scalar) => Vec3(x * scalar, y * scalar, z * scalar);
  Vec3 operator /(double scalar) => Vec3(x / scalar, y / scalar, z / scalar);
  Vec3 operator -() => Vec3(-x, -y, -z);

  double get length => math.sqrt(x * x + y * y + z * z);
  double get lengthSquared => x * x + y * y + z * z;
  double distanceTo(Vec3 other) => (this - other).length;

  Vec3 normalized() {
    final l = length;
    return l < 1e-8 ? Vec3.zero : this / l;
  }

  double dot(Vec3 other) => x * other.x + y * other.y + z * other.z;

  Vec3 withY(double value) => Vec3(x, value, z);

  Vec3 lerp(Vec3 other, double t) => this + (other - this) * t;

  Map<String, double> toJson() => {'x': x, 'y': y, 'z': z};

  static Vec3? tryFrom(dynamic json) {
    if (json is! Map) return null;
    final x = (json['x'] as num?)?.toDouble();
    final y = (json['y'] as num?)?.toDouble();
    final z = (json['z'] as num?)?.toDouble();
    if (x == null || y == null || z == null) return null;
    return Vec3(x, y, z);
  }

  static Vec3 from(dynamic json) => tryFrom(json) ?? zero;

  @override
  String toString() =>
      'Vec3(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})';

  @override
  bool operator ==(Object other) =>
      other is Vec3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);
}
