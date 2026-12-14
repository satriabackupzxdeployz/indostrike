import 'vec3.dart';

enum Team { merah, biru, netral }

extension TeamWire on Team {
  String get wire => switch (this) {
        Team.merah => 'merah',
        Team.biru => 'biru',
        Team.netral => 'netral',
      };

  static Team parse(String? value) => switch (value) {
        'merah' => Team.merah,
        'biru' => Team.biru,
        _ => Team.netral,
      };
}

class Player {
  const Player({
    required this.id,
    required this.nama,
    this.avatarColor = 'D62828',
    this.clan = '',
    this.skinId = 'default',
    this.hp = 100,
    this.kills = 0,
    this.deaths = 0,
    this.koin = 0,
    this.team = Team.netral,
    this.ready = false,
    this.isHost = false,
    this.alive = true,
    this.position = Vec3.zero,
    this.yaw = 0,
    this.lastSeen = 0,
  });

  final String id;
  final String nama;
  final String avatarColor;
  final String clan;
  final String skinId;
  final int hp;
  final int kills;
  final int deaths;
  final int koin;
  final Team team;
  final bool ready;
  final bool isHost;
  final bool alive;
  final Vec3 position;
  final double yaw;
  final int lastSeen;

  bool get isAlive => hp > 0 && alive;
  double get kd => deaths == 0 ? kills.toDouble() : kills / deaths;

  Player copyWith({
    String? nama,
    String? avatarColor,
    String? clan,
    String? skinId,
    int? hp,
    int? kills,
    int? deaths,
    int? koin,
    Team? team,
    bool? ready,
    bool? isHost,
    bool? alive,
    Vec3? position,
    double? yaw,
    int? lastSeen,
  }) =>
      Player(
        id: id,
        nama: nama ?? this.nama,
        avatarColor: avatarColor ?? this.avatarColor,
        clan: clan ?? this.clan,
        skinId: skinId ?? this.skinId,
        hp: hp ?? this.hp,
        kills: kills ?? this.kills,
        deaths: deaths ?? this.deaths,
        koin: koin ?? this.koin,
        team: team ?? this.team,
        ready: ready ?? this.ready,
        isHost: isHost ?? this.isHost,
        alive: alive ?? this.alive,
        position: position ?? this.position,
        yaw: yaw ?? this.yaw,
        lastSeen: lastSeen ?? this.lastSeen,
      );

  /// Profil global di path pemain/{playerId}. Ini sumber nama, HP, kill, death, koin.
  Map<String, dynamic> toProfileJson() => {
        'nama': nama,
        'avatarColor': avatarColor,
        'clan': clan,
        'skinId': skinId,
        'hp': hp,
        'kill': kills,
        'death': deaths,
        'koin': koin,
        'lastSeen': lastSeen,
      };

  /// Keanggotaan room, sengaja kecil supaya sinkronisasi 12 pemain tetap ringan.
  Map<String, dynamic> toMemberJson() => {
        'nama': nama,
        'avatarColor': avatarColor,
        'clan': clan,
        'team': team.wire,
        'ready': ready,
        'isHost': isHost,
        'hp': hp,
        'x': position.x,
        'y': position.y,
        'z': position.z,
        'yaw': yaw,
        'lastSeen': lastSeen,
      };

  static Player fromProfile(String id, dynamic json) {
    if (json is! Map) return Player(id: id, nama: 'Pemain');
    return Player(
      id: id,
      nama: (json['nama'] as String?) ?? 'Pemain',
      avatarColor: (json['avatarColor'] as String?) ?? 'D62828',
      clan: (json['clan'] as String?) ?? '',
      skinId: (json['skinId'] as String?) ?? 'default',
      hp: (json['hp'] as num?)?.toInt() ?? 100,
      kills: (json['kill'] as num?)?.toInt() ?? 0,
      deaths: (json['death'] as num?)?.toInt() ?? 0,
      koin: (json['koin'] as num?)?.toInt() ?? 0,
      lastSeen: (json['lastSeen'] as num?)?.toInt() ?? 0,
    );
  }

  static Player fromMember(String id, dynamic json) {
    if (json is! Map) return Player(id: id, nama: 'Pemain');
    return Player(
      id: id,
      nama: (json['nama'] as String?) ?? 'Pemain',
      avatarColor: (json['avatarColor'] as String?) ?? 'D62828',
      clan: (json['clan'] as String?) ?? '',
      team: TeamWire.parse(json['team'] as String?),
      ready: json['ready'] == true,
      isHost: json['isHost'] == true,
      hp: (json['hp'] as num?)?.toInt() ?? 100,
      position: Vec3(
        (json['x'] as num?)?.toDouble() ?? 0,
        (json['y'] as num?)?.toDouble() ?? 0,
        (json['z'] as num?)?.toDouble() ?? 0,
      ),
      yaw: (json['yaw'] as num?)?.toDouble() ?? 0,
      lastSeen: (json['lastSeen'] as num?)?.toInt() ?? 0,
    );
  }
}
