import 'package:flutter/material.dart';

class Crosshair extends StatelessWidget {
  const Crosshair({super.key, required this.aiming, required this.canFire});

  final bool aiming;
  final bool canFire;

  @override
  Widget build(BuildContext context) {
    final color = canFire ? Colors.white : const Color(0xFFFFCDD2);
    final size = aiming ? 20.0 : 28.0;
    return IgnorePointer(
      child: Center(
        child: SizedBox(
          width: size + 20,
          height: size + 20,
          child: CustomPaint(
              painter: _CrosshairPainter(color: color, gap: size / 2)),
        ),
      ),
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter({required this.color, required this.gap});
  final Color color;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(center.dx - gap - 10, center.dy),
        Offset(center.dx - gap, center.dy), paint);
    canvas.drawLine(Offset(center.dx + gap, center.dy),
        Offset(center.dx + gap + 10, center.dy), paint);
    canvas.drawLine(Offset(center.dx, center.dy - gap - 10),
        Offset(center.dx, center.dy - gap), paint);
    canvas.drawLine(Offset(center.dx, center.dy + gap),
        Offset(center.dx, center.dy + gap + 10), paint);
    canvas.drawCircle(center, 2, paint..color = const Color(0xFFD62828));
  }

  @override
  bool shouldRepaint(covariant _CrosshairPainter old) =>
      old.gap != gap || old.color != color;
}
