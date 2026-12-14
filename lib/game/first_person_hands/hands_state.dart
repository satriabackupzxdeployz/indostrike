enum HandsPose { idle, aim, throwWeapon, switchWeapon, hit }

extension HandsPoseWire on HandsPose {
  String get wire => switch (this) {
        HandsPose.idle => 'idle',
        HandsPose.aim => 'aim',
        HandsPose.throwWeapon => 'throw',
        HandsPose.switchWeapon => 'switch',
        HandsPose.hit => 'hit',
      };
}

/// Grip tiap senjata beda: posisi tangan, skala model, dan kecepatan animasi.
class HandsGrip {
  const HandsGrip({
    required this.weaponId,
    required this.leftOffset,
    required this.rightOffset,
    required this.weaponScale,
    required this.throwDurationMs,
    required this.aimLift,
    required this.twoHanded,
  });

  final String weaponId;
  final double leftOffset;
  final double rightOffset;
  final double weaponScale;
  final int throwDurationMs;
  final double aimLift;
  final bool twoHanded;
}

class HandsGripCatalog {
  const HandsGripCatalog._();

  static const HandsGrip standard = HandsGrip(
    weaponId: 'default',
    leftOffset: 0.25,
    rightOffset: 0.25,
    weaponScale: 1,
    throwDurationMs: 260,
    aimLift: 0.055,
    twoHanded: true,
  );

  static const Map<String, HandsGrip> byWeapon = {
    'sarung': HandsGrip(
        weaponId: 'sarung',
        leftOffset: 0.30,
        rightOffset: 0.30,
        weaponScale: 1.1,
        throwDurationMs: 320,
        aimLift: 0.045,
        twoHanded: true),
    'sendal': HandsGrip(
        weaponId: 'sendal',
        leftOffset: 0.16,
        rightOffset: 0.30,
        weaponScale: 1,
        throwDurationMs: 220,
        aimLift: 0.075,
        twoHanded: false),
    'sendal_emas': HandsGrip(
        weaponId: 'sendal_emas',
        leftOffset: 0.16,
        rightOffset: 0.30,
        weaponScale: 1.05,
        throwDurationMs: 200,
        aimLift: 0.075,
        twoHanded: false),
    'galon': HandsGrip(
        weaponId: 'galon',
        leftOffset: 0.34,
        rightOffset: 0.34,
        weaponScale: 1.15,
        throwDurationMs: 420,
        aimLift: 0.03,
        twoHanded: true),
    'galon_raksasa': HandsGrip(
        weaponId: 'galon_raksasa',
        leftOffset: 0.40,
        rightOffset: 0.40,
        weaponScale: 1.5,
        throwDurationMs: 520,
        aimLift: 0.02,
        twoHanded: true),
    'sapu_lidi': HandsGrip(
        weaponId: 'sapu_lidi',
        leftOffset: 0.28,
        rightOffset: 0.36,
        weaponScale: 0.8,
        throwDurationMs: 360,
        aimLift: 0.06,
        twoHanded: true),
    'sapu_shotgun': HandsGrip(
        weaponId: 'sapu_shotgun',
        leftOffset: 0.27,
        rightOffset: 0.35,
        weaponScale: 0.75,
        throwDurationMs: 300,
        aimLift: 0.06,
        twoHanded: true),
    'karet_gelang': HandsGrip(
        weaponId: 'karet_gelang',
        leftOffset: 0.14,
        rightOffset: 0.18,
        weaponScale: 0.6,
        throwDurationMs: 140,
        aimLift: 0.09,
        twoHanded: false),
    'bantal_guling': HandsGrip(
        weaponId: 'bantal_guling',
        leftOffset: 0.34,
        rightOffset: 0.34,
        weaponScale: 1.1,
        throwDurationMs: 340,
        aimLift: 0.04,
        twoHanded: true),
    'ulti_emak': HandsGrip(
        weaponId: 'ulti_emak',
        leftOffset: 0.22,
        rightOffset: 0.22,
        weaponScale: 1,
        throwDurationMs: 500,
        aimLift: 0.05,
        twoHanded: true),
  };

  static HandsGrip forWeapon(String weaponId) => byWeapon[weaponId] ?? standard;
}
