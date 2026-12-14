import 'dart:math' as math;

import '../core/constants.dart';
import 'player.dart';
import 'vec3.dart';

enum GameMode { ffa, battleRoyale, captureGalon, teamDeathmatch }

extension GameModeInfo on GameMode {
  String get wire => switch (this) {
        GameMode.ffa => 'ffa',
        GameMode.battleRoyale => 'battle_royale_sarung',
        GameMode.captureGalon => 'capture_the_galon',
        GameMode.teamDeathmatch => 'team_deathmatch',
      };

  String get label => switch (this) {
        GameMode.ffa => 'FFA · bebas sikat',
        GameMode.battleRoyale => 'BR Sarung',
        GameMode.captureGalon => 'Rebut Galon',
        GameMode.teamDeathmatch => 'Tim 5 menit',
      };

  String get description => switch (this) {
        GameMode.ffa =>
          'Nggak ada tim. Siapa kena, siapa pamer. Paling banyak kena sendal, dia yang pulang bawa gelar.',
        GameMode.battleRoyale =>
          'Lapangan makin lama makin sempit. Yang terakhir masih berdiri, menang.',
        GameMode.captureGalon =>
          'Ambil galon tim sebelah, bawa balik ke base. Jangan tumpah di jalan.',
        GameMode.teamDeathmatch =>
          'Dua tim, lima menit. Ributnya dihitung, teriakannya nggak.',
      };

  bool get isTeamBased =>
      this == GameMode.captureGalon || this == GameMode.teamDeathmatch;

  static GameMode parse(String? value) => switch (value) {
        'battle_royale_sarung' => GameMode.battleRoyale,
        'capture_the_galon' => GameMode.captureGalon,
        'team_deathmatch' => GameMode.teamDeathmatch,
        _ => GameMode.ffa,
      };
}

enum RoomState { lobby, kalibrasi, main, selesai }

extension RoomStateWire on RoomState {
  String get wire => switch (this) {
        RoomState.lobby => 'lobby',
        RoomState.kalibrasi => 'kalibrasi',
        RoomState.main => 'main',
        RoomState.selesai => 'selesai',
      };

  static RoomState parse(String? value) => switch (value) {
        'kalibrasi' => RoomState.kalibrasi,
        'main' => RoomState.main,
        'selesai' => RoomState.selesai,
        _ => RoomState.lobby,
      };
}

enum Weather { cerah, hujan, panas }

extension WeatherInfo on Weather {
  String get wire => switch (this) {
        Weather.cerah => 'cerah',
        Weather.hujan => 'hujan',
        Weather.panas => 'panas',
      };

  String get label => switch (this) {
        Weather.cerah => 'Cerah',
        Weather.hujan => 'Hujan, galon licin',
        Weather.panas => 'Panas, silau dikit',
      };

  double get slipperiness => switch (this) {
        Weather.hujan => 0.72,
        Weather.panas => 1.05,
        Weather.cerah => 1,
      };

  static Weather parse(String? value) => switch (value) {
        'hujan' => Weather.hujan,
        'panas' => Weather.panas,
        _ => Weather.cerah,
      };
}

class Room {
  const Room({
    required this.code,
    required this.hostId,
    this.mode = GameMode.ffa,
    this.state = RoomState.lobby,
    this.weather = Weather.cerah,
    this.maxPlayers = 12,
    this.createdAt = 0,
    this.matchEndsAt = 0,
    this.shrinkRadius = 12,
    this.redScore = 0,
    this.blueScore = 0,
    this.origin = Vec3.zero,
    this.originYaw = 0,
    this.members = const {},
    this.winnerId = '',
    this.isQuick = false,
  });

  final String code;
  final String hostId;
  final GameMode mode;
  final RoomState state;
  final Weather weather;
  final int maxPlayers;
  final int createdAt;
  final int matchEndsAt;
  final double shrinkRadius;
  final int redScore;
  final int blueScore;
  final Vec3 origin;
  final double originYaw;
  final Map<String, Player> members;
  final String winnerId;
  final bool isQuick;

  int get playerCount => members.length;
  bool get isFull => members.length >= maxPlayers;
  bool get isPlaying => state == RoomState.main;

  Room copyWith({
    String? code,
    String? hostId,
    GameMode? mode,
    RoomState? state,
    Weather? weather,
    int? maxPlayers,
    int? createdAt,
    int? matchEndsAt,
    double? shrinkRadius,
    int? redScore,
    int? blueScore,
    Vec3? origin,
    double? originYaw,
    Map<String, Player>? members,
    String? winnerId,
    bool? isQuick,
  }) =>
      Room(
        code: code ?? this.code,
        hostId: hostId ?? this.hostId,
        mode: mode ?? this.mode,
        state: state ?? this.state,
        weather: weather ?? this.weather,
        maxPlayers: maxPlayers ?? this.maxPlayers,
        createdAt: createdAt ?? this.createdAt,
        matchEndsAt: matchEndsAt ?? this.matchEndsAt,
        shrinkRadius: shrinkRadius ?? this.shrinkRadius,
        redScore: redScore ?? this.redScore,
        blueScore: blueScore ?? this.blueScore,
        origin: origin ?? this.origin,
        originYaw: originYaw ?? this.originYaw,
        members: members ?? this.members,
        winnerId: winnerId ?? this.winnerId,
        isQuick: isQuick ?? this.isQuick,
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'hostId': hostId,
        'mode': mode.wire,
        'state': state.wire,
        'weather': weather.wire,
        'maxPlayers': maxPlayers,
        'createdAt': createdAt,
        'matchEndsAt': matchEndsAt,
        'shrinkRadius': shrinkRadius,
        'redScore': redScore,
        'blueScore': blueScore,
        'origin': origin.toJson(),
        'originYaw': originYaw,
        'winnerId': winnerId,
        'quick': isQuick,
      };

  factory Room.fromJson(dynamic json) {
    if (json is! Map) {
      return const Room(code: '', hostId: '');
    }
    final rawMembers = json['players'];
    final members = <String, Player>{};
    if (rawMembers is Map) {
      rawMembers.forEach((key, value) {
        members[key.toString()] = Player.fromMember(key.toString(), value);
      });
    }
    return Room(
      code: (json['code'] as String?) ?? '',
      hostId: (json['hostId'] as String?) ?? '',
      mode: GameModeInfo.parse(json['mode'] as String?),
      state: RoomStateWire.parse(json['state'] as String?),
      weather: WeatherInfo.parse(json['weather'] as String?),
      maxPlayers: (json['maxPlayers'] as num?)?.toInt() ?? 12,
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      matchEndsAt: (json['matchEndsAt'] as num?)?.toInt() ?? 0,
      shrinkRadius: (json['shrinkRadius'] as num?)?.toDouble() ?? 12,
      redScore: (json['redScore'] as num?)?.toInt() ?? 0,
      blueScore: (json['blueScore'] as num?)?.toInt() ?? 0,
      origin: Vec3.from(json['origin']),
      originYaw: (json['originYaw'] as num?)?.toDouble() ?? 0,
      members: members,
      winnerId: (json['winnerId'] as String?) ?? '',
      isQuick: json['quick'] == true,
    );
  }
}

/// Kode room umum: pemain yang pencet "Gas FFA" dalam jendela 10 menit dan
/// zona waktu yang sama bakal dapat kode yang sama. Ini bukan GPS, tapi cukup
/// buat nemu temen yang lagi main barengan.
class RoomCode {
  static String generate() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = math.Random.secure();
    return List.generate(5, (_) => alphabet[random.nextInt(alphabet.length)])
        .join();
  }

  static String quickFfa({int attempt = 0}) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final now = DateTime.now();
    final bucket = now.millisecondsSinceEpoch ~/
        AppConstants.quickPlayWindow.inMilliseconds;
    final zone = now.timeZoneName
        .toUpperCase()
        .codeUnits
        .fold<int>(0, (value, unit) => (value * 31 + unit) & 0x7fffffff);
    var seed = (bucket * 2654435761 ^ zone ^ (attempt * 97)) & 0x7fffffff;
    final chars = <String>['Q'];
    for (var i = 0; i < 4; i++) {
      chars.add(alphabet[seed % alphabet.length]);
      seed ~/= alphabet.length;
    }
    return chars.join();
  }
}
