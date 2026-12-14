import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/service_locator.dart';
import 'widgets/paper.dart';
import 'widgets/red_white_button.dart';

/// Mode latihan lokal: tetap ada yang bisa dilempar walau Firebase/AR lagi rewel.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final math.Random _random = math.Random();
  int _score = 0;
  Offset _target = const Offset(0.52, 0.42);
  Offset? _throwTo;
  bool _flying = false;
  String _message = '';
  Timer? _clearTimer;

  @override
  void dispose() {
    _clearTimer?.cancel();
    super.dispose();
  }

  void _throwAt(TapDownDetails details, Size size) {
    final point = details.localPosition;
    final targetPoint =
        Offset(_target.dx * size.width, _target.dy * size.height);
    final hit = (point - targetPoint).distance < 48;
    setState(() {
      _throwTo = point;
      _flying = true;
      _message = '';
    });
    unawaited(sl<AudioService>().play('sendal_throw'));

    Timer(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      setState(() {
        _flying = false;
        if (hit) {
          _score++;
          _message = 'PLAK!';
          _target = Offset(0.2 + _random.nextDouble() * 0.6,
              0.2 + _random.nextDouble() * 0.5);
        } else {
          _message = 'Wusss... meleset';
        }
      });
      unawaited(sl<AudioService>().play(hit ? 'sendal_hit_plak' : 'ui_klik'));
      _clearTimer?.cancel();
      _clearTimer = Timer(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _message = '');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Column(
            children: [
              const FlagHeader(
                title: 'Latihan lempar',
                subtitle:
                    'Nggak usah nunggu temen. Targetnya kadang pindah sendiri.',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: PaperCard(
                  rotation: 0.012,
                  color: const Color(0xFFFFF3CF),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Kena target',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            Text(
                              '$_score kali',
                              style: const TextStyle(
                                  fontSize: 26, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                      const InkSticker(label: 'OFFLINE', color: AppTheme.abu),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: HandNote(
                    text:
                        'Tap di mana aja buat lempar sendal. Ini cuma pemanasan, nggak nyimpen skor ke mana-mana.'),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size =
                          Size(constraints.maxWidth, constraints.maxHeight);
                      return GestureDetector(
                        onTapDown: (details) => _throwAt(details, size),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _PracticePainter(
                                  target: _target,
                                  throwTo: _throwTo,
                                  flying: _flying,
                                ),
                              ),
                            ),
                            Center(
                              child: AnimatedOpacity(
                                opacity: _message.isEmpty ? 0 : 1,
                                duration: const Duration(milliseconds: 140),
                                child: Transform.rotate(
                                  angle: -0.08,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 18, vertical: 8),
                                    color: AppTheme.kuning,
                                    child: Text(
                                      _message,
                                      style: const TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.hitam,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: RedWhiteButton(
                  label: 'Balik ke menu',
                  icon: Icons.arrow_back,
                  secondary: true,
                  onPressed: () => unawaited(
                    Navigator.of(context).pushReplacementNamed('/menu'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PracticePainter extends CustomPainter {
  const _PracticePainter({
    required this.target,
    required this.throwTo,
    required this.flying,
  });

  final Offset target;
  final Offset? throwTo;
  final bool flying;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(target.dx * size.width, target.dy * size.height);
    final rings = <double>[48, 32, 16];
    final colors = <Color>[AppTheme.merah, AppTheme.putih, AppTheme.merah];
    for (var i = 0; i < rings.length; i++) {
      canvas.drawCircle(
        center,
        rings[i],
        Paint()
          ..color = colors[i]
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        center,
        rings[i],
        Paint()
          ..color = AppTheme.hitam
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
    canvas.drawCircle(center, 5, Paint()..color = AppTheme.kuning);

    final ground = Paint()
      ..color = AppTheme.hitam.withValues(alpha: 0.25)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(0, size.height - 18),
        Offset(size.width, size.height - 18), ground);

    final point = throwTo;
    if (point != null) {
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(flying ? -0.55 : 0.25);
      final slipper = Paint()..color = AppTheme.hitam;
      final body = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-24, -10, 48, 20),
        const Radius.circular(9),
      );
      canvas.drawRRect(body, slipper);
      final strap = Paint()
        ..color = AppTheme.putih
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-10, -7), const Offset(2, 7), strap);
      canvas.drawLine(const Offset(10, -7), const Offset(-2, 7), strap);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PracticePainter oldDelegate) =>
      oldDelegate.target != target ||
      oldDelegate.throwTo != throwTo ||
      oldDelegate.flying != flying;
}
