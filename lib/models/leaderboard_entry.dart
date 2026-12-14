class LeaderboardEntry {
  const LeaderboardEntry({
    required this.playerId,
    required this.name,
    required this.kills,
    required this.deaths,
    this.team = 'netral',
    this.rank = 0,
  });

  final String playerId;
  final String name;
  final int kills;
  final int deaths;
  final String team;
  final int rank;

  double get kd => deaths == 0 ? kills.toDouble() : kills / deaths;

  String get title => switch (rank) {
        1 => 'RAJA SENDAL',
        2 => 'TUKANG GALON',
        _ => '',
      };

  LeaderboardEntry withRank(int value) => LeaderboardEntry(
        playerId: playerId,
        name: name,
        kills: kills,
        deaths: deaths,
        team: team,
        rank: value,
      );

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'name': name,
        'kill': kills,
        'death': deaths,
        'team': team,
      };

  factory LeaderboardEntry.fromJson(dynamic json) {
    if (json is! Map) {
      return const LeaderboardEntry(
          playerId: '', name: 'Pemain', kills: 0, deaths: 0);
    }
    return LeaderboardEntry(
      playerId: (json['playerId'] as String?) ?? '',
      name: (json['name'] as String?) ?? (json['nama'] as String?) ?? 'Pemain',
      kills: (json['kill'] as num?)?.toInt() ??
          (json['kills'] as num?)?.toInt() ??
          0,
      deaths: (json['death'] as num?)?.toInt() ??
          (json['deaths'] as num?)?.toInt() ??
          0,
      team: (json['team'] as String?) ?? 'netral',
    );
  }
}
