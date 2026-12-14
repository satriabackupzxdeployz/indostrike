import 'vec3.dart';

enum EventType {
  throwWeapon('throw'),
  damage('damage'),
  hpUpdate('hp_update'),
  sfx('sfx'),
  leaderboardUpdate('leaderboard_update'),
  pose('pose'),
  dropBox('drop_box'),
  dropBoxClaim('drop_box_claim'),
  kill('kill'),
  respawn('respawn'),
  emote('emote'),
  weather('weather'),
  matchState('match_state'),
  combo('combo'),
  ultimate('ultimate'),
  voiceShout('voice_shout'),
  hitConfirm('hit_confirm'),
  unknown('unknown');

  const EventType(this.wire);
  final String wire;

  static EventType parse(String? value) {
    for (final type in EventType.values) {
      if (type.wire == value) return type;
    }
    return EventType.unknown;
  }
}

/// Satu event JSON kecil yang dikirim lewat Firebase Realtime Database.
/// Tidak pernah berisi gambar, video, atau audio: hanya data + timestamp server.
class GameEvent {
  const GameEvent(
    this.type,
    this.payload, {
    this.timestamp,
    this.eventId,
  });

  final EventType type;
  final Map<String, dynamic> payload;
  final int? timestamp;
  final String? eventId;

  String get senderId => str('senderId');
  String get senderName => str('senderName');
  String get weaponId => str('weaponId');
  String get targetId => str('targetId');
  String get sfxId => str('sfxId');
  String get projectileId => str('projectileId');
  Vec3 get position => Vec3.from(payload['position']);
  Vec3 get velocity => Vec3.from(payload['velocity']);
  int get damage => (payload['damage'] as num?)?.toInt() ?? 0;
  double get volume => (payload['volume'] as num?)?.toDouble() ?? 1;
  double get comboMultiplier =>
      (payload['comboMultiplier'] as num?)?.toDouble() ?? 1;

  String str(String key) => payload[key] as String? ?? '';

  Map<String, dynamic> toWire() => <String, dynamic>{
        'type': type.wire,
        ...payload,
      };

  factory GameEvent.fromWire(dynamic json, {String? eventId}) {
    if (json is! Map) return const GameEvent(EventType.unknown, {});
    final payload = json.map((key, value) => MapEntry(key.toString(), value));
    final type = EventType.parse(payload.remove('type') as String?);
    final ts = payload.remove('ts');
    return GameEvent(
      type,
      payload,
      timestamp: (ts as num?)?.toInt(),
      eventId: eventId,
    );
  }

  factory GameEvent.throwWeapon({
    required String senderId,
    required String senderName,
    required String weaponId,
    required String projectileId,
    required Vec3 origin,
    required Vec3 velocity,
    required String targetId,
    double comboMultiplier = 1,
    String? sfxId,
  }) =>
      GameEvent(
        EventType.throwWeapon,
        {
          'senderId': senderId,
          'senderName': senderName,
          'weaponId': weaponId,
          'projectileId': projectileId,
          'targetId': targetId,
          'position': origin.toJson(),
          'velocity': velocity.toJson(),
          'comboMultiplier': comboMultiplier,
          if (sfxId != null) 'sfxId': sfxId,
        },
      );

  factory GameEvent.damage({
    required String attackerId,
    required String attackerName,
    required String targetId,
    required String weaponId,
    required int damage,
    required String projectileId,
    required Vec3 position,
    required bool headshot,
  }) =>
      GameEvent(
        EventType.damage,
        {
          'senderId': attackerId,
          'senderName': attackerName,
          'attackerId': attackerId,
          'attackerName': attackerName,
          'targetId': targetId,
          'weaponId': weaponId,
          'projectileId': projectileId,
          'damage': damage,
          'headshot': headshot,
          'position': position.toJson(),
        },
      );

  factory GameEvent.hpUpdate(String playerId, int hp) => GameEvent(
        EventType.hpUpdate,
        {'senderId': playerId, 'playerId': playerId, 'hp': hp},
      );

  factory GameEvent.sfx(
    String sfxId, {
    required Vec3 position,
    double volume = 1,
    String senderId = '',
    int? delayMs,
  }) =>
      GameEvent(
        EventType.sfx,
        {
          'senderId': senderId,
          'sfxId': sfxId,
          'position': position.toJson(),
          'volume': volume,
          if (delayMs != null) 'delayMs': delayMs,
        },
      );

  factory GameEvent.leaderboardUpdate(List<Map<String, dynamic>> players) =>
      GameEvent(
        EventType.leaderboardUpdate,
        {'players': players},
      );

  factory GameEvent.pose({
    required String playerId,
    required Vec3 position,
    required double yaw,
  }) =>
      GameEvent(
        EventType.pose,
        {
          'senderId': playerId,
          'position': position.toJson(),
          'yaw': yaw,
        },
      );

  factory GameEvent.kill({
    required String attackerId,
    required String attackerName,
    required String victimId,
    required String victimName,
    required String weaponId,
    required int distance,
    required bool slowMotion,
  }) =>
      GameEvent(
        EventType.kill,
        {
          'senderId': attackerId,
          'senderName': attackerName,
          'attackerId': attackerId,
          'attackerName': attackerName,
          'victimId': victimId,
          'victimName': victimName,
          'weaponId': weaponId,
          'distance': distance,
          'slowMotion': slowMotion,
        },
      );

  factory GameEvent.respawn(String playerId) => GameEvent(
        EventType.respawn,
        {'senderId': playerId, 'playerId': playerId},
      );

  factory GameEvent.dropBox({
    required String boxId,
    required String weaponId,
    required Vec3 position,
  }) =>
      GameEvent(
        EventType.dropBox,
        {
          'boxId': boxId,
          'weaponId': weaponId,
          'position': position.toJson(),
        },
      );

  factory GameEvent.dropBoxClaim({
    required String boxId,
    required String playerId,
    required String weaponId,
  }) =>
      GameEvent(
        EventType.dropBoxClaim,
        {'senderId': playerId, 'boxId': boxId, 'weaponId': weaponId},
      );

  factory GameEvent.voiceShout({
    required String senderId,
    required String senderName,
    required String lineId,
  }) =>
      GameEvent(
        EventType.voiceShout,
        {
          'senderId': senderId,
          'senderName': senderName,
          'lineId': lineId,
        },
      );

  factory GameEvent.emote({
    required String senderId,
    required String senderName,
    required String emoteId,
  }) =>
      GameEvent(
        EventType.emote,
        {
          'senderId': senderId,
          'senderName': senderName,
          'emoteId': emoteId,
        },
      );

  factory GameEvent.combo({
    required String senderId,
    required String senderName,
    required int count,
    required double multiplier,
  }) =>
      GameEvent(
        EventType.combo,
        {
          'senderId': senderId,
          'senderName': senderName,
          'count': count,
          'comboMultiplier': multiplier,
        },
      );

  factory GameEvent.ultimate({
    required String senderId,
    required String senderName,
    required Vec3 position,
  }) =>
      GameEvent(
        EventType.ultimate,
        {
          'senderId': senderId,
          'senderName': senderName,
          'position': position.toJson(),
        },
      );

  factory GameEvent.weather(String weatherWire) => GameEvent(
        EventType.weather,
        {'weather': weatherWire},
      );

  factory GameEvent.matchState(String state, {int? endsAt}) => GameEvent(
        EventType.matchState,
        {'state': state, if (endsAt != null) 'endsAt': endsAt},
      );
}
