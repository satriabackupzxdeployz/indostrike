class Weapon {
  const Weapon({
    required this.id,
    required this.name,
    required this.damage,
    required this.cooldownMs,
    required this.speed,
    required this.range,
    required this.throwSfxId,
    required this.hitSfxId,
    required this.vfxId,
    required this.modelAsset,
    this.headshotDamage,
    this.gravityScale = 1,
    this.bounce = 0.32,
    this.projectileCount = 1,
    this.spread = 0,
    this.splashRadius = 0,
    this.splashDamage = 0,
    this.scale = 1,
    this.shape = 'box',
    this.color = const [0.9, 0.9, 0.9, 1],
    this.hasTrail = false,
    this.spins = false,
    this.isSecret = false,
    this.isUltimate = false,
    this.handGrip = 'one',
    this.description = '',
  });

  final String id;
  final String name;
  final int damage;
  final int? headshotDamage;
  final int cooldownMs;
  final double speed;
  final double range;
  final double gravityScale;
  final double bounce;
  final int projectileCount;
  final double spread;
  final double splashRadius;
  final int splashDamage;
  final double scale;
  final String shape;
  final List<double> color;
  final String throwSfxId;
  final String hitSfxId;
  final String vfxId;
  final String modelAsset;
  final bool hasTrail;
  final bool spins;
  final bool isSecret;
  final bool isUltimate;
  final String handGrip;
  final String description;

  double get cooldownSeconds => cooldownMs / 1000;
  bool get isExplosive => splashRadius > 0;
  bool get isHitscanLike => speed >= 40;
}
