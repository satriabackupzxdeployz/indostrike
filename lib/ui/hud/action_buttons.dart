import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../services/match_controller.dart';

class ThrowButton extends StatelessWidget {
  const ThrowButton({super.key, required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final locked = !controller.canFire(controller.currentWeapon);
    return GestureDetector(
      onTap: locked ? null : () => controller.throwWeapon(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 92,
        height: 92,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: locked ? Colors.grey : AppTheme.merah,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [
            BoxShadow(
                color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 4))
          ],
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(locked ? Icons.lock : Icons.sports_handball,
                color: Colors.white, size: 30),
            Text(
              locked ? 'TUNGGU' : 'LEMPAR',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class HudIconButton extends StatelessWidget {
  const HudIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.onLongPressStart,
    this.onLongPressEnd,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final VoidCallback? onLongPressStart;
  final VoidCallback? onLongPressEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPressStart:
          onLongPressStart == null ? null : (_) => onLongPressStart!(),
      onLongPressEnd: onLongPressEnd == null ? null : (_) => onLongPressEnd!(),
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: active ? AppTheme.merah : const Color(0xCC000000),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white38),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 21),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

class UltimateButton extends StatelessWidget {
  const UltimateButton({super.key, required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final ready = controller.ultimateReady;
    return GestureDetector(
      onTap: ready ? () => controller.activateUltimate() : null,
      child: Container(
        width: 96,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: ready ? const Color(0xFFFFC93C) : const Color(0x99000000),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: ready ? Colors.white : Colors.white24, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ULTI EMAK',
              style: TextStyle(
                color: ready ? AppTheme.hitam : Colors.white54,
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: controller.ultimateProgress,
                minHeight: 6,
                backgroundColor: Colors.white24,
                color: AppTheme.merah,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BigBanner extends StatelessWidget {
  const BigBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Center(
      child: IgnorePointer(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFFFC93C),
            fontSize: 42,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                  color: Color(0xFF9B111E),
                  blurRadius: 0,
                  offset: Offset(3, 3)),
              Shadow(color: Colors.black, blurRadius: 12)
            ],
          ),
        ),
      ),
    );
  }
}

class ToastBanner extends StatelessWidget {
  const ToastBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Positioned(
      bottom: 250,
      left: 20,
      right: 20,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
              color: const Color(0xE61C1B1A),
              borderRadius: BorderRadius.circular(12)),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13)),
        ),
      ),
    );
  }
}
