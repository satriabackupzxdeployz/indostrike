import 'dart:async';
import 'dart:math';

import '../../core/constants.dart';
import '../../core/outcome.dart';
import '../../models/drop_box.dart';
import '../../models/game_event.dart';
import '../../models/vec3.dart';
import '../../services/firebase_service.dart';
import 'weapon_catalog.dart';

/// Host menjatuhkan kotak tiap 1 menit. Klaim diamankan transaksi RTDB.
class DropBoxController {
  DropBoxController(this._firebase);

  final FirebaseService _firebase;
  final Random _random = Random();
  Timer? _timer;
  String _roomCode = '';
  bool _isHost = false;
  final Set<String> _claiming = {};

  void start({required String roomCode, required bool isHost}) {
    _roomCode = roomCode;
    _isHost = isHost;
    _timer?.cancel();
    if (!isHost) return;
    _timer =
        Timer.periodic(AppConstants.dropBoxInterval, (_) => unawaited(spawn()));
  }

  Future<void> spawn() async {
    if (_roomCode.isEmpty || !_isHost) return;
    final angle = _random.nextDouble() * 2 * pi;
    final radius = 1.5 + _random.nextDouble() * 5.5;
    final position = Vec3(cos(angle) * radius, 2.6, sin(angle) * radius);
    final weapon = WeaponCatalog.secretRandom(_random.nextBool());
    final id = await _firebase.spawnDropBox(_roomCode, weapon.id, position);
    await _firebase.sendEvent(
      _roomCode,
      GameEvent.dropBox(boxId: id, weaponId: weapon.id, position: position),
    );
  }

  Future<DropBox?> tryClaim(
      DropBox box, String playerId, Vec3 playerPosition) async {
    if (_roomCode.isEmpty || box.isClaimed || _claiming.contains(box.id)) {
      return null;
    }
    if (box.position.distanceTo(playerPosition) > 0.95) return null;
    _claiming.add(box.id);
    try {
      final result = await _firebase.claimDropBox(_roomCode, box.id, playerId);
      if (result case Ok<DropBox>(:final value)) {
        await _firebase.sendEvent(
          _roomCode,
          GameEvent.dropBoxClaim(
              boxId: box.id, playerId: playerId, weaponId: value.weaponId),
        );
        return value;
      }
      return null;
    } finally {
      _claiming.remove(box.id);
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
