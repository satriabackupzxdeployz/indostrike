import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Kertas folio bergaris + bintik tinta. Sengaja nggak mulus biar nggak kaya template.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _PaperPainter(),
      child: child,
    );
  }
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppTheme.putih);
    final line = Paint()
      ..color = const Color(0x10313A35)
      ..strokeWidth = 1;
    for (double y = 18; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    final margin = Paint()
      ..color = const Color(0x18D62828)
      ..strokeWidth = 2;
    canvas.drawLine(const Offset(38, 0), Offset(38, size.height), margin);

    final dot = Paint()..color = const Color(0x12000000);
    for (var i = 1; i <= 42; i++) {
      final x = _frac(math.sin(i * 91.7) * 10000) * size.width;
      final y = _frac(math.sin(i * 37.3) * 10000) * size.height;
      canvas.drawCircle(Offset(x, y), i.isEven ? 1.4 : 0.9, dot);
    }
  }

  static double _frac(double value) => value - value.floor();

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kartu kertas dengan pinggiran tinta dan lakban kuning. Rotasinya kecil-kecil aja.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.rotation = 0,
    this.tape = false,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color color;
  final double rotation;
  final bool tape;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: AppTheme.hitam, width: 1.5),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x24000000),
                    blurRadius: 0,
                    offset: Offset(3, 3)),
              ],
            ),
            child: child,
          ),
          if (tape) const Positioned(top: -11, left: 28, child: TapeStrip()),
        ],
      ),
    );
  }
}

class TapeStrip extends StatelessWidget {
  const TapeStrip({super.key, this.width = 74, this.angle = -0.08});

  final double width;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: width,
        height: 21,
        decoration: BoxDecoration(
          color: const Color(0xAAFFD54F),
          border: Border.all(color: const Color(0x55A67C00), width: 1),
        ),
      ),
    );
  }
}

/// Judul dengan coretan highlighter, bukan sekadar bold semua.
class MarkerTitle extends StatelessWidget {
  const MarkerTitle({
    super.key,
    required this.text,
    this.fontSize = 22,
    this.color = AppTheme.hitam,
    this.highlight = AppTheme.kuning,
  });

  final String text;
  final double fontSize;
  final Color color;
  final Color highlight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: -0.4,
            height: 1.05,
          ),
        ),
        Positioned(
          left: 0,
          right: 10,
          bottom: -5,
          child: SizedBox(
            height: 9,
            child: CustomPaint(painter: _MarkerPainter(highlight)),
          ),
        ),
      ],
    );
  }
}

class _MarkerPainter extends CustomPainter {
  const _MarkerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.72)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(2, size.height - 2), Offset(size.width - 6, 2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class InkSticker extends StatelessWidget {
  const InkSticker({
    super.key,
    required this.label,
    this.color = AppTheme.kuning,
    this.angle = -0.09,
  });

  final String label;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: AppTheme.hitam, width: 1.6),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
            color: AppTheme.hitam,
          ),
        ),
      ),
    );
  }
}

class HandNote extends StatelessWidget {
  const HandNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF4A4742),
        fontStyle: FontStyle.italic,
        height: 1.35,
      ),
    );
  }
}
