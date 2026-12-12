import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/neyhra_theme.dart';

class DotGridBackground extends StatefulWidget {
  final Widget child;
  const DotGridBackground({super.key, required this.child});

  @override
  State<DotGridBackground> createState() => _DotGridBackgroundState();
}

class _DotGridBackgroundState extends State<DotGridBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => CustomPaint(
                painter: _DotGridPainter(
                  phase: _ctrl.value,
                  ink: c.ink,
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _DotGridPainter extends CustomPainter {
  final double phase;
  final Color ink;
  const _DotGridPainter({required this.phase, required this.ink});

  @override
  void paint(Canvas canvas, Size size) {
    const step = 28.0;
    final sweepX = size.width * (0.5 + 0.42 * math.sin(phase * 2 * math.pi));
    final sweepY = size.height * (0.28 + 0.22 * math.cos(phase * 2 * math.pi));
    final paint = Paint()..style = PaintingStyle.fill;

    for (double y = 14; y < size.height; y += step) {
      for (double x = 14; x < size.width; x += step) {
        final dx = x - sweepX;
        final dy = y - sweepY;
        final dist = math.sqrt(dx * dx + dy * dy);
        final glow = (1.0 - (dist / 220.0)).clamp(0.0, 1.0);
        final alpha = 0.045 + glow * glow * 0.14;
        paint.color = ink.withOpacity(alpha);
        canvas.drawCircle(Offset(x, y), 1.15 + glow * 0.65, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter old) =>
      old.phase != phase || old.ink != ink;
}
