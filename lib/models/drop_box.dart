import 'vec3.dart';

class DropBox {
  const DropBox({
    required this.id,
    required this.weaponId,
    required this.position,
    required this.spawnedAt,
    this.claimedBy = '',
  });

  final String id;
  final String weaponId;
  final Vec3 position;
  final int spawnedAt;
  final String claimedBy;

  bool get isClaimed => claimedBy.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'weaponId': weaponId,
        'position': position.toJson(),
        'spawnedAt': spawnedAt,
        'claimedBy': claimedBy,
      };

  factory DropBox.fromJson(String id, dynamic json) {
    if (json is! Map) {
      return DropBox(
          id: id, weaponId: 'sendal_emas', position: Vec3.zero, spawnedAt: 0);
    }
    return DropBox(
      id: id,
      weaponId: (json['weaponId'] as String?) ?? 'sendal_emas',
      position: Vec3.from(json['position']),
      spawnedAt: (json['spawnedAt'] as num?)?.toInt() ?? 0,
      claimedBy: (json['claimedBy'] as String?) ?? '',
    );
  }
}
