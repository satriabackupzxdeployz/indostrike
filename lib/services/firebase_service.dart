import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

import '../core/constants.dart';
import '../core/outcome.dart';
import '../models/drop_box.dart';
import '../models/game_event.dart';
import '../models/leaderboard_entry.dart';
import '../models/player.dart';
import '../models/room.dart';
import '../models/vec3.dart';
import '../models/weapon.dart';

class DamageOutcome {
  const DamageOutcome(
      {required this.applied, required this.hpAfter, required this.killed});

  final bool applied;
  final int hpAfter;
  final bool killed;
}

/// Satu-satunya gerbang ke Firebase Realtime Database. Tidak ada media yang dikirim.
class FirebaseService {
  FirebaseService(this._database);

  final FirebaseDatabase _database;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  int _serverOffsetMs = 0;
  bool _initialized = false;

  int get serverNowMs =>
      DateTime.now().millisecondsSinceEpoch + _serverOffsetMs;

  Stream<bool> get connectionStream => ref(FirebasePaths.connected)
      .onValue
      .map((event) => event.snapshot.value == true);

  Future<void> initialize() async {
    if (_initialized) return;
    _database.setPersistenceEnabled(true);
    final offsetStream = _database.ref(FirebasePaths.serverTimeOffset).onValue;
    _subscriptions.add(offsetStream.listen((event) {
      _serverOffsetMs = (event.snapshot.value as num?)?.toInt() ?? 0;
    }));
    _initialized = true;
  }

  DatabaseReference ref(String path) => _database.ref(path);

  Future<void> updatePaths(Map<String, dynamic> updates) =>
      _database.ref().update(updates);

  // ---------------------------------------------------------------- profil nama

  Future<void> saveProfile(Player player) async {
    await ref(FirebasePaths.profile(player.id)).update(<String, dynamic>{
      ...player.toProfileJson(),
      'lastSeen': ServerValue.timestamp,
    });
  }

  Future<Player?> readProfile(String playerId) async {
    final snapshot = await ref(FirebasePaths.profile(playerId)).get();
    if (!snapshot.exists) return null;
    return Player.fromProfile(playerId, snapshot.value);
  }

  Stream<Player> watchProfile(String playerId) =>
      ref(FirebasePaths.profile(playerId)).onValue.map(
            (event) => Player.fromProfile(playerId, event.snapshot.value),
          );

  Future<void> updateName(String playerId, String nama) =>
      ref(FirebasePaths.nama(playerId)).set(nama);

  Future<void> updateKoin(String playerId, int koin) =>
      ref(FirebasePaths.profile(playerId)).update({'koin': koin});

  Future<void> updateSkin(String playerId, String skinId) =>
      ref(FirebasePaths.profile(playerId)).update({'skinId': skinId});

  // ---------------------------------------------------------------- room & lobby

  Future<Outcome<String>> createRoom({
    required String code,
    required Player host,
    required GameMode mode,
  }) async {
    final roomRef = ref(FirebasePaths.room(code));
    final existing = await roomRef.get();
    if (existing.exists) return const Err<String>('Kode room sudah dipakai.');

    final room = Room(
      code: code,
      hostId: host.id,
      mode: mode,
      maxPlayers: mode == GameMode.battleRoyale
          ? AppConstants.maxPlayersPerRoom
          : AppConstants.maxPlayersPerRoom,
      members: {host.id: host.copyWith(isHost: true)},
    );
    await roomRef.set(<String, dynamic>{
      ...room.toJson(),
      'createdAt': ServerValue.timestamp,
      'players': {host.id: host.copyWith(isHost: true).toMemberJson()},
      'nameLocks': <String, dynamic>{},
      'hitClaims': <String, dynamic>{},
      'cooldowns': <String, dynamic>{},
      'dropBoxes': <String, dynamic>{},
      'events': <String, dynamic>{},
      'voiceSignals': <String, dynamic>{},
      'leaderboard': <String, dynamic>{},
      'quick': false,
    });
    await saveProfile(host);
    return Ok<String>(code);
  }

  /// Room umum FFA: transaksi bikin room kalau belum ada, atau langsung
  /// nambahin pemain kalau sudah ada. Nggak pakai get()-dulu-baru-set()
  /// supaya nggak gampang nabrak dan nggak nunggu lama.
  Future<Outcome<String>> quickJoinFfa({
    required String code,
    required Player player,
    required GameMode mode,
  }) async {
    final roomRef = ref(FirebasePaths.room(code));
    final result = await roomRef.runTransaction((current) {
      final room = current is Map
          ? Map<String, dynamic>.from(current)
          : <String, dynamic>{};
      final state = room['state'] as String? ?? 'lobby';
      if (state == 'main' || state == 'kalibrasi') {
        return Transaction.abort();
      }

      final rawPlayers = room['players'];
      final players = <String, dynamic>{};
      if (rawPlayers is Map) {
        rawPlayers.forEach((key, value) => players[key.toString()] = value);
      }
      final maxPlayers = (room['maxPlayers'] as num?)?.toInt() ??
          AppConstants.maxPlayersPerRoom;
      if (players.length >= maxPlayers && !players.containsKey(player.id)) {
        return Transaction.abort();
      }
      players[player.id] = player.toMemberJson();

      final existingHost = room['hostId'] as String?;
      room['code'] = code;
      room['hostId'] = (existingHost != null &&
              existingHost.isNotEmpty &&
              players.containsKey(existingHost))
          ? existingHost
          : player.id;
      room['mode'] = mode.wire;
      room['state'] = RoomState.lobby.wire;
      room['maxPlayers'] = maxPlayers;
      room['quick'] = true;
      room['players'] = players;
      room['createdAt'] = (room['createdAt'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      room['nameLocks'] ??= <String, dynamic>{};
      room['hitClaims'] ??= <String, dynamic>{};
      room['cooldowns'] ??= <String, dynamic>{};
      room['dropBoxes'] ??= <String, dynamic>{};
      room['voiceSignals'] ??= <String, dynamic>{};
      room['leaderboard'] ??= <String, dynamic>{};
      if (state == 'selesai') {
        room['winnerId'] = '';
        room['events'] = <String, dynamic>{};
      } else {
        room['events'] ??= <String, dynamic>{};
      }
      return Transaction.success(room);
    });
    if (!result.committed) {
      return const Err<String>('Room umum lagi penuh atau sudah jalan.');
    }
    await saveProfile(player);
    return Ok<String>(code);
  }

  /// Kalau host room umum keburu keluar, pemain yang masih nunggu boleh
  /// ambil alih supaya match tetap bisa mulai tanpa bikin room ulang.
  Future<bool> claimQuickHostIfNeeded(String code, String playerId) async {
    final result =
        await ref(FirebasePaths.room(code)).runTransaction((current) {
      if (current is! Map) return Transaction.abort();
      final room = Map<String, dynamic>.from(current);
      if (room['quick'] != true || room['state'] != RoomState.lobby.wire) {
        return Transaction.abort();
      }
      final rawPlayers = room['players'];
      final players = <String, dynamic>{};
      if (rawPlayers is Map) {
        rawPlayers.forEach((key, value) => players[key.toString()] = value);
      }
      if (!players.containsKey(playerId) ||
          players.length < AppConstants.minPlayersToStart) {
        return Transaction.abort();
      }
      final hostId = room['hostId'] as String?;
      if (hostId != null && players.containsKey(hostId)) {
        return Transaction.success(room);
      }
      room['hostId'] = playerId;
      return Transaction.success(room);
    });
    if (!result.committed) return false;
    return result.snapshot.child('hostId').value == playerId;
  }

  /// Transaksi nameLocks menjamin tidak ada dua nama persis di room yang sama.
  Future<Outcome<Player>> joinRoom(String code, Player player) async {
    final snapshot = await ref(FirebasePaths.room(code)).get();
    if (!snapshot.exists) return const Err<Player>('Room tidak ditemukan.');
    final room = Room.fromJson(snapshot.value);
    if (room.state != RoomState.lobby) {
      return const Err<Player>('Match sudah dimulai.');
    }
    if (room.isFull) {
      return const Err<Player>('Room penuh, maksimal 12 pemain.');
    }

    final nameResult = await _reserveName(code, player.id, player.nama);
    if (nameResult case Err<String>()) {
      return Err<Player>(nameResult.error!);
    }
    final named = player.copyWith(nama: nameResult.value!);

    final memberTransaction =
        await ref(FirebasePaths.members(code)).runTransaction((current) {
      final members = current is Map
          ? Map<String, dynamic>.from(current)
          : <String, dynamic>{};
      if (members.length >= AppConstants.maxPlayersPerRoom &&
          !members.containsKey(named.id)) {
        return Transaction.abort();
      }
      members[named.id] = named.toMemberJson();
      return Transaction.success(members);
    });
    if (!memberTransaction.committed) {
      return const Err<Player>('Room penuh, coba room lain.');
    }
    await saveProfile(named);
    return Ok<Player>(named);
  }

  Future<Outcome<String>> _reserveName(
      String code, String playerId, String desired) async {
    final lockRef = ref(FirebasePaths.nameLocks(code));
    final result = await lockRef.runTransaction((current) {
      final locks = current is Map
          ? Map<String, dynamic>.from(current)
          : <String, dynamic>{};
      final taken = <String>{};
      locks.forEach((key, value) {
        if (key == playerId) return;
        if (value is Map) {
          taken.add((value['nama'] as String? ?? '').toLowerCase());
        }
      });
      var candidate = desired;
      var suffix = 2;
      while (taken.contains(candidate.toLowerCase()) && suffix < 40) {
        final tail = '_$suffix';
        final stem = candidate.length + tail.length > AppConstants.maxNameLength
            ? candidate.substring(
                0,
                (AppConstants.maxNameLength - tail.length)
                    .clamp(1, AppConstants.maxNameLength))
            : candidate;
        candidate = '$stem$tail';
        suffix++;
      }
      locks[playerId] = <String, dynamic>{
        'nama': candidate,
        'playerId': playerId
      };
      return Transaction.success(locks);
    });
    if (!result.committed) {
      return const Err<String>('Gagal memesan nama, coba lagi.');
    }
    final locks = result.snapshot.value;
    if (locks is Map) {
      final own = locks[playerId];
      if (own is Map && own['nama'] is String) {
        return Ok<String>(own['nama'] as String);
      }
    }
    return Ok<String>(desired);
  }

  Future<void> leaveRoom(String code, String playerId) async {
    await ref(FirebasePaths.member(code, playerId)).remove();
    await ref('${FirebasePaths.nameLocks(code)}/$playerId').remove();
    await ref(FirebasePaths.cooldowns(code)).child(playerId).remove();
  }

  Future<void> bindPresence(String code, Player player) async {
    final memberRef = ref(FirebasePaths.member(code, player.id));
    await memberRef.onDisconnect().remove();
    await memberRef.update(<String, dynamic>{
      ...player.toMemberJson(),
      'lastSeen': ServerValue.timestamp,
    });
  }

  Future<void> setReady(String code, String playerId, bool ready) =>
      ref(FirebasePaths.member(code, playerId)).update({'ready': ready});

  Future<void> setTeam(String code, String playerId, Team team) =>
      ref(FirebasePaths.member(code, playerId)).update({'team': team.wire});

  Future<void> setRoomState(String code, RoomState state, {int? endsAt}) =>
      ref(FirebasePaths.room(code)).update(<String, dynamic>{
        'state': state.wire,
        if (endsAt != null) 'matchEndsAt': endsAt,
      });

  Future<void> setRoomMode(String code, GameMode mode) =>
      ref(FirebasePaths.room(code)).update({'mode': mode.wire});

  Future<void> setWeather(String code, Weather weather) =>
      ref(FirebasePaths.room(code)).update({'weather': weather.wire});

  Future<void> setShrinkRadius(String code, double radius) =>
      ref(FirebasePaths.room(code)).update({'shrinkRadius': radius});

  Future<void> setScores(String code, int red, int blue) =>
      ref(FirebasePaths.room(code))
          .update({'redScore': red, 'blueScore': blue});

  Future<void> setSharedOrigin(String code, Vec3 origin, double yaw) =>
      ref(FirebasePaths.room(code))
          .update({'origin': origin.toJson(), 'originYaw': yaw});

  Future<void> finishMatch(String code, String winnerId) =>
      ref(FirebasePaths.room(code))
          .update({'state': RoomState.selesai.wire, 'winnerId': winnerId});

  Stream<Room> roomStream(String code) =>
      ref(FirebasePaths.room(code)).onValue.map(
            (event) => Room.fromJson(event.snapshot.value),
          );

  Stream<List<Player>> memberStream(String code) =>
      ref(FirebasePaths.members(code)).onValue.map((event) {
        final raw = event.snapshot.value;
        if (raw is! Map) return <Player>[];
        return raw.entries
            .map(
                (entry) => Player.fromMember(entry.key.toString(), entry.value))
            .toList();
      });

  // ---------------------------------------------------------------- event stream

  Future<String> sendEvent(String code, GameEvent event) async {
    final pushed = ref(FirebasePaths.events(code)).push();
    await pushed.set(<String, dynamic>{
      ...event.toWire(),
      'ts': ServerValue.timestamp,
    });
    return pushed.key!;
  }

  /// Hanya event baru sejak join yang diputar, supaya tidak ada VFX basi.
  Stream<GameEvent> eventsStream(String code) {
    final query = ref(FirebasePaths.events(code))
        .orderByChild('ts')
        .startAt(serverNowMs - AppConstants.eventReplayWindow.inMilliseconds);
    return query.onChildAdded.map(
      (event) =>
          GameEvent.fromWire(event.snapshot.value, eventId: event.snapshot.key),
    );
  }

  Future<void> trimEvents(String code, {int keepMs = 30000}) async {
    final cutoff = serverNowMs - keepMs;
    final snapshot = await ref(FirebasePaths.events(code))
        .orderByChild('ts')
        .endBefore(cutoff)
        .get();
    if (!snapshot.exists) return;
    final batch = <String, dynamic>{};
    for (final child in snapshot.children) {
      final key = child.key;
      if (key != null) batch[FirebasePaths.event(code, key)] = null;
    }
    if (batch.isNotEmpty) await _database.ref().update(batch);
  }

  // ---------------------------------------------------------------- cooldown

  /// Client sudah cek, ini lapis kedua: timestamp server + transaksi RTDB.
  Future<bool> validateAndStampThrow(
      String code, String playerId, Weapon weapon) async {
    final result = await ref(FirebasePaths.cooldown(code, playerId, weapon.id))
        .runTransaction((current) {
      final last = current is num ? current.toInt() : 0;
      if (serverNowMs - last < weapon.cooldownMs - 150) {
        return Transaction.abort();
      }
      return Transaction.success(serverNowMs);
    });
    return result.committed;
  }

  Future<bool> claimProjectileHit(
      String code, String projectileId, String targetId) async {
    final result =
        await ref('$FirebasePaths.rooms/$code/hitClaims/$projectileId')
            .runTransaction((current) {
      if (current != null) return Transaction.abort();
      return Transaction.success(<String, dynamic>{
        'targetId': targetId,
        'at': serverNowMs,
      });
    });
    return result.committed;
  }

  // ---------------------------------------------------------------- HP & damage

  Future<DamageOutcome> applyDamage({
    required String roomCode,
    required String targetId,
    required String attackerId,
    required int damage,
    required String projectileId,
  }) async {
    final claim = await claimProjectileHit(roomCode, projectileId, targetId);
    if (!claim) {
      return const DamageOutcome(applied: false, hpAfter: 0, killed: false);
    }

    var hpAfter = 0;
    var wasAlive = false;
    final result =
        await ref(FirebasePaths.hp(targetId)).runTransaction((current) {
      final hp = current is num ? current.toInt() : AppConstants.maxHp;
      wasAlive = hp > 0;
      hpAfter = (hp - damage).clamp(0, AppConstants.maxHp).toInt();
      return Transaction.success(hpAfter);
    });
    if (!result.committed || !wasAlive) {
      return const DamageOutcome(applied: false, hpAfter: 0, killed: false);
    }

    await ref(FirebasePaths.member(roomCode, targetId)).update({'hp': hpAfter});
    await sendEvent(roomCode, GameEvent.hpUpdate(targetId, hpAfter));

    final killed = hpAfter <= 0;
    if (killed) {
      await _increment('${FirebasePaths.profile(attackerId)}/kill', 1);
      await _increment('${FirebasePaths.profile(targetId)}/death', 1);
      await ref(FirebasePaths.member(roomCode, targetId))
          .update({'alive': false});
    }
    return DamageOutcome(applied: true, hpAfter: hpAfter, killed: killed);
  }

  Future<void> _increment(String path, int delta) =>
      ref(path).runTransaction((current) {
        final value = current is num ? current.toInt() : 0;
        return Transaction.success(value + delta);
      });

  Future<void> setHp(String roomCode, String playerId, int hp) async {
    await ref(FirebasePaths.hp(playerId)).set(hp);
    await ref(FirebasePaths.member(roomCode, playerId))
        .update({'hp': hp, 'alive': hp > 0});
    await sendEvent(roomCode, GameEvent.hpUpdate(playerId, hp));
  }

  Stream<int> hpStream(String playerId) =>
      ref(FirebasePaths.hp(playerId)).onValue.map(
            (event) =>
                (event.snapshot.value as num?)?.toInt() ?? AppConstants.maxHp,
          );

  // ---------------------------------------------------------------- leaderboard

  Future<void> publishLeaderboard(
      String code, List<LeaderboardEntry> entries) async {
    final ranked = _rank(entries);
    await ref(FirebasePaths.leaderboard(code))
        .set(ranked.map((e) => e.toJson()).toList());
    await sendEvent(
      code,
      GameEvent.leaderboardUpdate(ranked.map((e) => e.toJson()).toList()),
    );
  }

  Stream<List<LeaderboardEntry>> leaderboardStream(String code) =>
      ref(FirebasePaths.leaderboard(code)).onValue.map((event) {
        final raw = event.snapshot.value;
        if (raw is! List && raw is! Map) return <LeaderboardEntry>[];
        final values = raw is List ? raw : (raw as Map).values.toList();
        return _rank(values.map(LeaderboardEntry.fromJson).toList());
      });

  List<LeaderboardEntry> _rank(List<LeaderboardEntry> input) {
    final sorted = [...input]..sort((a, b) {
        final byKill = b.kills.compareTo(a.kills);
        if (byKill != 0) return byKill;
        return a.deaths.compareTo(b.deaths);
      });
    return [
      for (var i = 0; i < sorted.length; i++) sorted[i].withRank(i + 1),
    ];
  }

  // ---------------------------------------------------------------- pose & dunia

  Future<void> publishPose({
    required String code,
    required String playerId,
    required Vec3 position,
    required double yaw,
  }) =>
      ref(FirebasePaths.member(code, playerId)).update(<String, dynamic>{
        'x': position.x,
        'y': position.y,
        'z': position.z,
        'yaw': yaw,
        'lastSeen': ServerValue.timestamp,
      });

  Future<Outcome<DropBox>> claimDropBox(
      String code, String boxId, String playerId) async {
    final boxRef = ref('${FirebasePaths.dropBoxes(code)}/$boxId');
    var claimed = false;
    var weaponId = '';
    var position = Vec3.zero;
    final result = await boxRef.runTransaction((current) {
      if (current is! Map) return Transaction.abort();
      final box = Map<String, dynamic>.from(current);
      if ((box['claimedBy'] as String? ?? '').isNotEmpty) {
        return Transaction.abort();
      }
      box['claimedBy'] = playerId;
      weaponId = (box['weaponId'] as String?) ?? 'sendal_emas';
      position = Vec3.from(box['position']);
      claimed = true;
      return Transaction.success(box);
    });
    if (!result.committed || !claimed) {
      return const Err<DropBox>('Drop box sudah diambil temanmu!');
    }
    return Ok<DropBox>(
      DropBox(
          id: boxId,
          weaponId: weaponId,
          position: position,
          spawnedAt: serverNowMs,
          claimedBy: playerId),
    );
  }

  Future<String> spawnDropBox(
      String code, String weaponId, Vec3 position) async {
    final pushed = ref(FirebasePaths.dropBoxes(code)).push();
    await pushed.set(<String, dynamic>{
      'weaponId': weaponId,
      'position': position.toJson(),
      'spawnedAt': ServerValue.timestamp,
      'claimedBy': '',
    });
    return pushed.key!;
  }

  Stream<List<DropBox>> dropBoxStream(String code) =>
      ref(FirebasePaths.dropBoxes(code)).onValue.map((event) {
        final raw = event.snapshot.value;
        if (raw is! Map) return <DropBox>[];
        return raw.entries
            .map((entry) => DropBox.fromJson(entry.key.toString(), entry.value))
            .where((box) => !box.isClaimed)
            .toList();
      });

  // ---------------------------------------------------------------- voice signaling

  Future<void> sendVoiceSignal(
          String code, String toPlayerId, Map<String, dynamic> signal) =>
      ref('${FirebasePaths.voiceSignals(code)}/$toPlayerId')
          .push()
          .set(<String, dynamic>{
        ...signal,
        'ts': ServerValue.timestamp,
      });

  Stream<Map<String, dynamic>> voiceSignalStream(
          String code, String playerId) =>
      ref('${FirebasePaths.voiceSignals(code)}/$playerId')
          .onChildAdded
          .map((event) {
        final raw = event.snapshot.value;
        return raw is Map
            ? Map<String, dynamic>.from(raw)
            : <String, dynamic>{};
      });

  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }
}
