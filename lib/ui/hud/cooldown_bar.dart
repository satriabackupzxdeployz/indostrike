import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/weapon.dart';
import '../../services/cooldown_service.dart';

class CooldownBar extends StatelessWidget {
  const CooldownBar(
      {super.key,
      required this.weapon,
      required this.tick,
      required this.locked});

  final Weapon weapon;
  final CooldownTick tick;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final remaining = tick.remainingSeconds;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: const Color(0xB3000000),
          borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(locked ? Icons.lock : Icons.bolt,
              color: locked ? Colors.grey : AppTheme.kuning, size: 18),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(weapon.name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12)),
              const SizedBox(height: 4),
              SizedBox(
                width: 140,
                child: LinearProgressIndicator(
                  value: locked ? tick.progress : 1,
                  minHeight: 7,
                  backgroundColor: Colors.white24,
                  color: locked ? Colors.grey : AppTheme.hijau,
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            child: Text(
              locked ? '${remaining.toStringAsFixed(1)}s' : 'SIAP',
              style: TextStyle(
                color: locked ? Colors.white70 : AppTheme.hijau,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
