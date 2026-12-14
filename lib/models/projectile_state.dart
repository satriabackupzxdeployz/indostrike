import '../core/constants.dart';
import 'vec3.dart';
import 'weapon.dart';

/// Proyektil disimulasikan identik di semua HP dari event throw yang sama.
class ProjectileState {
  ProjectileState({
    required this.id,
    required this.weapon,
    required this.ownerId,
    required this.ownerName,
    required this.origin,
    required this.velocity,
    required this.spawnedAtServerMs,
    required this.comboMultiplier,
    this.targetId = '',
  })  : position = origin,
        currentVelocity = velocity;

  final String id;
  final Weapon weapon;
  final String ownerId;
  final String ownerName;
  final Vec3 origin;
  final Vec3 velocity;
  final int spawnedAtServerMs;
  final double comboMultiplier;
  final String targetId;

  Vec3 position;
  Vec3 currentVelocity;
  double age = 0;
  int bounces = 0;
  bool consumed = false;
  bool exploded = false;

  bool get expired => age > 6 || consumed || exploded;
  double get travelled => position.distanceTo(origin);

  int get effectiveDamage => (weapon.damage * comboMultiplier).round();
  int get effectiveHeadshotDamage =>
      ((weapon.headshotDamage ?? weapon.damage) * comboMultiplier).round();
  int get effectiveSplashDamage =>
      (weapon.splashDamage * comboMultiplier).round();

  /// Integrasi semi-implicit Euler + gravitasi + pantulan di lantai (y = 0).
  bool step(double dt, {double groundY = 0, double slipperiness = 1}) {
    if (expired) return false;
    final gravity = AppConstants.gravity * weapon.gravityScale;
    currentVelocity = currentVelocity + Vec3(0, gravity * dt, 0);
    position = position + currentVelocity * dt;
    age += dt;

    var bounced = false;
    if (position.y <= groundY + 0.02 && currentVelocity.y < 0) {
      position = position.withY(groundY + 0.02);
      currentVelocity = Vec3(
        currentVelocity.x * (0.82 * slipperiness),
        -currentVelocity.y * weapon.bounce,
        currentVelocity.z * (0.82 * slipperiness),
      );
      bounces++;
      bounced = true;
      if (currentVelocity.length < 0.7) {
        currentVelocity = Vec3.zero;
      }
      if (weapon.isExplosive || bounces >= 3) {
        exploded = true;
      }
    }
    if (travelled > weapon.range || age > 5) exploded = true;
    return bounced;
  }

  List<double> get sceneColor => weapon.color;
}
