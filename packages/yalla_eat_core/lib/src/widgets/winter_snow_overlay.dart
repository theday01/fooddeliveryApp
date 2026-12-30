import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lightweight, non-blocking Winter snowfall & subtle frost shimmer overlay.
/// Uses a single AnimationController and IgnorePointer so taps/scrolls stay 100% responsive.
class WinterSnowOverlay extends StatefulWidget {
  const WinterSnowOverlay({
    super.key,
    required this.child,
    this.flakeCount = 34,
    this.enabled = true,
  });

  final Widget child;
  final int flakeCount;
  final bool enabled;

  /// Automatically active during winter months (December, January, February).
  static bool get isWinterSeason {
    final m = DateTime.now().month;
    return m == 12 || m == 1 || m == 2;
  }

  @override
  State<WinterSnowOverlay> createState() => _WinterSnowOverlayState();
}

class _WinterSnowOverlayState extends State<WinterSnowOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_SnowFlake> _flakes;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(2026);
    _flakes = List.generate(widget.flakeCount, (_) {
      return _SnowFlake(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.4 + rng.nextDouble() * 2.8,
        speed: 0.045 + rng.nextDouble() * 0.075,
        drift: 0.008 + rng.nextDouble() * 0.018,
        phase: rng.nextDouble() * math.pi * 2,
        opacity: 0.25 + rng.nextDouble() * 0.45,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, __) => CustomPaint(
                painter: _SnowPainter(
                  flakes: _flakes,
                  progress: _controller.value,
                  isDark: isDark,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SnowFlake {
  const _SnowFlake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.drift,
    required this.phase,
    required this.opacity,
  });

  final double x;
  final double y;
  final double radius;
  final double speed;
  final double drift;
  final double phase;
  final double opacity;
}

class _SnowPainter extends CustomPainter {
  _SnowPainter({
    required this.flakes,
    required this.progress,
    required this.isDark,
  });

  final List<_SnowFlake> flakes;
  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    // Soft frost top rim glow
    final topFrost = Rect.fromLTWH(0, 0, size.width, 46);
    final frostPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          (isDark ? const Color(0xFFBAE6FD) : const Color(0xFF93C5FD))
              .withAlpha(isDark ? 28 : 26),
          Colors.transparent,
        ],
      ).createShader(topFrost);
    canvas.drawRect(topFrost, frostPaint);

    final baseColor = isDark ? const Color(0xFFE0F2FE) : const Color(0xFFFFFFFF);
    final rimColor = isDark ? const Color(0xFF7DD3FC) : const Color(0xFF60A5FA);

    for (final f in flakes) {
      final dy = ((f.y + progress * (f.speed * 18)) % 1.0) * size.height;
      final dx = ((f.x + math.sin(t + f.phase) * f.drift) % 1.0) * size.width;
      final center = Offset(dx, dy);

      final paint = Paint()
        ..color = baseColor.withAlpha((f.opacity * 255).round())
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, f.radius, paint);

      if (f.radius > 2.8) {
        final halo = Paint()
          ..color = rimColor.withAlpha(((f.opacity * 0.35) * 255).round())
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8;
        canvas.drawCircle(center, f.radius + 1.1, halo);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}
