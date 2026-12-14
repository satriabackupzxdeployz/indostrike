import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:uuid/uuid.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/outcome.dart';
import '../game/ar/ar_anchor.dart';
import '../game/ar/ar_world.dart';
import '../game/ar/shared_origin.dart';
import '../game/first_person_hands/hands_controller.dart';
import '../game/indo_strike_game.dart';
import '../game/systems/game_mode_rules.dart';
import '../game/systems/hit_effects_controller.dart';
import '../game/systems/respawn_system.dart';
import '../game/weapons/combo_tracker.dart';
import '../game/weapons/drop_box_controller.dart';
import '../game/weapons/projectile_simulator.dart';
import '../game/weapons/ultimate_controller.dart';
import '../game/weapons/weapon_catalog.dart';
import '../models/ar_frame.dart';
import '../models/drop_box.dart';
import '../models/game_event.dart';
import '../models/hit_info.dart';
import '../models/kill_feed_entry.dart';
import '../models/leaderboard_entry.dart';
import '../models/match_result.dart';
import '../models/player.dart';
import '../models/replay_frame.dart';
import '../models/projectile_state.dart';
import '../models/room.dart';
import '../models/vec3.dart';
import '../models/weapon.dart';
import 'ar_session_service.dart';
import 'audio_service.dart';
import 'cooldown_service.dart';
import 'firebase_service.dart';
import 'haptics_service.dart';
import 'replay_service.dart';
import 'storage_service.dart';
import 'voice_chat_service.dart';

/// Otak game: satu ChangeNotifier yang dipakai seluruh HUD.
class MatchController extends ChangeNotifier {
  MatchController({
    required FirebaseService firebase,
    required AudioService audio,
    required ArSessionService ar,
    required StorageService storage,
    required CooldownService cooldowns,
    required HapticsService haptics,
    required ReplayService replay,
    required VoiceChatService voice,
  })  : _firebase = firebase,
        _audio = audio,
        _ar = ar,
        _storage = storage,
        _cooldowns = cooldowns,
        _haptics = haptics,
        _replay = replay,
        _voice = voice,
        _dropBoxes = DropBoxController(firebase),
        _hands = HandsController(ar, audio),
        _sharedOrigin = SharedOrigin(ar, firebase) {
    _me = _storage.localPlayer;
    _cooldowns.onTick = () {
      if (_cooldownNotifyAt == null ||
          DateTime.now().isAfter(_cooldownNotifyAt!)) {
        _cooldownNotifyAt =
            DateTime.now().add(const Duration(milliseconds: 100));
        notifyListeners();
      }
    };
    _cooldowns.start();
  }

  final FirebaseService _firebase;
  final AudioService _audio;
  final ArSessionService _ar;
  final StorageService _storage;
  final CooldownService _cooldowns;
  final HapticsService _haptics;
  final ReplayService _replay;
  final VoiceChatService _voice;
  final DropBoxController _dropBoxes;
  final HandsController _hands;
  final SharedOrigin _sharedOrigin;

  final ProjectileSimulator _projectiles = ProjectileSimulator();
  final ComboTracker _combo = ComboTracker();
  final UltimateController _ultimate = UltimateController();
  final HitEffectsController _hitEffects = HitEffectsController();
  final RespawnSystem _respawn = RespawnSystem();
  final ArWorld _arWorld = const ArWorld();
  final Uuid _uuid = const Uuid();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final List<KillFeedEntry> _killFeed = [];

  IndoStrikeGame? _game;
  GameModeRules? _rules;
  Timer? _poseTimer;
  Timer? _matchTimer;
  Timer? _emakTimer;
  Timer? _slowMoTimer;
  Timer? _killCamTimer;
  DateTime? _cooldownNotifyAt;
  DateTime? _matchStartedAt;
  DateTime _lastFrameNotify = DateTime.fromMillisecondsSinceEpoch(0);
  Vec3 _lastPublishedPose = Vec3.zero;
  Offset _joystick = Offset.zero;
  Offset _parallax = Offset.zero;
  double _gyroX = 0;
  double _gyroY = 0;
  Size _screenSize = const Size(1080, 1920);
  bool _disposed = false;
  bool _offline = false;

  Player _me = const Player(id: '', nama: 'Pemain');
  Room? _room;
  List<Player> _players = [];
  List<LeaderboardEntry> _leaderboard = [];
  List<DropBox> _dropBoxesState = [];
  List<ReplayFrame> _killCamFrames = [];
  ArFrame _frame = ArFrame.fromMap(null);
  Weapon _currentWeapon = WeaponCatalog.sendal;
  List<Weapon> _inventory = [...WeaponCatalog.standard];
  Weather _weather = Weather.cerah;
  MatchResult? _result;
  String _toast = '';
  String _bigBanner = '';
  String _deathMessage = '';
  String _emoteCaption = '';
  int _respawnCountdown = 0;
  bool _leaderboardVisible = false;
  bool _dead = false;
  bool _showKillCam = false;
  bool _showResult = false;
  bool _muted = false;
  bool _isArMode = true;
  bool _aiming = false;
  bool _pushToTalk = false;
  int _comboCount = 0;
  int _coins = 0;

  // ------------------------------------------------------------------ public state

  Player get me => _me;
  Room? get room => _room;
  List<Player> get players => _players;
  List<LeaderboardEntry> get leaderboard => _leaderboard;
  List<KillFeedEntry> get killFeed => List.unmodifiable(_killFeed);
  List<ReplayFrame> get killCamFrames => _killCamFrames;
  List<DropBox> get dropBoxes => _dropBoxesState;
  ArFrame get frame => _frame;
  Weapon get currentWeapon => _currentWeapon;
  List<Weapon> get inventory => _inventory;
  Weather get weather => _weather;
  MatchResult? get result => _result;
  String get toast => _toast;
  String get bigBanner => _bigBanner;
  String get deathMessage => _deathMessage;
  String get emoteCaption => _emoteCaption;
  int get hp => _me.hp;
  int get respawnCountdown => _respawnCountdown;
  bool get leaderboardVisible => _leaderboardVisible;
  bool get dead => _dead;
  bool get showKillCam => _showKillCam;
  bool get showResult => _showResult;
  bool get muted => _muted;
  bool get isArMode => _isArMode;
  bool get aiming => _aiming;
  bool get pushToTalk => _pushToTalk;
  bool get canRespawn => _respawn.canRespawn;
  int get comboCount => _comboCount;
  int get coins => _coins;
  double get ultimateProgress => _ultimate.progress;
  bool get ultimateReady => _ultimate.ready;
  double get comboMultiplier => _combo.multiplier;
  double get shrinkRadius => _rules?.shrinkRadius ?? 0;
  int get redScore => _rules?.redScore ?? 0;
  int get blueScore => _rules?.blueScore ?? 0;
  HitInfo? get lastHit => _hitEffects.lastHit;
  double get vignette => _hitEffects.vignette;
  double get shake => _hitEffects.shake;
  bool get grayscale => _hitEffects.grayscale;
  bool get lowHp => _hitEffects.lowHp;
  bool get splatterVisible => _hitEffects.splatterVisible;
  bool get waterSplatter => _hitEffects.waterSplatter;
  bool get hitDirectionVisible => _hitEffects.directionVisible;
  double get hitDirectionDegrees => _hitEffects.hitDirectionDegrees;
  Offset get parallax => _parallax;
  bool get calibrationDone => _sharedOrigin.isReady;
  SharedOrigin get sharedOrigin => _sharedOrigin;
  CooldownTick cooldownOf(Weapon weapon) => _cooldowns.tick(weapon);
  bool canFire(Weapon weapon) => _cooldowns.canFire(weapon);
  int get fps => _frame.fps.round();
  bool get offline => _offline;
  bool get isQuickRoom => _room?.isQuick ?? false;

  // ------------------------------------------------------------------ lifecycle

  void attachGame(IndoStrikeGame game) => _game = game;

  void setScreenSize(Size size) => _screenSize = size;

  void setArMode(bool arMode) {
    _isArMode = arMode;
    notifyListeners();
  }

  Future<Outcome<String>> createRoom(GameMode mode) async {
    final code = RoomCode.generate();
    _me = _me.copyWith(isHost: true, hp: AppConstants.maxHp);
    _offline = false;
    try {
      final result = await _firebase
          .createRoom(code: code, host: _me, mode: mode)
          .timeout(AppConstants.networkTimeout);
      if (result case Ok<String>()) {
        await enterRoom(code, asHost: true)
            .timeout(AppConstants.networkTimeout);
      }
      return result;
    } on TimeoutException {
      return const Err<String>(
          'Koneksi kelamaan. Cek sinyal, atau main latihan dulu.');
    } catch (error) {
      return Err<String>('Gagal bikin room: $error');
    }
  }

  Future<Outcome<String>> joinRoom(String code) async {
    final normalized = code.trim().toUpperCase();
    _offline = false;
    try {
      final result = await _firebase
          .joinRoom(normalized, _me)
          .timeout(AppConstants.networkTimeout);
      if (result case Err<Player>()) {
        return Err<String>(result.error ?? 'Room nggak bisa dimasuki.');
      }
      _me = result.value!;
      await _storage.saveName(_me.nama);
      await _firebase.saveProfile(_me).timeout(AppConstants.networkTimeout);
      await enterRoom(normalized, asHost: false)
          .timeout(AppConstants.networkTimeout);
      return Ok<String>(normalized);
    } on TimeoutException {
      return const Err<String>(
          'Koneksi kelamaan. Cek sinyal, atau main latihan dulu.');
    } catch (error) {
      return Err<String>('Gagal masuk room: $error');
    }
  }

  /// FFA tanpa ribet: masuk room umum yang kodenya sama untuk semua pemain
  /// dalam jendela 10 menit & zona waktu yang sama. Kalau Firebase rewel,
  /// balik ke mode latihan lokal, bukan nunggu spinner selamanya.
  Future<Outcome<String>> quickPlayFfa() async {
    _offline = false;
    for (var attempt = 0; attempt < 2; attempt++) {
      final code = RoomCode.quickFfa(attempt: attempt);
      try {
        final result = await _firebase
            .quickJoinFfa(code: code, player: _me, mode: GameMode.ffa)
            .timeout(AppConstants.networkTimeout);
        if (result case Err<String>()) {
          final message = result.error ?? '';
          if (message.contains('penuh') || message.contains('jalan')) continue;
          return Err<String>(message);
        }
        _me = _me.copyWith(isHost: false, hp: AppConstants.maxHp);
        await enterRoom(code, asHost: false)
            .timeout(AppConstants.networkTimeout);
        final room = await _firebase
            .roomStream(code)
            .first
            .timeout(AppConstants.quickPlayRoomSyncTimeout);
        _room = room;
        notifyListeners();
        return Ok<String>(code);
      } on TimeoutException {
        break;
      } catch (_) {
        break;
      }
    }
    return _enterOfflineRoom();
  }

  Future<Outcome<String>> retryQuickPlay() => quickPlayFfa();

  Future<Outcome<String>> _enterOfflineRoom() {
    _offline = true;
    _room = Room(
      code: 'OFFLINE',
      hostId: _me.id,
      mode: GameMode.ffa,
      state: RoomState.lobby,
      members: {_me.id: _me},
      isQuick: true,
    );
    _players = [_me];
    notifyListeners();
    return Future.value(const Ok<String>('OFFLINE'));
  }

  Future<void> enterRoom(String code, {required bool asHost}) async {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    _poseTimer?.cancel();
    _matchTimer?.cancel();
    _emakTimer?.cancel();
    _room =
        Room(code: code, hostId: asHost ? _me.id : '', members: {_me.id: _me});
    await _firebase
        .bindPresence(code, _me)
        .timeout(AppConstants.networkTimeout);
    _subscriptions.add(_firebase.roomStream(code).listen(_onRoom));
    _subscriptions.add(_firebase.memberStream(code).listen(_onMembers));
    _subscriptions.add(_firebase.eventsStream(code).listen(_onEvent));
    _subscriptions
        .add(_firebase.leaderboardStream(code).listen(_onLeaderboard));
    _subscriptions.add(_firebase.dropBoxStream(code).listen(_onDropBoxes));
    _subscriptions.add(_ar.frames.listen(_onFrame));
    _subscriptions.add(gyroscopeEventStream().listen(_onGyro));
    _subscriptions.add(_firebase.hpStream(_me.id).listen(_onHp));

    _poseTimer = Timer.periodic(
        AppConstants.posePublishInterval, (_) => unawaited(_publishPose()));
    _audio.updateListener(_frame);
    unawaited(_voice.initialize(
      roomCode: code,
      playerId: _me.id,
      peers: _players.map((player) => player.id).toList(),
    ));
    notifyListeners();
  }

  bool get canStartQuickMatch {
    final room = _room;
    if (_offline || room == null || !room.isQuick) return false;
    if (_players.length < AppConstants.minPlayersToStart) return false;
    if (room.hostId == _me.id) return true;
    return !_players.any((player) => player.id == room.hostId);
  }

  Future<void> startMatch() async {
    var activeRoom = _room;
    if (_offline || activeRoom == null) return;
    if (activeRoom.isQuick && activeRoom.hostId != _me.id) {
      final staleHostId = activeRoom.hostId;
      if (_players.any((player) => player.id == staleHostId)) return;
      final claimed = await _firebase
          .claimQuickHostIfNeeded(activeRoom.code, _me.id)
          .timeout(AppConstants.networkTimeout);
      if (!claimed) return;
      activeRoom = activeRoom.copyWith(hostId: _me.id);
      _room = activeRoom;
    }
    if (activeRoom.hostId != _me.id) return;
    final rules = GameModeRules.forMode(activeRoom.mode);
    _rules = rules;
    _matchStartedAt = DateTime.now();
    _combo.reset();
    _ultimate.reset();
    _projectiles.clear();
    _hitEffects.reset();
    _replay.clear();
    _killFeed.clear();
    _result = null;
    _showResult = false;

    final assigned = <String, dynamic>{};
    for (var index = 0; index < _players.length; index++) {
      final player = _players[index];
      final team = activeRoom.mode.isTeamBased
          ? (index.isEven ? Team.merah : Team.biru)
          : Team.netral;
      assigned['${FirebasePaths.members(activeRoom.code)}/${player.id}/team'] =
          team.wire;
      assigned[FirebasePaths.hp(player.id)] = AppConstants.maxHp;
      assigned['${FirebasePaths.profile(player.id)}/kill'] = 0;
      assigned['${FirebasePaths.profile(player.id)}/death'] = 0;
    }
    await _firebase.updatePaths(assigned);
    await _firebase.setRoomState(
      activeRoom.code,
      RoomState.main,
      endsAt: _firebase.serverNowMs + const Duration(minutes: 5).inMilliseconds,
    );
    await _firebase.sendEvent(
      activeRoom.code,
      GameEvent.matchState(RoomState.main.wire,
          endsAt: _firebase.serverNowMs + 300000),
    );
    await _firebase.publishLeaderboard(
        activeRoom.code, rules.standings(_players));
    unawaited(_audio.play('ui_gas'));
    notifyListeners();
  }

  Future<void> leaveRoom() async {
    final code = _room?.code;
    if (!_offline && code != null) {
      try {
        await _firebase
            .leaveRoom(code, _me.id)
            .timeout(AppConstants.networkTimeout);
      } catch (_) {
        // Jangan bikin tombol keluar ikut nggantung kalau jaringan putus.
      }
    }
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    _room = null;
    _players = [];
    _offline = false;
    _dropBoxes.stop();
    _matchTimer?.cancel();
    _emakTimer?.cancel();
    _poseTimer?.cancel();
    notifyListeners();
  }

  // ------------------------------------------------------------------ input

  void setJoystick(Offset value) {
    _joystick = Offset(value.dx.clamp(-1, 1), value.dy.clamp(-1, 1));
  }

  void setAim(bool aiming) {
    _aiming = aiming;
    _hands.setAim(aiming);
    notifyListeners();
  }

  Future<void> switchWeapon(String weaponId) async {
    final weapon = WeaponCatalog.byId(weaponId);
    if (weapon.id != weaponId || weapon.id == _currentWeapon.id) return;
    _currentWeapon = weapon;
    _hands.setWeapon(weapon);
    unawaited(_haptics.uiTap());
    notifyListeners();
  }

  Future<void> throwWeapon() async {
    final activeRoom = _room;
    if (activeRoom == null || !activeRoom.isPlaying || _dead) return;
    final weapon = _currentWeapon;
    if (!_cooldowns.canFire(weapon)) {
      final remaining = _cooldowns.tick(weapon).remainingSeconds;
      _showToast('Cooldown! Tunggu ${remaining.toStringAsFixed(1)} detik lagi');
      unawaited(_audio.play('cooldown_blocked'));
      return;
    }
    final allowed =
        await _firebase.validateAndStampThrow(activeRoom.code, _me.id, weapon);
    if (!allowed) {
      _showToast('Cooldown! Server bilang tunggu dulu');
      unawaited(_audio.play('cooldown_blocked'));
      return;
    }
    _cooldowns.markFired(weapon);

    final comboCount = _combo.register(weapon.id);
    _comboCount = comboCount;
    if (comboCount >= 3) {
      _bigBanner = 'COMBO x3! GILA!';
      unawaited(_audio.play('combo_gila'));
      await _firebase.sendEvent(
        activeRoom.code,
        GameEvent.combo(
            senderId: _me.id, senderName: _me.nama, count: 3, multiplier: 2),
      );
    }

    final origin = _throwOrigin();
    final velocity = _throwVelocity(weapon);
    final target = _nearestTarget(origin);
    final event = GameEvent.throwWeapon(
      senderId: _me.id,
      senderName: _me.nama,
      weaponId: weapon.id,
      projectileId: _uuid.v4(),
      origin: origin,
      velocity: velocity,
      targetId: target?.id ?? '',
      comboMultiplier: _combo.multiplier,
    );
    _projectiles.spawnFromEvent(event, _firebase.serverNowMs);
    _hands.throwNow(weapon);
    unawaited(_audio.play(weapon.throwSfxId, position: origin));
    await _firebase.sendEvent(activeRoom.code, event);
    await _firebase.sendEvent(
      activeRoom.code,
      GameEvent.sfx(weapon.throwSfxId, position: origin, senderId: _me.id),
    );
    _spawnWorldVfx(weapon.vfxId, origin, scale: 0.6);
    notifyListeners();
  }

  Future<void> activateUltimate() async {
    final activeRoom = _room;
    if (activeRoom == null || !_ultimate.consume()) return;
    _bigBanner = 'ULTI EMAK!';
    unawaited(_audio.play('ulti_emak_throw'));
    final origin = _throwOrigin();
    await _firebase.sendEvent(
      activeRoom.code,
      GameEvent.ultimate(
          senderId: _me.id, senderName: _me.nama, position: origin),
    );
    await _firebase.sendEvent(
      activeRoom.code,
      GameEvent.sfx('ulti_emak_throw', position: origin, senderId: _me.id),
    );
    _spawnWorldVfx('hujan_sendal', origin, scale: 1.2);
    notifyListeners();
  }

  void toggleLeaderboard() {
    _leaderboardVisible = !_leaderboardVisible;
    notifyListeners();
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    _audio.setMuted(_muted);
    await _storage.saveMuted(_muted);
    notifyListeners();
  }

  Future<void> setVolumes({double? sfx, double? music}) async {
    if (sfx != null) {
      _audio.setSfxVolume(sfx);
      await _storage.saveSfxVolume(sfx);
    }
    if (music != null) {
      _audio.setMusicVolume(music);
      await _storage.saveMusicVolume(music);
    }
    notifyListeners();
  }

  Future<void> setPushToTalk(bool pressed) async {
    _pushToTalk = pressed;
    await _voice.setPushToTalk(pressed);
    notifyListeners();
  }

  Future<void> shout(int index) async {
    final ids = SfxCatalog.voiceShouts;
    if (index < 0 || index >= ids.length) return;
    await _voice.shout(ids[index], _me.nama);
  }

  Future<void> sendEmote(String emoteId) async {
    final code = _room?.code;
    if (code == null) return;
    await _firebase.sendEvent(
      code,
      GameEvent.emote(senderId: _me.id, senderName: _me.nama, emoteId: emoteId),
    );
  }

  Future<bool> calibrate(double normalizedX, double normalizedY) async {
    final code = _room?.code;
    if (code == null) return false;
    final ok = await _sharedOrigin.tapToAlign(
      roomCode: code,
      normalizedX: normalizedX,
      normalizedY: normalizedY,
      facingYaw: math.atan2(_frame.forward.x, -_frame.forward.z),
    );
    if (ok) {
      _showToast('Titik bersama terkunci. Semua pemain tap titik yang sama!');
    } else {
      _showToast('Bidang belum terdeteksi, arahkan kamera ke lantai.');
    }
    notifyListeners();
    return ok;
  }

  Future<void> respawn() async {
    final code = _room?.code;
    if (code == null || !_respawn.canRespawn) return;
    _respawn.reset();
    _dead = false;
    _deathMessage = '';
    _showKillCam = false;
    final spawn = _respawn.spawnPoint();
    _me = _me.copyWith(hp: AppConstants.maxHp, alive: true, position: spawn);
    await _firebase.setHp(code, _me.id, AppConstants.maxHp);
    await _firebase.sendEvent(code, GameEvent.respawn(_me.id));
    await _ar.setFallbackPose(
        position: Vec3(spawn.x, AppConstants.headHeight, spawn.z),
        yaw: 0,
        pitch: 0);
    unawaited(_audio.play('respawn'));
    _hitEffects.reset();
    notifyListeners();
  }

  // ------------------------------------------------------------------ streams

  void _onRoom(Room room) {
    if (_offline) {
      _room = room;
      notifyListeners();
      return;
    }
    final wasPlaying = _room?.isPlaying ?? false;
    _room = room;
    _weather = room.weather;
    if (room.isPlaying && !wasPlaying) {
      _rules = GameModeRules.forMode(room.mode);
      _matchStartedAt =
          DateTime.fromMillisecondsSinceEpoch(_firebase.serverNowMs);
      _dropBoxes.start(roomCode: room.code, isHost: room.hostId == _me.id);
      _matchTimer?.cancel();
      _matchTimer =
          Timer.periodic(const Duration(seconds: 1), (_) => _tickMatch());
      _emakTimer?.cancel();
      if (room.hostId == _me.id) {
        _emakTimer =
            Timer.periodic(const Duration(seconds: 55), (_) => _emakShout());
      }
      unawaited(_audio.startAmbient(_weather));
    }
    if (!room.isPlaying && wasPlaying) {
      _dropBoxes.stop();
      _matchTimer?.cancel();
      _emakTimer?.cancel();
    }
    if (room.state == RoomState.selesai && !_showResult) {
      unawaited(_buildResult());
    }
    notifyListeners();
  }

  void _onMembers(List<Player> members) {
    _players = members;
    final own = members.where((player) => player.id == _me.id).firstOrNull;
    if (own != null) _me = own.copyWith(koin: _me.koin, skinId: _me.skinId);
    for (final player in members) {
      unawaited(_voice.ensurePeer(player.id));
      _replay.record(
        player.id,
        ReplayFrame(
          at: DateTime.now(),
          camera: player.position,
          forward: Vec3(math.sin(player.yaw), 0, -math.cos(player.yaw)),
          yaw: player.yaw,
          weaponId: _currentWeapon.id,
          victimPosition: _me.position,
        ),
      );
    }
    notifyListeners();
  }

  void _onLeaderboard(List<LeaderboardEntry> entries) {
    _leaderboard = entries;
    notifyListeners();
  }

  void _onDropBoxes(List<DropBox> boxes) {
    _dropBoxesState = boxes;
    notifyListeners();
  }

  void _onHp(int hp) {
    if (_disposed) return;
    _me = _me.copyWith(hp: hp);
    _hitEffects.updateHp(hp);
    unawaited(_audio.setLowHpHeartbeat(_hitEffects.lowHp));
    notifyListeners();
  }

  void _onGyro(GyroscopeEvent event) {
    _gyroX = (_gyroX + event.y * 0.016).clamp(-0.35, 0.35);
    _gyroY = (_gyroY + event.x * 0.016).clamp(-0.35, 0.35);
    _parallax = Offset(_gyroX, _gyroY);
  }

  void _onFrame(ArFrame frame) {
    _frame = frame;
    _audio.updateListener(frame);
    _hitEffects.decay(0.05);

    final localPosition =
        frame.camera + Vec3(_joystick.dx, 0, -_joystick.dy) * 1.4;
    if (_joystick != Offset.zero && !_isArMode) {
      _joystick = Offset.zero;
      unawaited(_ar.setFallbackPose(
        position:
            Vec3(localPosition.x, AppConstants.headHeight, localPosition.z),
        yaw: _gyroX,
        pitch: _gyroY * 0.4,
      ));
    }

    final impacts = _projectiles.step(
      0.05,
      localPlayer: _me.copyWith(position: localPosition),
      weather: _weather,
      onLocalHit: (projectile, headshot) =>
          unawaited(_onLocalHit(projectile, headshot)),
    );
    for (final impact in impacts) {
      if (impact.exploded) {
        _spawnWorldVfx(impact.projectile.weapon.vfxId, impact.position,
            scale: impact.projectile.weapon.scale);
      }
    }

    final anchors = _arWorld.buildAnchors(
      players: _players,
      localPlayerId: _me.id,
      projectiles: _projectiles.projectiles,
      dropBoxes: _dropBoxesState,
      nowMs: _firebase.serverNowMs,
      mode: _room?.mode ?? GameMode.ffa,
    );
    unawaited(_ar.setAnchors(anchors));

    if (_room?.mode == GameMode.battleRoyale) {
      unawaited(_ar.setShrinkCircle(_rules?.shrinkRadius ?? 0));
    }

    for (final box in _dropBoxesState) {
      if (box.isClaimed) continue;
      final ground = box.position.withY(0);
      if (localPosition.distanceTo(ground) < 0.95) {
        unawaited(_tryClaimBox(box));
      }
    }

    if (DateTime.now().difference(_lastFrameNotify).inMilliseconds >= 100) {
      _lastFrameNotify = DateTime.now();
      notifyListeners();
    }
  }

  void _onEvent(GameEvent event) {
    final code = _room?.code ?? '';
    switch (event.type) {
      case EventType.throwWeapon:
        _projectiles.spawnFromEvent(event, _firebase.serverNowMs);
        _spawnWorldVfx(WeaponCatalog.byId(event.weaponId).vfxId, event.position,
            scale: 0.6);
      case EventType.sfx:
        if (event.senderId == _me.id) break;
        unawaited(_audio.playFromEvent(event));
      case EventType.damage:
        _onRemoteDamage(event);
      case EventType.hpUpdate:
        if (event.str('playerId') == _me.id) {
          _me = _me.copyWith(
              hp: (event.payload['hp'] as num?)?.toInt() ?? _me.hp);
          _hitEffects.updateHp(_me.hp);
        }
      case EventType.kill:
        _onKillEvent(event);
      case EventType.leaderboardUpdate:
        final raw = event.payload['players'];
        if (raw is List) {
          _leaderboard = raw.map(LeaderboardEntry.fromJson).toList();
        }
      case EventType.dropBox:
        unawaited(_audio.play('drop_box_jatuh', position: event.position));
        _spawnWorldVfx('drop_box_beam', event.position, scale: 1.2);
      case EventType.dropBoxClaim:
        if (event.senderId == _me.id) {
          _grantSecretWeapon(event.weaponId);
        } else {
          _addFeed('${event.senderName} dapet drop box!');
        }
      case EventType.combo:
        if (event.senderId != _me.id) {
          _bigBanner = '${event.senderName}: COMBO x3! GILA!';
          unawaited(_audio.play('combo_gila'));
        }
      case EventType.ultimate:
        _projectiles.spawnUltimate(
            event, _firebase.serverNowMs, event.position);
        _spawnWorldVfx('hujan_sendal', event.position, scale: 1.2);
      case EventType.voiceShout:
        _onVoiceShout(event);
      case EventType.emote:
        _emoteCaption = '${event.senderName}: ${event.str('emoteId')}';
        unawaited(_audio.play('emote_ok_gas'));
        _scheduleCaptionClear();
      case EventType.weather:
        _weather = WeatherInfo.parse(event.str('weather'));
        unawaited(_audio.startAmbient(_weather));
      case EventType.matchState:
        if (event.str('state') == RoomState.selesai.wire) {
          unawaited(_buildResult());
        }
      case EventType.respawn:
        _addFeed('${_nameOf(event.senderId)} respawn, gas lagi!');
      case EventType.hitConfirm:
      case EventType.pose:
      case EventType.unknown:
        break;
    }
    if (code.isNotEmpty && event.type == EventType.throwWeapon) {
      _addFeed(
          '${event.senderName} melempar ${Formatters.weaponLabel(event.weaponId)} ke ${_nameOf(event.targetId)}');
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------ damage & kill

  Future<void> _onLocalHit(ProjectileState projectile, bool headshot) async {
    final code = _room?.code;
    if (code == null || !_me.isAlive) return;
    final splash = projectile.weapon.isExplosive && projectile.exploded;
    final base = headshot
        ? projectile.effectiveHeadshotDamage
        : splash
            ? projectile.effectiveSplashDamage
            : projectile.effectiveDamage;
    final damage = math.max(1, base);
    final outcome = await _firebase.applyDamage(
      roomCode: code,
      targetId: _me.id,
      attackerId: projectile.ownerId,
      damage: damage,
      projectileId: projectile.id,
    );
    if (!outcome.applied) return;

    final hit = HitInfo(
      attackerId: projectile.ownerId,
      attackerName: projectile.ownerName,
      weaponId: projectile.weapon.id,
      damage: damage,
      position: projectile.position,
      directionDegrees: _frame.directionDegrees(projectile.origin),
      isHeadshot: headshot,
      hpAfter: outcome.hpAfter,
      at: DateTime.now(),
    );
    _hitEffects.registerHit(hit, outcome.hpAfter);
    _me = _me.copyWith(hp: outcome.hpAfter);
    if (hit.isBigHit) {
      unawaited(_haptics.bigHit());
    } else {
      unawaited(_haptics.smallHit());
    }
    unawaited(
        _audio.play(projectile.weapon.hitSfxId, position: projectile.position));
    unawaited(_audio.play('aduh'));
    _hands.flinch();
    if (_ultimate.onTakenHit()) unawaited(_audio.play('ultimate_ready'));
    _spawnWorldVfx('hit_spark', projectile.position, scale: 0.8);

    await _firebase.sendEvent(
      code,
      GameEvent.damage(
        attackerId: projectile.ownerId,
        attackerName: projectile.ownerName,
        targetId: _me.id,
        weaponId: projectile.weapon.id,
        damage: damage,
        projectileId: projectile.id,
        position: projectile.position,
        headshot: headshot,
      ),
    );
    await _firebase.sendEvent(
      code,
      GameEvent.sfx(projectile.weapon.hitSfxId,
          position: projectile.position, senderId: _me.id),
    );

    if (outcome.killed) {
      final distance =
          projectile.origin.distanceTo(projectile.position).round();
      final slowMotion = (projectile.weapon.id == 'galon' ||
              projectile.weapon.id == 'sendal') &&
          distance >= 8;
      await _firebase.sendEvent(
        code,
        GameEvent.kill(
          attackerId: projectile.ownerId,
          attackerName: projectile.ownerName,
          victimId: _me.id,
          victimName: _me.nama,
          weaponId: projectile.weapon.id,
          distance: distance,
          slowMotion: slowMotion,
        ),
      );
    }
    notifyListeners();
  }

  void _onRemoteDamage(GameEvent event) {
    if (event.senderId == _me.id) return;
    _spawnWorldVfx('hit_spark', event.position, scale: 0.7);
    _addFeed(
        '${event.senderName} kena ${event.damage} dari ${Formatters.weaponLabel(event.weaponId)}');
  }

  void _onKillEvent(GameEvent event) {
    final attackerId = event.str('attackerId');
    final victimId = event.str('victimId');
    final weaponId = event.weaponId;
    _addFeed('${event.senderName} mengalahkan ${event.str('victimName')}',
        isKill: true);
    _rules?.onKill(attackerId, victimId, _players);

    if (attackerId == _me.id) {
      _bigBanner = 'KILL! +100';
      unawaited(_audio.play('nice_kill'));
      unawaited(_audio.play('kill_confetti'));
      unawaited(_haptics.kill());
      _spawnScreenVfx('confetti_sarung');
      if (_ultimate.onDealtHit()) unawaited(_audio.play('ultimate_ready'));
      _scheduleBannerClear();
      unawaited(_firebase.sendEvent(
        _room?.code ?? '',
        GameEvent.sfx('nice_kill', position: event.position, senderId: _me.id),
      ));
    }

    if (victimId == _me.id) {
      _die(event.senderName, weaponId, attackerId);
    }

    if (event.payload['slowMotion'] == true &&
        (attackerId == _me.id || victimId == _me.id)) {
      _triggerSlowMotion();
    }

    if (_room?.hostId == _me.id && _rules != null) {
      unawaited(_firebase.publishLeaderboard(
          _room!.code, _rules!.standings(_players)));
    }
  }

  void _die(String killerName, String weaponId, String killerId) {
    if (_dead) return;
    _dead = true;
    _deathMessage =
        'Kamu dikalahkan oleh $killerName dengan ${Formatters.weaponLabel(weaponId)}';
    _killCamFrames = _replay.killCam(killerId);
    _showKillCam = _killCamFrames.isNotEmpty;
    _respawn.die((seconds) {
      _respawnCountdown = seconds;
      notifyListeners();
    });
    unawaited(_audio.play('aduh_kalah'));
    unawaited(_audio.play('kalah'));
    _hitEffects.updateHp(0);
    _killCamTimer?.cancel();
    _killCamTimer = Timer(AppConstants.killCamDuration, () {
      _showKillCam = false;
      notifyListeners();
    });
    notifyListeners();
  }

  void _triggerSlowMotion() {
    _game?.setSlowMotion(0.28);
    unawaited(_audio.play('slowmo_in'));
    _slowMoTimer?.cancel();
    _slowMoTimer = Timer(AppConstants.slowMotionDuration, () {
      _game?.setSlowMotion(1);
      unawaited(_audio.play('slowmo_out'));
      unawaited(_audio.play('galon_explosion'));
    });
  }

  // ------------------------------------------------------------------ helpers

  void _tickMatch() {
    final code = _room?.code;
    final rules = _rules;
    if (code == null || rules == null || !(_room?.isPlaying ?? false)) return;
    final elapsed =
        DateTime.now().difference(_matchStartedAt ?? DateTime.now());
    rules.tick(elapsed, _players);
    if (rules.shrinkRadius > 0) {
      unawaited(_ar.setShrinkCircle(rules.shrinkRadius));
    }
    if (rules is TeamDeathmatchRules || rules is CaptureGalonRules) {
      unawaited(_firebase.setScores(code, rules.redScore, rules.blueScore));
    }
    if (_room?.hostId == _me.id) {
      unawaited(_firebase.publishLeaderboard(code, rules.standings(_players)));
      if (rules.finished) unawaited(_finishMatch(rules.winnerId));
      if (elapsed.inSeconds % 90 == 0 && elapsed.inSeconds > 0) {
        final next =
            Weather.values[math.Random().nextInt(Weather.values.length)];
        _weather = next;
        unawaited(_firebase.setWeather(code, next));
        unawaited(_firebase.sendEvent(code, GameEvent.weather(next.wire)));
      }
    }
    notifyListeners();
  }

  Future<void> _finishMatch(String? winnerId) async {
    final code = _room?.code;
    if (code == null) return;
    await _firebase.finishMatch(code, winnerId ?? '');
    await _firebase.sendEvent(
        code, GameEvent.matchState(RoomState.selesai.wire));
    await _firebase.trimEvents(code);
  }

  Future<void> _buildResult() async {
    if (_showResult) return;
    final ranked = _leaderboard.isNotEmpty
        ? _leaderboard
        : (_rules?.standings(_players) ?? const <LeaderboardEntry>[]);
    final won = ranked.isNotEmpty && ranked.first.playerId == _me.id;
    final reward = won ? 50 : 10;
    _coins = await _storage.addKoin(reward);
    await _firebase.updateKoin(_me.id, _coins);
    _result = MatchResult(
      modeWire: _room?.mode.wire ?? GameMode.ffa.wire,
      ranked: ranked,
      winnerName: ranked.isNotEmpty ? ranked.first.name : '-',
      coinsEarned: reward,
      finishedAt: DateTime.now(),
    );
    _showResult = true;
    unawaited(_audio.play(won ? 'taraaa' : 'menang'));
    _spawnScreenVfx('confetti_sarung');
    notifyListeners();
  }

  void _grantSecretWeapon(String weaponId) {
    final weapon = WeaponCatalog.byId(weaponId);
    if (!weapon.isSecret) return;
    _inventory = [..._inventory.where((w) => !w.isSecret), weapon];
    _currentWeapon = weapon;
    _hands.setWeapon(weapon);
    _bigBanner = 'DAPET ${weapon.name}!';
    unawaited(_audio.play('drop_box_ambil'));
    _scheduleBannerClear();
  }

  Future<void> _tryClaimBox(DropBox box) async {
    final claimed = await _dropBoxes.tryClaim(box, _me.id, _me.position);
    if (claimed != null) _grantSecretWeapon(claimed.weaponId);
  }

  void _emakShout() {
    final code = _room?.code;
    if (code == null) return;
    unawaited(_firebase.sendEvent(
      code,
      GameEvent.sfx('emak_emak_woy',
          position: const Vec3(8, 1, 8), volume: 0.85),
    ));
  }

  void _onVoiceShout(GameEvent event) {
    final lineId = event.str('lineId');
    final index = SfxCatalog.voiceShouts.indexOf(lineId);
    final label = index >= 0 ? SfxCatalog.quickShoutLabels[index] : lineId;
    _addFeed('${event.senderName}: $label');
    unawaited(
        _audio.play(lineId, position: _frame.camera + const Vec3(2, 0, 2)));
  }

  Vec3 _throwOrigin() {
    final forward = _frame.forward.normalized();
    final right = _frame.right.normalized();
    return _frame.camera +
        forward * 0.35 +
        right * 0.10 +
        const Vec3(0, -0.12, 0);
  }

  Vec3 _throwVelocity(Weapon weapon) {
    final forward = _frame.forward.normalized();
    return forward * weapon.speed + const Vec3(0, 1.6, 0);
  }

  Player? _nearestTarget(Vec3 origin) {
    Player? best;
    var bestDistance = double.infinity;
    for (final player in _players) {
      if (player.id == _me.id || !player.isAlive) continue;
      final distance = origin.distanceTo(player.position);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = player;
      }
    }
    return best;
  }

  String _nameOf(String playerId) =>
      _players
          .where((player) => player.id == playerId)
          .map((player) => player.nama)
          .firstOrNull ??
      'seseorang';

  Future<void> _publishPose() async {
    final code = _room?.code;
    if (_offline || code == null || _me.id.isEmpty) return;
    final position = _frame.camera;
    final yaw = math.atan2(_frame.forward.x, -_frame.forward.z);
    try {
      await _firebase.publishPose(
          code: code, playerId: _me.id, position: position, yaw: yaw);
    } catch (_) {
      return;
    }
    if (position.distanceTo(_lastPublishedPose) > 0.35 &&
        _room?.isPlaying == true) {
      _lastPublishedPose = position;
      unawaited(_audio.play('footstep_tuk', volume: 0.35));
    }
  }

  void _spawnWorldVfx(String vfxId, Vec3 world, {double scale = 1}) {
    final screen = _frame.project(world, _screenSize);
    if (screen == null) return;
    _game?.spawnVfx(vfxId, screen, scale: scale);
  }

  void _spawnScreenVfx(String vfxId) {
    _game?.spawnVfx(
        vfxId, Offset(_screenSize.width / 2, _screenSize.height * 0.35),
        scale: 1.3);
  }

  void _addFeed(String text, {bool isKill = false}) {
    _killFeed.insert(
        0,
        KillFeedEntry(
            id: _uuid.v4(), text: text, at: DateTime.now(), isKill: isKill));
    if (_killFeed.length > 6) _killFeed.removeLast();
  }

  void _showToast(String text) {
    _toast = text;
    notifyListeners();
    Timer(const Duration(seconds: 2), () {
      if (_toast == text) {
        _toast = '';
        notifyListeners();
      }
    });
  }

  void _scheduleBannerClear() {
    Timer(const Duration(milliseconds: 1600), () {
      _bigBanner = '';
      notifyListeners();
    });
  }

  void _scheduleCaptionClear() {
    Timer(const Duration(milliseconds: 1800), () {
      _emoteCaption = '';
      notifyListeners();
    });
  }

  void clearToast() {
    _toast = '';
    notifyListeners();
  }

  List<ArAnchor> debugAnchors() => _arWorld.buildAnchors(
        players: _players,
        localPlayerId: _me.id,
        projectiles: _projectiles.projectiles,
        dropBoxes: _dropBoxesState,
        nowMs: _firebase.serverNowMs,
      );

  @override
  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _poseTimer?.cancel();
    _matchTimer?.cancel();
    _emakTimer?.cancel();
    _slowMoTimer?.cancel();
    _killCamTimer?.cancel();
    _dropBoxes.stop();
    _respawn.dispose();
    _hands.dispose();
    unawaited(_voice.dispose());
    super.dispose();
  }
}
