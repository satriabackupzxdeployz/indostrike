import 'dart:ui';

import 'particle_system.dart';

class VfxPresets {
  const VfxPresets._();

  static List<VfxBurstConfig> build(String vfxId, {double scale = 1}) {
    final List<VfxBurstConfig> configs = switch (vfxId) {
      'ledakan_air' ||
      'ledakan_air_raksasa' =>
        _explosion(giant: vfxId.contains('raksasa')),
      'trail_sendal' || 'trail_emas' => [_trail(gold: vfxId == 'trail_emas')],
      'kain_berputar' => [_cloth()],
      'sapuan_besar' => [_sweep(), ..._dust()],
      'sebaran_sapu' => _dust(),
      'percikan_air' => [_splash()],
      'percikan_kecap' => [_kecap()],
      'bulu_beterbangan' => [_feathers()],
      'hujan_sendal' => [_trail(gold: false), ..._dust()],
      'kilau_logam' => [_spark()],
      'trail_karet' => [_trail(gold: false)],
      'confetti_sarung' => [_confetti(), _confetti()],
      'hit_spark' => [_spark()],
      'drop_box_beam' => [_beam()],
      _ => [_spark()],
    };
    return configs;
  }

  static Color? flashFor(String vfxId) => switch (vfxId) {
        'ledakan_air' => const Color(0x66FFFFFF),
        'ledakan_air_raksasa' => const Color(0xAAFFFFFF),
        'sapuan_besar' => const Color(0x33FFC93C),
        'sendal_emas' || 'trail_emas' => const Color(0x44FFD54F),
        _ => null,
      };

  static List<VfxBurstConfig> _explosion({required bool giant}) {
    final factor = giant ? 2.4 : 1.0;
    return [
      VfxBurstConfig(
        count: (46 * factor).round(),
        palette: const [
          Color(0xFFFF6B35),
          Color(0xFFFFC93C),
          Color(0xFFFFF3B0),
          Color(0xFFF25F5C)
        ],
        minSpeed: 90 * factor,
        maxSpeed: 330 * factor,
        minSize: 5 * factor,
        maxSize: 20 * factor,
        minLife: 0.35,
        maxLife: 0.85,
        gravity: 130,
        shape: VfxParticleShape.circle,
      ),
      VfxBurstConfig(
        count: (26 * factor).round(),
        palette: const [
          Color(0x88999999),
          Color(0x66CCCCCC),
          Color(0x55555555)
        ],
        minSpeed: 30 * factor,
        maxSpeed: 130 * factor,
        minSize: 14 * factor,
        maxSize: 40 * factor,
        minLife: 0.6,
        maxLife: 1.5,
        gravity: -40,
        shape: VfxParticleShape.circle,
      ),
      VfxBurstConfig(
        count: (60 * factor).round(),
        palette: const [
          Color(0xCC4FC3F7),
          Color(0xAA0288D1),
          Color(0x88B3E5FC),
          Color(0xDDFFFFFF)
        ],
        minSpeed: 120 * factor,
        maxSpeed: 420 * factor,
        minSize: 3 * factor,
        maxSize: 11 * factor,
        minLife: 0.5,
        maxLife: 1.3,
        gravity: 520,
        drag: 0.25,
        shape: VfxParticleShape.droplet,
      ),
      VfxBurstConfig(
        count: 1,
        palette: const [Color(0xFFFFFFFF)],
        minSpeed: 0,
        maxSpeed: 0,
        minSize: 1,
        maxSize: 1,
        minLife: 0.5,
        maxLife: 0.5,
        ring: true,
        ringColor: Color(0xAAFFFFFF),
        ringMaxRadius: 150 * factor,
      ),
    ];
  }

  static VfxBurstConfig _trail({required bool gold}) => VfxBurstConfig(
        count: 14,
        palette: gold
            ? const [Color(0xFFFFD54F), Color(0xFFFFF3B0), Color(0xFFFF8F00)]
            : const [Color(0xFF4FC3F7), Color(0xFFFFFFFF)],
        minSpeed: 8,
        maxSpeed: 45,
        minSize: 2,
        maxSize: 6,
        minLife: 0.2,
        maxLife: 0.45,
        gravity: 30,
        shape: VfxParticleShape.streak,
      );

  static VfxBurstConfig _cloth() => const VfxBurstConfig(
        count: 12,
        palette: [Color(0xFF1E4E8C), Color(0xFFD62828), Color(0xFF2E7D32)],
        minSpeed: 20,
        maxSpeed: 90,
        minSize: 5,
        maxSize: 13,
        minLife: 0.35,
        maxLife: 0.8,
        gravity: 180,
        shape: VfxParticleShape.square,
      );

  static VfxBurstConfig _sweep() => const VfxBurstConfig(
        count: 26,
        palette: [Color(0xFFFFE082), Color(0xFFFFC93C), Color(0xFFFFFFFF)],
        minSpeed: 180,
        maxSpeed: 480,
        minSize: 3,
        maxSize: 10,
        minLife: 0.25,
        maxLife: 0.5,
        gravity: 60,
        upwardBias: 0,
        shape: VfxParticleShape.streak,
      );

  static List<VfxBurstConfig> _dust() => const [
        VfxBurstConfig(
          count: 18,
          palette: [Color(0x88D7CCC8), Color(0x66BCAAA4), Color(0x55FFFFFF)],
          minSpeed: 20,
          maxSpeed: 110,
          minSize: 6,
          maxSize: 20,
          minLife: 0.4,
          maxLife: 0.9,
          gravity: 90,
          shape: VfxParticleShape.circle,
        ),
      ];

  static VfxBurstConfig _splash() => const VfxBurstConfig(
        count: 22,
        palette: [Color(0xCC4FC3F7), Color(0xAAFFFFFF), Color(0x880288D1)],
        minSpeed: 60,
        maxSpeed: 210,
        minSize: 3,
        maxSize: 9,
        minLife: 0.3,
        maxLife: 0.7,
        gravity: 600,
        shape: VfxParticleShape.droplet,
      );

  static VfxBurstConfig _kecap() => const VfxBurstConfig(
        count: 18,
        palette: [Color(0xFF4E1A0D), Color(0xFF7B2D12), Color(0xFF2A0E06)],
        minSpeed: 50,
        maxSpeed: 190,
        minSize: 3,
        maxSize: 10,
        minLife: 0.3,
        maxLife: 0.8,
        gravity: 560,
        shape: VfxParticleShape.droplet,
      );

  static VfxBurstConfig _feathers() => const VfxBurstConfig(
        count: 24,
        palette: [Color(0xFFFFF8E1), Color(0xFFFFFFFF), Color(0xFFFFE0B2)],
        minSpeed: 20,
        maxSpeed: 100,
        minSize: 5,
        maxSize: 12,
        minLife: 0.9,
        maxLife: 1.8,
        gravity: 45,
        drag: 1.1,
        shape: VfxParticleShape.feather,
      );

  static VfxBurstConfig _spark() => const VfxBurstConfig(
        count: 16,
        palette: [Color(0xFFFFFFFF), Color(0xFFFFC93C), Color(0xFFFF7043)],
        minSpeed: 60,
        maxSpeed: 220,
        minSize: 2,
        maxSize: 6,
        minLife: 0.2,
        maxLife: 0.5,
        gravity: 240,
        shape: VfxParticleShape.streak,
      );

  static VfxBurstConfig _confetti() => const VfxBurstConfig(
        count: 40,
        palette: [
          Color(0xFFD62828),
          Color(0xFFFFFFFF),
          Color(0xFF2E7D32),
          Color(0xFFFFC93C),
          Color(0xFF1565C0)
        ],
        minSpeed: 100,
        maxSpeed: 380,
        minSize: 5,
        maxSize: 14,
        minLife: 0.9,
        maxLife: 1.8,
        gravity: 320,
        shape: VfxParticleShape.square,
      );

  static VfxBurstConfig _beam() => const VfxBurstConfig(
        count: 30,
        palette: [Color(0xFFFFD54F), Color(0xFFFFFFFF)],
        minSpeed: 10,
        maxSpeed: 70,
        minSize: 3,
        maxSize: 8,
        minLife: 0.6,
        maxLife: 1.2,
        gravity: -120,
        shape: VfxParticleShape.streak,
      );
}
