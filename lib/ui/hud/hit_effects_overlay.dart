import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../services/match_controller.dart';

/// 6 efek kena hit sekaligus di HP korban: vignette, splatter, shake, haptic, panah, SFX.
class HitEffectsOverlay extends StatelessWidget {
  const HitEffectsOverlay(
      {super.key, required this.controller, required this.child});

  final MatchController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shake = controller.shake;
    final random = math.Random(
        controller.hp * 31 + DateTime.now().millisecondsSinceEpoch ~/ 60);
    final shakeOffset = Offset(
      (random.nextDouble() - 0.5) * shake,
      (random.nextDouble() - 0.5) * shake,
    );
    Widget content = Transform.translate(offset: shakeOffset, child: child);
    if (controller.grayscale) {
      content = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: content,
      );
    }
    if (controller.lowHp) {
      content = Stack(
        children: [
          content,
          Positioned.fill(
            child: IgnorePointer(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 0.6, sigmaY: 0.6),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      );
    }
    return Stack(
      children: [
        Positioned.fill(child: content),
        if (controller.vignette > 0.01)
          Positioned.fill(
            child: IgnorePointer(
              child:
                  CustomPaint(painter: _VignettePainter(controller.vignette)),
            ),
          ),
        if (controller.splatterVisible)
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.85,
                child: Image.asset(
                  controller.waterSplatter
                      ? 'assets/images/splatter_water.png'
                      : 'assets/images/splatter_blood.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        if (controller.hitDirectionVisible)
          Center(
            child: IgnorePointer(
              child: Transform.rotate(
                angle: controller.hitDirectionDegrees * math.pi / 180,
                child: const Icon(Icons.arrow_drop_up,
                    color: Color(0xE6FF1744), size: 78),
              ),
            ),
          ),
        if (controller.lastHit != null && controller.splatterVisible)
          Center(
            child: IgnorePointer(
              child: Text(
                '-${controller.lastHit!.damage}',
                style: const TextStyle(
                  color: Color(0xFFFF1744),
                  fontSize: 46,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _VignettePainter extends CustomPainter {
  const _VignettePainter(this.intensity);
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradient = RadialGradient(
      center: Alignment.center,
      radius: 0.82,
      colors: [
        Colors.transparent,
        Colors.transparent,
        Color.fromRGBO(190, 0, 0, intensity * 0.85),
      ],
      stops: const [0.0, 0.45, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  @override
  bool shouldRepaint(covariant _VignettePainter old) =>
      old.intensity != intensity;
}
