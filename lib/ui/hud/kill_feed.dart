import 'package:flutter/material.dart';

import '../../models/kill_feed_entry.dart';

class KillFeed extends StatelessWidget {
  const KillFeed({super.key, required this.entries});

  final List<KillFeedEntry> entries;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final entry in entries.take(5))
            Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: entry.isKill
                    ? const Color(0xCCD62828)
                    : const Color(0xB3000000),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                entry.text,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }
}
