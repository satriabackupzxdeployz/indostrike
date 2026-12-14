import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

Color hpColor(int hp) {
  if (hp >= 70) return AppTheme.hijau;
  if (hp >= 30) return AppTheme.kuning;
  return AppTheme.merah;
}

class HealthBar extends StatelessWidget {
  const HealthBar(
      {super.key,
      required this.hp,
      this.width = 120,
      this.height = 10,
      this.blink = true});

  final int hp;
  final double width;
  final double height;
  final bool blink;

  @override
  Widget build(BuildContext context) {
    final critical = hp > 0 && hp < 30;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(height),
              border: Border.all(color: Colors.white70, width: 0.8),
            ),
          ),
          AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 260),
            alignment: Alignment.centerLeft,
            widthFactor: (hp / 100).clamp(0, 1).toDouble(),
            child: critical && blink
                ? _Blink(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: hpColor(hp),
                            borderRadius: BorderRadius.circular(height))))
                : DecoratedBox(
                    decoration: BoxDecoration(
                        color: hpColor(hp),
                        borderRadius: BorderRadius.circular(height))),
          ),
        ],
      ),
    );
  }
}

class _Blink extends StatefulWidget {
  const _Blink({required this.child});
  final Widget child;

  @override
  State<_Blink> createState() => _BlinkState();
}

class _BlinkState extends State<_Blink> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _controller, child: widget.child);
}

class OwnHpPanel extends StatelessWidget {
  const OwnHpPanel(
      {super.key,
      required this.hp,
      required this.name,
      required this.ultimate});

  final int hp;
  final String name;
  final double ultimate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 190,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: const Color(0x99000000),
          borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13)),
          const SizedBox(height: 6),
          Row(
            children: [
              HealthBar(hp: hp, width: 120, height: 11),
              const SizedBox(width: 8),
              Text('$hp',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15)),
            ],
          ),
          const SizedBox(height: 8),
          const Text('ULTI EMAK',
              style: TextStyle(
                  color: Color(0xFFFFC93C),
                  fontSize: 10,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
                value: ultimate,
                minHeight: 7,
                backgroundColor: Colors.white24,
                color: AppTheme.kuning),
          ),
        ],
      ),
    );
  }
}
