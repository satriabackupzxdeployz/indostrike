import 'leaderboard_entry.dart';

class MatchResult {
  const MatchResult({
    required this.modeWire,
    required this.ranked,
    required this.winnerName,
    required this.coinsEarned,
    required this.finishedAt,
  });

  final String modeWire;
  final List<LeaderboardEntry> ranked;
  final String winnerName;
  final int coinsEarned;
  final DateTime finishedAt;
}
