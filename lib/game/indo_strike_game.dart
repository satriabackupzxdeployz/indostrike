import 'dart:ui';

import 'package:flame/game.dart';
import 'vfx/particle_system.dart';
import 'vfx/vfx_presets.dart';

/// Layer Flame transparan di atas kamera AR: VFX partikel, flash, confetti.
class IndoStrikeGame extends FlameGame {
  IndoStrikeGame() : super();

  double timeScale = 1;
  int _activeBursts = 0;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  void update(double dt) {
    super.update(dt * timeScale);
    _activeBursts = children.whereType<VfxBurst>().length;
  }

  void spawnVfx(String vfxId, Offset at, {double scale = 1}) {
    final size = Vector2(canvasSize.x, canvasSize.y);
    for (final config in VfxPresets.build(vfxId, scale: scale)) {
      if (_activeBursts > 36) break;
      _activeBursts++;
      final burst = VfxBurst(
        position: Vector2(at.dx, at.dy),
        config: config,
        burstScale: scale,
      );
      add(burst);
    }
    final flash = VfxPresets.flashFor(vfxId);
    if (flash != null) {
      add(ScreenFlash(flashColor: flash, size: size));
    }
  }

  void setSlowMotion(double scale) => timeScale = scale;

  void clearVfx() {
    for (final component in children.whereType<VfxBurst>().toList()) {
      component.removeFromParent();
    }
    _activeBursts = 0;
  }
}
