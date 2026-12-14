import 'package:flutter/material.dart';

import '../../services/match_controller.dart';

class CalibrationOverlay extends StatelessWidget {
  const CalibrationOverlay({super.key, required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.calibrationDone) return const SizedBox.shrink();
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapDown: (details) {
          final box = context.findRenderObject() as RenderBox?;
          final size = box?.size ?? MediaQuery.of(context).size;
          controller.calibrate(details.localPosition.dx / size.width,
              details.localPosition.dy / size.height);
        },
        child: Container(
          color: const Color(0x66000000),
          alignment: Alignment.center,
          child: Container(
            margin: const EdgeInsets.all(30),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                color: const Color(0xE6D62828),
                borderRadius: BorderRadius.circular(16)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.my_location, color: Colors.white, size: 42),
                const SizedBox(height: 10),
                const Text('Tunjuk titik yang sama',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(
                  'Arahkan HP ke lantai, terus tap titik yang SAMA kayak temen '
                  '(ujung garis lapangan, misalnya). Biar galonnya nggak nyasar. '
                  'Tracking: ${controller.frame.tracking}, ${controller.frame.planes} bidang ketemu.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                    '${controller.fps} fps • ${controller.isArMode ? "ARCore" : "Fallback"}',
                    style: const TextStyle(
                        color: Color(0xFFFFFFB0),
                        fontSize: 11,
                        fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
