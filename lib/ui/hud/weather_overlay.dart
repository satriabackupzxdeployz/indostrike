import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/room.dart';

class WeatherOverlay extends StatelessWidget {
  const WeatherOverlay({super.key, required this.weather});

  final Weather weather;

  @override
  Widget build(BuildContext context) {
    if (weather == Weather.cerah) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: _WeatherPainter(weather)),
      ),
    );
  }
}

class _WeatherPainter extends CustomPainter {
  const _WeatherPainter(this.weather);
  final Weather weather;

  @override
  void paint(Canvas canvas, Size size) {
    if (weather == Weather.hujan) {
      final paint = Paint()
        ..color = const Color(0x55FFFFFF)
        ..strokeWidth = 1.4;
      final random = math.Random(19);
      for (var i = 0; i < 160; i++) {
        final x = random.nextDouble() * size.width;
        final y = random.nextDouble() * size.height;
        canvas.drawLine(Offset(x, y), Offset(x - 6, y + 24), paint);
      }
      canvas.drawRect(
          Offset.zero & size, Paint()..color = const Color(0x22000000));
    } else if (weather == Weather.panas) {
      final rect = Offset.zero & size;
      final gradient = RadialGradient(
        center: const Alignment(0.8, -0.8),
        radius: 1.2,
        colors: [
          const Color(0x66FFF59D),
          const Color(0x22FFC93C),
          Colors.transparent
        ],
        stops: const [0.0, 0.35, 1.0],
      );
      canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherPainter old) => old.weather != weather;
}
