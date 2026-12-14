import 'dart:async';
import 'dart:math' as math;

import '../../models/vec3.dart';

class RespawnSystem {
  RespawnSystem();

  Timer? _timer;
  DateTime? _deadAt;
  int _countdown = 0;

  int get countdown => _countdown;
  bool get isDead => _deadAt != null;
  bool get canRespawn => _deadAt != null && _countdown <= 0;

  void die(void Function(int seconds) onTick) {
    _deadAt = DateTime.now();
    _countdown = 3;
    onTick(_countdown);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_deadAt == null) return;
      _countdown =
          math.max(0, 3 - DateTime.now().difference(_deadAt!).inSeconds);
      onTick(_countdown);
      if (_countdown <= 0) _timer?.cancel();
    });
  }

  Vec3 spawnPoint({double radius = 5}) {
    final angle = math.Random().nextDouble() * 2 * math.pi;
    return Vec3(math.cos(angle) * radius, 0, math.sin(angle) * radius);
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    _deadAt = null;
    _countdown = 0;
  }

  void dispose() => _timer?.cancel();
}
