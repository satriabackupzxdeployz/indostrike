import 'dart:math' as math;

import '../../core/constants.dart';

class UltimateController {
  UltimateController();

  double _charge = 0;
  bool _notified = false;

  double get charge => _charge;
  double get progress =>
      (_charge / AppConstants.ultimateMax).clamp(0, 1).toDouble();
  bool get ready => _charge >= AppConstants.ultimateMax;

  bool onDealtHit() => _add(AppConstants.ultimatePerHit);
  bool onTakenHit() => _add(AppConstants.ultimatePerDamageTaken);

  bool _add(double amount) {
    final wasReady = ready;
    _charge = math.min(AppConstants.ultimateMax, _charge + amount);
    final justReady = !wasReady && ready;
    if (justReady) _notified = true;
    return justReady;
  }

  bool consume() {
    if (!ready) return false;
    _charge = 0;
    _notified = false;
    return true;
  }

  bool takeReadyNotification() {
    final value = _notified;
    _notified = false;
    return value;
  }

  void reset() {
    _charge = 0;
    _notified = false;
  }
}
