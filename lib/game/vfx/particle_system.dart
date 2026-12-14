import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

enum VfxParticleShape { circle, square, streak, droplet, feather }

class VfxParticle {
  VfxParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.size,
    required this.color,
    required this.shape,
    required this.gravity,
    required this.drag,
    required this.spin,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life;
  double size;
  Color color;
  VfxParticleShape shape;
  double gravity;
  double drag;
  double spin;
  double rotation = 0;
}

class VfxBurstConfig {
  const VfxBurstConfig({
    required this.count,
    required this.palette,
    required this.minSpeed,
    required this.maxSpeed,
    required this.minSize,
    required this.maxSize,
    required this.minLife,
    required this.maxLife,
    this.gravity = 220,
    this.drag = 0.6,
    this.shape = VfxParticleShape.circle,
    this.ring = false,
    this.ringColor = const Color(0x88FFFFFF),
    this.ringMaxRadius = 120,
    this.upwardBias = 0.35,
  });

  final int count;
  final List<Color> palette;
  final double minSpeed;
  final double maxSpeed;
  final double minSize;
  final double maxSize;
  final double minLife;
  final double maxLife;
  final double gravity;
  final double drag;
  final VfxParticleShape shape;
  final bool ring;
  final Color ringColor;
  final double ringMaxRadius;
  final double upwardBias;
}

/// Particle system runtime (bukan video, bukan sprite sheet).
class VfxBurst extends PositionComponent {
  VfxBurst({
    required Vector2 position,
    required this.config,
    this.burstScale = 1,
  }) : super(position: position, priority: 1000);

  final VfxBurstConfig config;
  final double burstScale;
  final List<VfxParticle> _particles = [];
  final math.Random _random = math.Random();
  double _age = 0;
  late double _duration;
  final Paint _paint = Paint();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _duration = config.maxLife;
    for (var i = 0; i < config.count; i++) {
      final angle = _random.nextDouble() * math.pi * 2;
      final speed = (config.minSpeed +
              _random.nextDouble() * (config.maxSpeed - config.minSpeed)) *
          burstScale;
      final life = config.minLife +
          _random.nextDouble() * (config.maxLife - config.minLife);
      _particles.add(
        VfxParticle(
          x: 0,
          y: 0,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - config.upwardBias * speed,
          life: life,
          size: (config.minSize +
                  _random.nextDouble() * (config.maxSize - config.minSize)) *
              burstScale,
          color: config.palette[_random.nextInt(config.palette.length)],
          shape: config.shape,
          gravity: config.gravity * burstScale,
          drag: config.drag,
          spin: (_random.nextDouble() - 0.5) * 12,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    var alive = false;
    for (final particle in _particles) {
      if (particle.life <= 0) continue;
      alive = true;
      particle.life -= dt;
      particle.vy += particle.gravity * dt;
      particle.vx *= 1 - particle.drag * dt;
      particle.vy *= 1 - particle.drag * dt;
      particle.x += particle.vx * dt;
      particle.y += particle.vy * dt;
      particle.rotation += particle.spin * dt;
    }
    if (!alive || _age > _duration + 0.4) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    for (final particle in _particles) {
      if (particle.life <= 0) continue;
      final alpha = (particle.life / config.maxLife).clamp(0.0, 1.0);
      _paint.color = particle.color.withValues(alpha: particle.color.a * alpha);
      final x = particle.x;
      final y = particle.y;
      switch (particle.shape) {
        case VfxParticleShape.circle:
        case VfxParticleShape.droplet:
          _paint.style = PaintingStyle.fill;
          canvas.drawCircle(Offset(x, y), particle.size * alpha, _paint);
        case VfxParticleShape.square:
          _paint.style = PaintingStyle.fill;
          canvas.drawRect(
              Rect.fromCenter(
                  center: Offset(x, y),
                  width: particle.size,
                  height: particle.size),
              _paint);
        case VfxParticleShape.streak:
          _paint.style = PaintingStyle.stroke;
          _paint.strokeWidth = (particle.size * 0.35).clamp(1, 8);
          canvas.drawLine(Offset(x, y),
              Offset(x - particle.vx * 0.035, y - particle.vy * 0.035), _paint);
        case VfxParticleShape.feather:
          _paint.style = PaintingStyle.fill;
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(particle.rotation);
          canvas.drawOval(
              Rect.fromCenter(
                  center: Offset.zero,
                  width: particle.size * 1.8,
                  height: particle.size * 0.55),
              _paint);
          canvas.restore();
      }
    }
    if (config.ring) {
      final t = (_age / (config.maxLife * 0.8)).clamp(0.0, 1.0);
      _paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = (7 * (1 - t) + 1) * burstScale
        ..color =
            config.ringColor.withValues(alpha: config.ringColor.a * (1 - t));
      canvas.drawCircle(
          Offset.zero, config.ringMaxRadius * burstScale * t, _paint);
    }
  }
}

class ScreenFlash extends PositionComponent {
  ScreenFlash(
      {required this.flashColor, required Vector2 size, this.duration = 0.22})
      : super(size: size, priority: 1200);

  final Color flashColor;
  final double duration;
  double _age = 0;
  final Paint _paint = Paint();

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    if (_age >= duration) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    _paint.color = flashColor.withValues(
        alpha: flashColor.a * (1 - _age / duration).clamp(0, 1));
    canvas.drawRect(Offset.zero & Size(size.x, size.y), _paint);
  }
}
