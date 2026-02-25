import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Particle effect widget for beautiful animated backgrounds
class ParticleEffect extends StatefulWidget {
  final int particleCount;
  final Color particleColor;
  final double minSize;
  final double maxSize;
  final Duration duration;

  const ParticleEffect({
    super.key,
    this.particleCount = 50,
    this.particleColor = Colors.white,
    this.minSize = 2,
    this.maxSize = 6,
    this.duration = const Duration(seconds: 20),
  });

  @override
  State<ParticleEffect> createState() => _ParticleEffectState();
}

class _ParticleEffectState extends State<ParticleEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();

    _particles = List.generate(
      widget.particleCount,
      (index) => Particle(
        color: widget.particleColor,
        minSize: widget.minSize,
        maxSize: widget.maxSize,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: ParticlePainter(
            particles: _particles,
            animationValue: _controller.value,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class Particle {
  final Color color;
  final double x;
  final double y;
  final double size;
  final double speedX;
  final double speedY;
  final double opacity;

  Particle({
    required Color color,
    required double minSize,
    required double maxSize,
  }) : x = math.Random().nextDouble(),
       y = math.Random().nextDouble(),
       size = minSize + math.Random().nextDouble() * (maxSize - minSize),
       speedX = (math.Random().nextDouble() - 0.5) * 0.02,
       speedY = (math.Random().nextDouble() - 0.5) * 0.02,
       opacity = 0.3 + math.Random().nextDouble() * 0.4,
       color = color;
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double animationValue;

  ParticlePainter({required this.particles, required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    for (var particle in particles) {
      final paint = Paint()
        ..color = particle.color.withOpacity(particle.opacity)
        ..style = PaintingStyle.fill;

      // Calculate particle position with wrapping
      var x = (particle.x + particle.speedX * animationValue) % 1.0;
      var y = (particle.y + particle.speedY * animationValue) % 1.0;

      // Add subtle pulsing effect
      final pulse = 0.8 + 0.2 * math.sin(animationValue * 2 * math.pi);
      final currentSize = particle.size * pulse;

      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        currentSize,
        paint,
      );

      // Add glow effect
      final glowPaint = Paint()
        ..color = particle.color.withOpacity(particle.opacity * 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        currentSize * 1.5,
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(ParticlePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}

/// Animated gradient mesh background
class AnimatedGradientMesh extends StatefulWidget {
  final List<Color> colors;
  final Duration duration;

  const AnimatedGradientMesh({
    super.key,
    required this.colors,
    this.duration = const Duration(seconds: 10),
  });

  @override
  State<AnimatedGradientMesh> createState() => _AnimatedGradientMeshState();
}

class _AnimatedGradientMeshState extends State<AnimatedGradientMesh>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: GradientMeshPainter(
            colors: widget.colors,
            animationValue: _controller.value,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class GradientMeshPainter extends CustomPainter {
  final List<Color> colors;
  final double animationValue;

  GradientMeshPainter({required this.colors, required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Create multiple overlapping gradients for mesh effect
    final gradients = [
      // Top-left to center
      RadialGradient(
        center: Alignment(
          -1.0 + animationValue * 0.5,
          -1.0 + animationValue * 0.3,
        ),
        radius: 1.5,
        colors: [colors[0].withOpacity(0.3), Colors.transparent],
      ),
      // Top-right to center
      RadialGradient(
        center: Alignment(
          1.0 - animationValue * 0.5,
          -1.0 + animationValue * 0.4,
        ),
        radius: 1.5,
        colors: [colors[1].withOpacity(0.3), Colors.transparent],
      ),
      // Bottom-left to center
      RadialGradient(
        center: Alignment(
          -1.0 + animationValue * 0.3,
          1.0 - animationValue * 0.5,
        ),
        radius: 1.5,
        colors: [
          colors[2 % colors.length].withOpacity(0.3),
          Colors.transparent,
        ],
      ),
      // Bottom-right to center
      RadialGradient(
        center: Alignment(
          1.0 - animationValue * 0.4,
          1.0 - animationValue * 0.3,
        ),
        radius: 1.5,
        colors: [
          colors[3 % colors.length].withOpacity(0.3),
          Colors.transparent,
        ],
      ),
    ];

    for (var gradient in gradients) {
      final paint = Paint()..shader = gradient.createShader(rect);
      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(GradientMeshPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
