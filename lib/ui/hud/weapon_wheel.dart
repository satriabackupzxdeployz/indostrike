import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../services/match_controller.dart';

class WeaponWheel extends StatelessWidget {
  const WeaponWheel({super.key, required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final weapons = controller.inventory;
    return SizedBox(
      height: 68,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: weapons.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final weapon = weapons[index];
          final selected = weapon.id == controller.currentWeapon.id;
          final tick = controller.cooldownOf(weapon);
          final locked = !controller.canFire(weapon);
          return GestureDetector(
            onTap: () => controller.switchWeapon(weapon.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 82,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFD62828)
                    : const Color(0xCC000000),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: selected ? Colors.white : Colors.white38, width: 2),
              ),
              child: Stack(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        weapon.isSecret ? Icons.star : Icons.sports_handball,
                        color: weapon.isSecret
                            ? const Color(0xFFFFD54F)
                            : Colors.white,
                        size: 20,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.weaponLabel(weapon.id),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (locked)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(8)),
                        alignment: Alignment.center,
                        child: Text(
                          '${tick.remainingSeconds.toStringAsFixed(1)}s',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
