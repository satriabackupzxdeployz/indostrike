import 'dart:async';

import '../../models/weapon.dart';
import '../../services/ar_session_service.dart';
import '../../services/audio_service.dart';
import 'hands_state.dart';

/// Menggerakkan viewmodel tangan 3D low-poly di renderer native.
class HandsController {
  HandsController(this._ar, this._audio);

  final ArSessionService _ar;
  final AudioService _audio;
  Timer? _animationTimer;
  HandsPose _pose = HandsPose.idle;
  String _weaponId = 'sendal';
  bool _aim = false;
  double _progress = 0;
  DateTime _animationStart = DateTime.now();
  int _animationMs = 260;

  HandsPose get pose => _pose;
  bool get aiming => _aim;

  void setWeapon(Weapon weapon, {bool playSound = true}) {
    if (weapon.id == _weaponId) return;
    _weaponId = weapon.id;
    _animate(HandsPose.switchWeapon,
        HandsGripCatalog.forWeapon(weapon.id).throwDurationMs + 180);
    if (playSound) unawaited(_audio.play('weapon_switch_klik'));
  }

  void setAim(bool aiming) {
    if (_aim == aiming) return;
    _aim = aiming;
    if (_pose == HandsPose.idle || _pose == HandsPose.aim) {
      _pose = aiming ? HandsPose.aim : HandsPose.idle;
      _push();
    }
  }

  void throwNow(Weapon weapon) {
    _weaponId = weapon.id;
    _animate(HandsPose.throwWeapon,
        HandsGripCatalog.forWeapon(weapon.id).throwDurationMs);
  }

  void flinch() => _animate(HandsPose.hit, 320);

  void _animate(HandsPose pose, int durationMs) {
    _animationTimer?.cancel();
    _pose = pose;
    _progress = 0;
    _animationMs = durationMs;
    _animationStart = DateTime.now();
    _push();
    _animationTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      final elapsed = DateTime.now().difference(_animationStart).inMilliseconds;
      _progress = (elapsed / _animationMs).clamp(0, 1).toDouble();
      _push();
      if (_progress >= 1) {
        timer.cancel();
        _animationTimer = null;
        _pose = _aim ? HandsPose.aim : HandsPose.idle;
        _progress = 0;
        _push();
      }
    });
  }

  void _push() {
    unawaited(_ar.setHands(
      weaponId: _weaponId,
      state: _pose.wire,
      progress: _progress,
      aim: _aim,
    ));
  }

  void dispose() => _animationTimer?.cancel();
}
