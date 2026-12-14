import '../../core/constants.dart';

/// sendal + sarung + galon dalam 3 detik = COMBO x3, damage 2x.
class ComboTracker {
  ComboTracker();

  final List<_Throw> _recent = [];
  DateTime? _boostUntil;

  double get multiplier =>
      _boostUntil != null && DateTime.now().isBefore(_boostUntil!) ? 2 : 1;

  bool get isBoosted => multiplier > 1;

  int register(String weaponId) {
    final now = DateTime.now();
    _recent.add(_Throw(weaponId, now));
    _recent.removeWhere(
        (item) => now.difference(item.at) > AppConstants.comboWindow);
    final needed = {'sendal', 'sarung', 'galon'};
    final present = _recent.map((item) => item.weaponId).toSet();
    if (needed.every(present.contains)) {
      _boostUntil = now.add(AppConstants.comboWindow);
      _recent.clear();
      return 3;
    }
    return _recent.length;
  }

  void reset() {
    _recent.clear();
    _boostUntil = null;
  }
}

class _Throw {
  const _Throw(this.weaponId, this.at);
  final String weaponId;
  final DateTime at;
}
