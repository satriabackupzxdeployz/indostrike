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
        GameMode.ffa => 'Free For All',
        GameMode.battleRoyale => 'Battle Royale Sarung',
        GameMode.captureGalon => 'Capture The Galon',
        GameMode.teamDeathmatch => 'Team Deathmatch',
      };

  String get description => switch (this) {
        GameMode.ffa => 'Semua lawan semua. Kill terbanyak menang.',
        GameMode.battleRoyale => '10-12 pemain, arena mengecil. Terakhir bertahan menang.',
        GameMode.captureGalon => 'Merah vs Biru. Culik galon musuh, bawa ke base.',
        GameMode.teamDeathmatch => '2 tim, 5 menit, kill terbanyak menang.',
      };

  bool get isTeamBased => this == GameMode.captureGalon || this == GameMode.teamDeathmatch;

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
        Weather.hujan => 'Hujan (galon licin)',
        Weather.panas => 'Panas terik (silau)',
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

  int get playerCount => members.length;
  bool get isFull => members.length >= maxPlayers;
  bool get isPlaying => state == RoomState.main;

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
    );
  }
}
