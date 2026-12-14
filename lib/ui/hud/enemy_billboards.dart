import 'package:flutter/material.dart';

import '../../game/ar/ar_world.dart';
import 'hp_bar.dart';

/// Nama + HP bar menempel di atas kepala musuh, mengecil saat jauh.
class EnemyBillboards extends StatelessWidget {
  const EnemyBillboards(
      {super.key, required this.billboards, required this.size});

  final List<EnemyBillboard> billboards;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          for (final billboard in billboards)
            if (billboard.screen != null)
              Positioned(
                left: billboard.screen!.dx - 65 * billboard.scale,
                top: billboard.screen!.dy - 40 * billboard.scale,
                child: Transform.scale(
                  scale: billboard.scale,
                  child: _Billboard(billboard: billboard),
                ),
              ),
        ],
      ),
    );
  }
}

class _Billboard extends StatelessWidget {
  const _Billboard({required this.billboard});
  final EnemyBillboard billboard;

  @override
  Widget build(BuildContext context) {
    final player = billboard.player;
    return SizedBox(
      width: 130,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: const Color(0xB3000000),
                borderRadius: BorderRadius.circular(8)),
            child: Text(
              player.nama,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13),
            ),
          ),
          const SizedBox(height: 3),
          HealthBar(hp: player.hp, width: 120, height: 9),
          const SizedBox(height: 2),
          Text('${billboard.distance.toStringAsFixed(1)} m',
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
