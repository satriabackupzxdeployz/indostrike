import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Lapangan sekolah 3D prosedural: dipakai HANYA kalau ARCore tidak tersedia.
class FallbackWorldView extends StatelessWidget {
  const FallbackWorldView(
      {super.key, required this.parallax, this.weather = 0});

  final Offset parallax;
  final int weather;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SchoolYardPainter(parallax: parallax, weather: weather),
      size: Size.infinite,
      isComplex: true,
      willChange: true,
    );
  }
}

class _SchoolYardPainter extends CustomPainter {
  const _SchoolYardPainter({required this.parallax, required this.weather});

  final Offset parallax;
  final int weather;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizon = h * 0.48 + parallax.dy * 8;

    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: weather == 2
            ? const [Color(0xFFFFF0B3), Color(0xFFFFD37A), Color(0xFFFFF8E1)]
            : weather == 1
                ? const [
                    Color(0xFF607D8B),
                    Color(0xFF90A4AE),
                    Color(0xFFB0BEC5)
                  ]
                : const [
                    Color(0xFF81D4FA),
                    Color(0xFFB3E5FC),
                    Color(0xFFE1F5FE)
                  ],
      ).createShader(Offset.zero & Size(w, horizon));
    canvas.drawRect(Offset.zero & Size(w, horizon), sky);

    final ground = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF8D9E78), Color(0xFF5E7045), Color(0xFF3E4B2E)],
      ).createShader(Offset(0, horizon) & Size(w, h - horizon));
    canvas.drawRect(Offset(0, horizon) & Size(w, h - horizon), ground);

    _drawBuilding(canvas, w, horizon, parallax.dx);
    _drawGrid(canvas, w, h, horizon, parallax.dx);
    _drawPillars(canvas, w, h, horizon, parallax.dx);
    _drawTrees(canvas, w, horizon, parallax.dx);

    if (weather == 1) _drawRain(canvas, w, h);
    if (weather == 2) {
      canvas.drawRect(
          Offset.zero & size, Paint()..color = const Color(0x22FFEB3B));
    }
  }

  void _drawBuilding(Canvas canvas, double w, double horizon, double px) {
    final left = w * 0.08 - px * 18;
    final right = w * 0.92 - px * 18;
    final top = horizon - w * 0.42;
    final body = Paint()..color = const Color(0xFFF5EFE0);
    canvas.drawRect(Rect.fromLTRB(left, top, right, horizon), body);
    final roof = Paint()..color = const Color(0xFFB3261E);
    final path = Path()
      ..moveTo(left - 18, top)
      ..lineTo(w / 2 - px * 18, top - w * 0.16)
      ..lineTo(right + 18, top)
      ..close();
    canvas.drawPath(path, roof);
    final window = Paint()..color = const Color(0xFF4FC3F7);
    for (var i = 0; i < 6; i++) {
      final column = left + 22 + i * (right - left - 44) / 6;
      canvas.drawRect(
          Rect.fromLTWH(column, top + 32, (right - left - 44) / 9, w * 0.11),
          window);
      canvas.drawRect(
          Rect.fromLTWH(
              column, top + 32 + w * 0.15, (right - left - 44) / 9, w * 0.11),
          window);
    }
    canvas.drawRect(
      Rect.fromLTWH(
          w / 2 - w * 0.07 - px * 18, horizon - w * 0.24, w * 0.14, w * 0.24),
      Paint()..color = const Color(0xFF6D4C41),
    );
  }

  void _drawGrid(Canvas canvas, double w, double h, double horizon, double px) {
    final paint = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 1.4;
    final vanishing = Offset(w / 2 - px * 10, horizon);
    for (var i = -8; i <= 8; i++) {
      final x = w / 2 + i * w * 0.16 - px * 10;
      canvas.drawLine(vanishing, Offset(x, h), paint);
    }
    for (var i = 1; i <= 12; i++) {
      final t = i / 12;
      final y = horizon + (h - horizon) * t * t;
      paint.strokeWidth = 0.6 + t * 1.8;
      canvas.drawLine(Offset(0, y), Offset(w, y), paint);
    }
    final circle = Paint()
      ..color = const Color(0x88FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w / 2, horizon + (h - horizon) * 0.52),
          width: w * 0.7,
          height: w * 0.22),
      circle,
    );
  }

  void _drawPillars(
      Canvas canvas, double w, double h, double horizon, double px) {
    final paint = Paint()..color = const Color(0xFFD7CCC8);
    final shade = Paint()..color = const Color(0xFF9E9E9E);
    for (final baseX in [0.12, 0.86]) {
      final x = w * baseX - px * 32;
      final width = w * 0.09;
      final top = horizon - h * 0.08;
      final bottom = horizon + h * 0.42;
      canvas.drawRect(Rect.fromLTWH(x, top, width, bottom - top), paint);
      canvas.drawRect(
          Rect.fromLTWH(x + width * 0.72, top, width * 0.28, bottom - top),
          shade);
    }
  }

  void _drawTrees(Canvas canvas, double w, double horizon, double px) {
    final trunk = Paint()..color = const Color(0xFF5D4037);
    final leaves = Paint()..color = const Color(0xFF2E7D32);
    for (final baseX in [0.02, 0.97]) {
      final x = w * baseX - px * 24;
      canvas.drawRect(
          Rect.fromLTWH(x, horizon - w * 0.24, w * 0.035, w * 0.3), trunk);
      canvas.drawCircle(
          Offset(x + w * 0.018, horizon - w * 0.28), w * 0.11, leaves);
      canvas.drawCircle(
          Offset(x - w * 0.05, horizon - w * 0.22), w * 0.075, leaves);
      canvas.drawCircle(
          Offset(x + w * 0.09, horizon - w * 0.22), w * 0.075, leaves);
    }
  }

  void _drawRain(Canvas canvas, double w, double h) {
    final paint = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1.4;
    final random = math.Random(42);
    for (var i = 0; i < 130; i++) {
      final x = random.nextDouble() * w;
      final y = random.nextDouble() * h;
      canvas.drawLine(Offset(x, y), Offset(x - 5, y + 22), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SchoolYardPainter oldDelegate) =>
      oldDelegate.parallax != parallax || oldDelegate.weather != weather;
}
