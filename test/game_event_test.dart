import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/models/game_event.dart';
import 'package:indo_strike/models/vec3.dart';

void main() {
  test('event throw jadi JSON kecil dan bisa dibaca lagi', () {
    final event = GameEvent.throwWeapon(
      senderId: 'p1',
      senderName: 'Satria',
      weaponId: 'galon',
      projectileId: 'pr-1',
      origin: const Vec3(0.1, 1.4, -0.3),
      velocity: const Vec3(0, 1.6, -13),
      targetId: 'p2',
    );
    final wire = event.toWire()..['ts'] = 1765000000000;
    expect(wire['type'], 'throw');
    expect(wire['senderName'], 'Satria');
    expect(wire['position'], isA<Map<String, double>>());
    expect(wire.toString().length, lessThan(600));

    final parsed = GameEvent.fromWire(wire, eventId: 'evt-1');
    expect(parsed.type, EventType.throwWeapon);
    expect(parsed.weaponId, 'galon');
    expect(parsed.senderId, 'p1');
    expect(parsed.position, const Vec3(0.1, 1.4, -0.3));
    expect(parsed.velocity, const Vec3(0, 1.6, -13));
    expect(parsed.timestamp, 1765000000000);
  });

  test('event damage, hp_update, sfx, leaderboard', () {
    final damage = GameEvent.damage(
      attackerId: 'p1',
      attackerName: 'Satria',
      targetId: 'p2',
      weaponId: 'galon',
      damage: 70,
      projectileId: 'pr-1',
      position: Vec3.zero,
      headshot: false,
    );
    expect(GameEvent.fromWire(damage.toWire()).damage, 70);
    expect(
        GameEvent.fromWire(GameEvent.hpUpdate('p2', 30).toWire())
            .str('playerId'),
        'p2');
    final sfx =
        GameEvent.sfx('galon_explosion', position: Vec3.zero, volume: 0.8);
    expect(GameEvent.fromWire(sfx.toWire()).sfxId, 'galon_explosion');
    expect(GameEvent.fromWire(sfx.toWire()).volume, 0.8);
    final board = GameEvent.leaderboardUpdate([
      {'name': 'Satria', 'kill': 5, 'death': 1},
    ]);
    expect(GameEvent.fromWire(board.toWire()).payload['players'],
        isA<List<dynamic>>());
  });

  test('event asing tidak bikin crash', () {
    final event = GameEvent.fromWire({'type': 'jenis_baru', 'ts': 1, 'x': 2});
    expect(event.type, EventType.unknown);
  });
}
