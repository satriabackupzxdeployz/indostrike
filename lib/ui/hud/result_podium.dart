import 'package:flutter/material.dart';

import '../../services/match_controller.dart';

class ResultPodium extends StatelessWidget {
  const ResultPodium({super.key, required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final result = controller.result;
    if (result == null || !controller.showResult) {
      return const SizedBox.shrink();
    }
    final top = result.ranked.take(3).toList();
    return Positioned.fill(
      child: Container(
        color: const Color(0xF21C1B1A),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              const Text('Beres, main lagi?',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(
                  '${result.winnerName} juara • 🪙 +${result.coinsEarned} koin',
                  style: const TextStyle(
                      color: Color(0xFFFFC93C),
                      fontSize: 15,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (top.length > 1)
                    _Podium(
                        place: 2,
                        name: top[1].name,
                        height: 90,
                        color: const Color(0xFFB0BEC5)),
                  if (top.isNotEmpty)
                    _Podium(
                        place: 1,
                        name: top[0].name,
                        height: 140,
                        color: const Color(0xFFFFC93C)),
                  if (top.length > 2)
                    _Podium(
                        place: 3,
                        name: top[2].name,
                        height: 66,
                        color: const Color(0xFFBCAAA4)),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  itemCount: result.ranked.length,
                  itemBuilder: (context, index) {
                    final entry = result.ranked[index];
                    return ListTile(
                      leading: CircleAvatar(
                          backgroundColor: const Color(0xFFD62828),
                          child: Text('${index + 1}')),
                      title: Text(entry.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900)),
                      subtitle: entry.title.isEmpty
                          ? null
                          : Text(entry.title,
                              style: const TextStyle(
                                  color: Color(0xFFFFC93C), fontSize: 11)),
                      trailing: Text(
                          '${entry.kills} kena / ${entry.deaths} tumbang',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: FilledButton(
                  onPressed: () async {
                    await controller.leaveRoom();
                    if (!context.mounted) return;
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/menu', (route) => false);
                  },
                  child: const Text('Balik ke menu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium(
      {required this.place,
      required this.name,
      required this.height,
      required this.color});
  final int place;
  final String name;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13)),
          const SizedBox(height: 6),
          Container(
            height: height,
            decoration: BoxDecoration(
                color: color,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(10))),
            alignment: Alignment.center,
            child: Text('$place',
                style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1C1B1A))),
          ),
        ],
      ),
    );
  }
}
