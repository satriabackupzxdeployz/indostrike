import 'package:flutter/material.dart';

import '../../services/match_controller.dart';

class KillCamOverlay extends StatelessWidget {
  const KillCamOverlay({super.key, required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    if (!controller.showKillCam) return const SizedBox.shrink();
    final frames = controller.killCamFrames;
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: const Color(0x99000000),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                color: const Color(0xFFD62828),
                child: const Text('Tadi kena dari sini',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1)),
              ),
              const SizedBox(height: 14),
              Text(
                controller.deathMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18),
              ),
              const SizedBox(height: 12),
              Text(
                '3 detik terakhir • ${frames.length} pose keterekam',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              if (frames.isNotEmpty) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: 220,
                  child: LinearProgressIndicator(
                    value: frames.length / 30.0,
                    minHeight: 6,
                    color: const Color(0xFFFFC93C),
                    backgroundColor: Colors.white24,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class DeathOverlay extends StatelessWidget {
  const DeathOverlay({super.key, required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    if (!controller.dead || controller.showKillCam) {
      return const SizedBox.shrink();
    }
    final ready = controller.canRespawn;
    return Positioned.fill(
      child: Container(
        color: const Color(0xCC6B6B6B),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sentiment_very_dissatisfied,
                    size: 64, color: Colors.white),
                const SizedBox(height: 16),
                Text(
                  controller.deathMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: ready ? () => controller.respawn() : null,
                  child: Text(ready
                      ? 'Bangun, gas lagi!'
                      : 'Bentar, ${controller.respawnCountdown} detik lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
