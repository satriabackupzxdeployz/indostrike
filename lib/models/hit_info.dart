import 'vec3.dart';

class HitInfo {
  const HitInfo({
    required this.attackerId,
    required this.attackerName,
    required this.weaponId,
    required this.damage,
    required this.position,
    required this.directionDegrees,
    required this.isHeadshot,
    required this.hpAfter,
    required this.at,
  });

  final String attackerId;
  final String attackerName;
  final String weaponId;
  final int damage;
  final Vec3 position;
  final double directionDegrees;
  final bool isHeadshot;
  final int hpAfter;
  final DateTime at;

  bool get isBigHit => damage >= 45;
  bool get isWater =>
      weaponId.contains('galon') || weaponId == 'ember' || weaponId == 'gayung';
}
