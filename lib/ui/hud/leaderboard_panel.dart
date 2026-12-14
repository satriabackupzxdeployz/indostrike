import 'package:flutter/material.dart';

import '../../models/leaderboard_entry.dart';

class LeaderboardPanel extends StatelessWidget {
  const LeaderboardPanel(
      {super.key,
      required this.entries,
      required this.localPlayerId,
      this.redScore = 0,
      this.blueScore = 0,
      this.teamMode = false});

  final List<LeaderboardEntry> entries;
  final String localPlayerId;
  final int redScore;
  final int blueScore;
  final bool teamMode;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xE61C1B1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFC93C), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: const [
              Icon(Icons.emoji_events, color: Color(0xFFFFC93C), size: 20),
              SizedBox(width: 8),
              Text('Siapa paling rajin',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14)),
            ],
          ),
          if (teamMode) ...[
            const SizedBox(height: 6),
            Text('MERAH $redScore  •  $blueScore BIRU',
                style: const TextStyle(
                    color: Color(0xFFFFC93C),
                    fontWeight: FontWeight.w900,
                    fontSize: 12)),
          ],
          const SizedBox(height: 8),
          const Row(
            children: [
              SizedBox(width: 26, child: Text('#', style: _header)),
              Expanded(child: Text('NAMA', style: _header)),
              SizedBox(width: 32, child: Text('K', style: _header)),
              SizedBox(width: 32, child: Text('D', style: _header)),
              SizedBox(width: 42, child: Text('KEN/TUM', style: _header)),
            ],
          ),
          const Divider(color: Colors.white24, height: 12),
          for (final entry in entries.take(12))
            Container(
              color: entry.playerId == localPlayerId
                  ? const Color(0x33D62828)
                  : null,
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(
                      width: 26, child: Text('${entry.rank}', style: _row)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.name,
                            overflow: TextOverflow.ellipsis, style: _row),
                        if (entry.title.isNotEmpty)
                          Text(entry.title,
                              style: const TextStyle(
                                  color: Color(0xFFFFC93C),
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                  SizedBox(
                      width: 32, child: Text('${entry.kills}', style: _row)),
                  SizedBox(
                      width: 32, child: Text('${entry.deaths}', style: _row)),
                  SizedBox(
                      width: 42,
                      child: Text(entry.kd.toStringAsFixed(1), style: _row)),
                ],
              ),
            ),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Belum ada yang kena. Sabar.', style: _row),
            ),
        ],
      ),
    );
  }

  static const TextStyle _header = TextStyle(
      color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900);
  static const TextStyle _row =
      TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800);
}
