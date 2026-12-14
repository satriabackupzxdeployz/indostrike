import 'dart:math' as math;

import 'package:collection/collection.dart';

import '../../core/constants.dart';
import '../../models/leaderboard_entry.dart';
import '../../models/player.dart';
import '../../models/room.dart';
import '../../models/vec3.dart';

abstract class GameModeRules {
  factory GameModeRules.forMode(GameMode mode) => switch (mode) {
        GameMode.battleRoyale => BattleRoyaleRules(),
        GameMode.captureGalon => CaptureGalonRules(),
        GameMode.teamDeathmatch => TeamDeathmatchRules(),
        GameMode.ffa => FreeForAllRules(),
      };

  GameMode get mode;
  double get shrinkRadius;
  int get redScore;
  int get blueScore;
  bool get finished;
  String? get winnerId;

  void onKill(String attackerId, String victimId, List<Player> players);
  void tick(Duration elapsed, List<Player> players);
  List<LeaderboardEntry> standings(List<Player> players);
}

class _BaseRules {
  int red = 0;
  int blue = 0;
  bool isFinished = false;
  String? champion;

  List<LeaderboardEntry> rank(List<Player> players) {
    final sorted = [...players]..sort((a, b) {
        final byKill = b.kills.compareTo(a.kills);
        return byKill != 0 ? byKill : a.deaths.compareTo(b.deaths);
      });
    return [
      for (var i = 0; i < sorted.length; i++)
        LeaderboardEntry(
          playerId: sorted[i].id,
          name: sorted[i].nama,
          kills: sorted[i].kills,
          deaths: sorted[i].deaths,
          team: sorted[i].team.wire,
          rank: i + 1,
        ),
    ];
  }
}

class FreeForAllRules extends _BaseRules implements GameModeRules {
  @override
  GameMode get mode => GameMode.ffa;

  @override
  double get shrinkRadius => 0;

  @override
  int get redScore => red;

  @override
  int get blueScore => blue;

  @override
  bool get finished => isFinished;

  @override
  String? get winnerId => champion;

  @override
  void onKill(String attackerId, String victimId, List<Player> players) {
    for (final player in players) {
      if (player.id == attackerId && player.kills >= 15) {
        isFinished = true;
        champion = attackerId;
      }
    }
  }

  @override
  void tick(Duration elapsed, List<Player> players) {
    if (elapsed >= const Duration(minutes: 8)) {
      isFinished = true;
      champion = rank(players).firstOrNull?.playerId;
    }
  }

  @override
  List<LeaderboardEntry> standings(List<Player> players) => rank(players);
}

class BattleRoyaleRules extends _BaseRules implements GameModeRules {
  double _radius = 12;
  int _alive = 0;

  @override
  GameMode get mode => GameMode.battleRoyale;

  @override
  double get shrinkRadius => _radius;

  @override
  int get redScore => red;

  @override
  int get blueScore => blue;

  @override
  bool get finished => isFinished;

  @override
  String? get winnerId => champion;

  @override
  void onKill(String attackerId, String victimId, List<Player> players) {
    _alive = players.where((player) => player.isAlive).length;
    if (_alive <= 1) {
      isFinished = true;
      champion = players
          .firstWhere(
            (player) => player.isAlive,
            orElse: () => Player(id: '', nama: ''),
          )
          .id;
    }
  }

  @override
  void tick(Duration elapsed, List<Player> players) {
    final seconds = elapsed.inSeconds;
    _radius = math.max(1.5, 12 - seconds * 0.035);
    _alive = players.where((player) => player.isAlive).length;
    if (players.length >= 2 && _alive <= 1) {
      isFinished = true;
      champion ??= players
          .firstWhere(
            (player) => player.isAlive,
            orElse: () => Player(id: '', nama: ''),
          )
          .id;
    }
  }

  @override
  List<LeaderboardEntry> standings(List<Player> players) => rank(players);
}

class TeamDeathmatchRules extends _BaseRules implements GameModeRules {
  @override
  GameMode get mode => GameMode.teamDeathmatch;

  @override
  double get shrinkRadius => 0;

  @override
  int get redScore => red;

  @override
  int get blueScore => blue;

  @override
  bool get finished => isFinished;

  @override
  String? get winnerId => champion;

  @override
  void onKill(String attackerId, String victimId, List<Player> players) {
    final attacker =
        players.where((player) => player.id == attackerId).firstOrNull;
    if (attacker == null) return;
    if (attacker.team == Team.merah) red++;
    if (attacker.team == Team.biru) blue++;
    if (red >= 30 || blue >= 30) {
      isFinished = true;
      champion = attackerId;
    }
  }

  @override
  void tick(Duration elapsed, List<Player> players) {
    if (elapsed >= AppConstants.teamDeathmatchDuration) {
      isFinished = true;
      final team = red >= blue ? Team.merah : Team.biru;
      champion = players.where((player) => player.team == team).firstOrNull?.id;
    }
  }

  @override
  List<LeaderboardEntry> standings(List<Player> players) => rank(players);
}

class CaptureGalonRules extends _BaseRules implements GameModeRules {
  static const Vec3 merahBase = Vec3(-5, 0, 0);
  static const Vec3 biruBase = Vec3(5, 0, 0);

  final Map<String, String> _carriers = {};

  @override
  GameMode get mode => GameMode.captureGalon;

  @override
  double get shrinkRadius => 0;

  @override
  int get redScore => red;

  @override
  int get blueScore => blue;

  @override
  bool get finished => isFinished;

  @override
  String? get winnerId => champion;

  String? carrierOf(Team team) => _carriers[team.wire];

  @override
  void onKill(String attackerId, String victimId, List<Player> players) {
    for (final entry in _carriers.entries.toList()) {
      if (entry.value == victimId) _carriers.remove(entry.key);
    }
  }

  @override
  void tick(Duration elapsed, List<Player> players) {
    for (final player in players.where((player) => player.isAlive)) {
      if (player.team == Team.netral) continue;
      final ownBase = player.team == Team.merah ? merahBase : biruBase;
      final enemyBase = player.team == Team.merah ? biruBase : merahBase;
      final enemyTeam = player.team == Team.merah ? Team.biru : Team.merah;
      final carrying = _carriers[enemyTeam.wire] == player.id;
      if (!carrying && player.position.distanceTo(enemyBase) < 0.9) {
        _carriers[enemyTeam.wire] = player.id;
      } else if (carrying && player.position.distanceTo(ownBase) < 0.9) {
        _carriers.remove(enemyTeam.wire);
        if (player.team == Team.merah) {
          red++;
        } else {
          blue++;
        }
        if (red >= 3 || blue >= 3) {
          isFinished = true;
          champion = player.id;
        }
      }
    }
  }

  @override
  List<LeaderboardEntry> standings(List<Player> players) => rank(players);
}
