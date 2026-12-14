import 'dart:math' as math;

import '../../models/hit_info.dart';

/// Turunan visual dari event damage: vignette, splatter, shake, grayscale.
class HitEffectsController {
  HitEffectsController();

  HitInfo? _lastHit;
  DateTime _lastHitAt = DateTime.fromMillisecondsSinceEpoch(0);
  double _shake = 0;
  int _hp = 100;

  HitInfo? get lastHit => _lastHit;
  double get shake => _shake;
  int get hp => _hp;
  bool get lowHp => _hp < 30 && _hp > 0;
  bool get grayscale => lowHp;

  double get vignette {
    final base = _hp >= 70 ? 0.0 : (70 - _hp) / 70 * 0.45;
    final flashAge =
        DateTime.now().difference(_lastHitAt).inMilliseconds / 1000;
    final flash = flashAge < 0.45 ? (1 - flashAge / 0.45) * 0.5 : 0;
    var value = math.min(0.95, base + flash);
    if (lowHp) {
      value += (0.10 *
          (0.5 + 0.5 * math.sin(DateTime.now().millisecondsSinceEpoch / 110)));
    }
    return value.clamp(0, 1).toDouble();
  }

  bool get splatterVisible =>
      DateTime.now().difference(_lastHitAt) < const Duration(milliseconds: 300);

  bool get waterSplatter => _lastHit?.isWater ?? false;

  double get hitDirectionDegrees => _lastHit?.directionDegrees ?? 0;

  bool get directionVisible =>
      DateTime.now().difference(_lastHitAt) <
      const Duration(milliseconds: 1400);

  void registerHit(HitInfo hit, int hpAfter) {
    _lastHit = hit;
    _lastHitAt = DateTime.now();
    _hp = hpAfter;
    _shake = (hit.damage / 100 * 16).clamp(3, 18).toDouble();
  }

  void updateHp(int hp) => _hp = hp;

  void decay(double dt) {
    _shake = math.max(0, _shake - dt * 34);
  }

  void reset() {
    _lastHit = null;
    _shake = 0;
    _hp = 100;
    _lastHitAt = DateTime.fromMillisecondsSinceEpoch(0);
  }
}
