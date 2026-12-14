import 'dart:async';

import '../models/weapon.dart';

class CooldownTick {
  const CooldownTick(
      {required this.weaponId,
      required this.remainingMs,
      required this.totalMs});

  final String weaponId;
  final int remainingMs;
  final int totalMs;

  double get progress =>
      totalMs == 0 ? 1 : 1 - (remainingMs / totalMs).clamp(0, 1);
  double get remainingSeconds => remainingMs / 1000;
  bool get ready => remainingMs <= 0;
}

/// Lapis pertama anti-spam: timer lokal + UI bar + pesan "Cooldown! Tunggu X detik lagi".
class CooldownService {
  CooldownService();

  final Map<String, DateTime> _readyAt = {};
  final Map<String, int> _totalMs = {};
  Timer? _ticker;
  void Function()? onTick;

  void start() {
    _ticker ??=
        Timer.periodic(const Duration(milliseconds: 50), (_) => onTick?.call());
  }

  bool canFire(Weapon weapon) {
    final readyAt = _readyAt[weapon.id];
    return readyAt == null || !DateTime.now().isBefore(readyAt);
  }

  int remainingMs(Weapon weapon) {
    final readyAt = _readyAt[weapon.id];
    if (readyAt == null) return 0;
    return readyAt.difference(DateTime.now()).inMilliseconds.clamp(0, 1 << 31);
  }

  CooldownTick tick(Weapon weapon) => CooldownTick(
        weaponId: weapon.id,
        remainingMs: remainingMs(weapon),
        totalMs: _totalMs[weapon.id] ?? weapon.cooldownMs,
      );

  void markFired(Weapon weapon) {
    _readyAt[weapon.id] =
        DateTime.now().add(Duration(milliseconds: weapon.cooldownMs));
    _totalMs[weapon.id] = weapon.cooldownMs;
  }

  void clear(Weapon weapon) => _readyAt.remove(weapon.id);

  void reset() {
    _readyAt.clear();
    _totalMs.clear();
  }

  void dispose() {
    _ticker?.cancel();
    _ticker = null;
  }
}
