import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'paper.dart';

/// Tombol stiker: kotak, pinggiran tinta, bukan pill mengkilap.
class RedWhiteButton extends StatelessWidget {
  const RedWhiteButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.secondary = false,
    this.compact = false,
    this.caption,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;
  final bool compact;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled
        ? (secondary ? AppTheme.hitam : Colors.white)
        : const Color(0xFF6E6A65);
    final background = enabled
        ? (secondary ? AppTheme.putih : AppTheme.merah)
        : const Color(0xFFD9D5CE);
    return SizedBox(
      width: compact ? null : double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: enabled ? AppTheme.hitam : const Color(0xFF8A857E),
            width: 2,
          ),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                      color: AppTheme.hitam,
                      blurRadius: 0,
                      offset: Offset(3, 3))
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: 16, vertical: compact ? 11 : 15),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, color: foreground, size: 20),
                        const SizedBox(width: 9),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: compact ? 14 : 17,
                            fontWeight: FontWeight.w900,
                            color: foreground,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (caption != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      caption!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: foreground.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kepala halaman model poster tempel, bukan gradient rounded generik.
class FlagHeader extends StatelessWidget {
  const FlagHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _PosterHeaderPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 46, 20, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.rotate(
                  angle: -0.05,
                  child: Container(
                    width: 38,
                    height: 24,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.hitam, width: 1.5),
                    ),
                    child: Column(
                      children: const [
                        Expanded(child: ColoredBox(color: AppTheme.merah)),
                        Expanded(child: ColoredBox(color: AppTheme.putih)),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                const InkSticker(label: 'MAIN BARENG', angle: 0.08),
              ],
            ),
            const SizedBox(height: 16),
            MarkerTitle(
              text: title,
              fontSize: 30,
              color: Colors.white,
              highlight: AppTheme.kuning,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 12),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFFFFE9E2),
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PosterHeaderPainter extends CustomPainter {
  const _PosterHeaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppTheme.merahTua,
    );

    final brush = Paint()..color = AppTheme.merah.withValues(alpha: 0.72);
    final sweep = Path()
      ..moveTo(size.width * 0.42, 0)
      ..quadraticBezierTo(
          size.width * 0.72, size.height * 0.18, size.width, size.height * 0.06)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(sweep, brush);

    final stripe = Paint()..color = AppTheme.putih;
    final bottom = size.height - 13;
    final wave = Path()
      ..moveTo(0, bottom + 3)
      ..quadraticBezierTo(
          size.width * 0.25, bottom - 5, size.width * 0.5, bottom + 2)
      ..quadraticBezierTo(size.width * 0.78, bottom + 8, size.width, bottom - 1)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wave, stripe);

    final ink = Paint()
      ..color = AppTheme.hitam.withValues(alpha: 0.55)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, bottom + 3), Offset(size.width, bottom - 1), ink);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
