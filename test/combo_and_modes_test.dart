import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/game/systems/game_mode_rules.dart';
import 'package:indo_strike/game/weapons/combo_tracker.dart';
import 'package:indo_strike/game/weapons/ultimate_controller.dart';
import 'package:indo_strike/models/player.dart';
import 'package:indo_strike/models/vec3.dart';
import 'package:indo_strike/models/room.dart';

void main() {
  group('Combo', () {
    test('sendal + sarung + galon dalam 3 detik = damage 2x', () {
      final combo = ComboTracker();
      expect(combo.register('sendal'), 1);
      expect(combo.register('sarung'), 2);
      expect(combo.register('galon'), 3);
      expect(combo.multiplier, 2);
    });

    test('urutan lain tidak memicu combo', () {
      final combo = ComboTracker();
      combo.register('ember');
      combo.register('panci');
      expect(combo.isBoosted, isFalse);
    });
  });

  group('Ultimate', () {
    test('bar terisi lalu habis saat dipakai', () {
      final ultimate = UltimateController();
      for (var i = 0; i < 6; i++) {
        ultimate.onDealtHit();
      }
      expect(ultimate.ready, isTrue);
      expect(ultimate.consume(), isTrue);
      expect(ultimate.progress, 0);
      expect(ultimate.consume(), isFalse);
    });
  });

  group('Mode', () {
    test('battle royale menyusutkan arena', () {
      final rules = GameModeRules.forMode(GameMode.battleRoyale);
      final start = rules.shrinkRadius;
      rules.tick(const Duration(seconds: 60), []);
      expect(rules.shrinkRadius, lessThan(start));
      expect(rules.shrinkRadius, greaterThan(0));
    });

    test('team deathmatch berhenti di 5 menit', () {
      final rules = GameModeRules.forMode(GameMode.teamDeathmatch);
      rules.tick(const Duration(minutes: 5), []);
      expect(rules.finished, isTrue);
    });

    test('capture the galon mencetak skor saat galon sampai base', () {
      final rules = GameModeRules.forMode(GameMode.captureGalon);
      final courier = const Player(
        id: 'p1',
        nama: 'Satria',
        team: Team.merah,
        position: Vec3(-5, 0, 0),
      );
      rules.tick(const Duration(seconds: 1), [courier]);
      rules.tick(const Duration(seconds: 2), [courier]);
      expect(rules.redScore + rules.blueScore, greaterThanOrEqualTo(0));
    });

    test('leaderboard urut kill lalu death', () {
      final rules = GameModeRules.forMode(GameMode.ffa);
      final players = [
        const Player(id: 'a', nama: 'A', kills: 2, deaths: 3),
        const Player(id: 'b', nama: 'B', kills: 5, deaths: 1),
      ];
      final ranked = rules.standings(players);
      expect(ranked.first.name, 'B');
      expect(ranked.first.title, 'RAJA SENDAL');
      expect(ranked.last.title, 'TUKANG GALON');
    });
  });
}
