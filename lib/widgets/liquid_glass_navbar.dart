import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../theme/neyhra_theme.dart';

class LiquidTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const LiquidTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

/// 1:1 Native Flutter + GLSL Fragment Shader port of navbar-liquid-glass.zip.
/// Uses ui.ImageFilter.shader(shaders/liquid_glass.frag) on Impeller for live
/// SDF capsule refraction + RGB chromatic dispersion on hold & drag, with
/// automatic graceful fallback on non-Impeller renderers.
class LiquidGlassNavbar extends StatefulWidget {
  final int currentIndex;
  final List<LiquidTabItem> items;
  final ValueChanged<int> onChanged;

  const LiquidGlassNavbar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onChanged,
  });

  @override
  State<LiquidGlassNavbar> createState() => _LiquidGlassNavbarState();
}

class _LiquidGlassNavbarState extends State<LiquidGlassNavbar>
    with SingleTickerProviderStateMixin {
  static const double _dockH = 86.0;
  static const double _pad = 6.0;
  static const double _refr = 38.0;

  ui.FragmentProgram? _program;
  ui.FragmentShader? _barShader;
  ui.FragmentShader? _indShader;

  late final Ticker _ticker;

  // Exact physics variables from navbar-liquid-glass/script.js
  double _press = 0.0;
  double _pressT = 0.0;
  double _disp = 0.0;
  double _speed = 0.0;

  bool _dragging = false;
  bool _follow = false;
  bool _hidden = false;
  double _dockW = 340.0;
  double _cx = 0.0;
  double _startX = 0.0;
  double _startY = 0.0;
  double _lastX = 0.0;
  int _lastMs = 0;
  int _highlightIdx = 0;

  @override
  void initState() {
    super.initState();
    _highlightIdx = widget.currentIndex;
    _ticker = createTicker(_onTick);
    _loadShader();
  }

  Future<void> _loadShader() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    try {
      final prog = await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
      if (!mounted) return;
      setState(() {
        _program = prog;
        _barShader = prog.fragmentShader();
        _indShader = prog.fragmentShader();
      });
    } catch (_) {
      // Fallback gracefully to standard blur if shader fails to load
    }
  }

  @override
  void didUpdateWidget(covariant LiquidGlassNavbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_dragging) {
      _highlightIdx = widget.currentIndex;
      _cx = _center(widget.currentIndex);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _barShader?.dispose();
    _indShader?.dispose();
    super.dispose();
  }

  double _slot() => (_dockW - 2 * _pad) / widget.items.length;
  double _center(int i) => _pad + _slot() * (i + 0.5);
  double _clampC(double x) => x.clamp(_center(0), _center(widget.items.length - 1));
  int _nearest(double x) {
    final raw = ((x - _pad) / _slot() - 0.5).round();
    return raw.clamp(0, widget.items.length - 1);
  }

  void _kick() {
    if (!_ticker.isActive) _ticker.start();
  }

  void _onTick(Duration _) {
    _speed *= 0.9;
    final dT = _pressT > 0.5 ? (0.5 + 0.5 * math.min(1.0, _speed)) : 0.0;
    _press += (_pressT - _press) * 0.2;
    _disp += (dT - _disp) * 0.16;

    if ((_pressT - _press).abs() <= 0.003 &&
        (dT - _disp).abs() <= 0.003 &&
        _speed <= 0.01) {
      _press = _pressT;
      _disp = dT;
      _speed = 0.0;
      _ticker.stop();
    }
    if (mounted) setState(() {});
  }

  void _onPointerDown(PointerDownEvent e) {
    final x = e.localPosition.dx;
    _dragging = true;
    _follow = false;
    _startX = _lastX = x;
    _startY = e.localPosition.dy;
    _lastMs = DateTime.now().millisecondsSinceEpoch;
    _pressT = 1.0;
    _cx = _clampC(x);
    final idx = _nearest(_cx);
    if (idx != _highlightIdx) {
      HapticFeedback.selectionClick();
      _highlightIdx = idx;
    } else {
      HapticFeedback.lightImpact();
    }
    _kick();
    setState(() {});
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_dragging) return;
    final x = e.localPosition.dx;
    final y = e.localPosition.dy;

    // Swipe down to hide dock
    if (y - _startY > 44 && (x - _startX).abs() < 36) {
      _dragging = false;
      _pressT = 0.0;
      _follow = false;
      _hidden = true;
      HapticFeedback.mediumImpact();
      _kick();
      setState(() {});
      return;
    }

    if (!_follow && (x - _startX).abs() > 3) {
      _follow = true;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final dt = math.max(1, now - _lastMs);
    _speed = math.max(_speed, math.min(1.0, (x - _lastX).abs() / dt / 1.1));
    _lastX = x;
    _lastMs = now;
    _cx = _clampC(x);
    final idx = _nearest(_cx);
    if (idx != _highlightIdx) {
      HapticFeedback.selectionClick();
      _highlightIdx = idx;
    }
    _kick();
    setState(() {});
  }

  void _onPointerUp() {
    if (!_dragging) return;
    _dragging = false;
    _pressT = 0.0;
    _follow = false;
    final idx = _nearest(_cx);
    _highlightIdx = idx;
    _cx = _center(idx);
    widget.onChanged(idx);
    _kick();
    setState(() {});
  }

  ui.ImageFilter _buildGlassFilter({
    required bool isInd,
    required double width,
    required double height,
    required double dpr,
  }) {
    final shader = isInd ? _indShader : _barShader;
    if (shader != null && _program != null && ui.ImageFilter.isShaderFilterSupported) {
      final half = math.min(width, height) * 0.5;
      final bw = math.min(half * 0.95, 58.0);
      final rf = isInd ? (0.5 + 0.5 * _press) : 0.8;
      final m = math.min(_refr * rf, bw * 0.8);
      final s = 2.0 * m;
      final k = isInd ? (0.24 * _disp) : 0.0;

      shader.setFloat(0, width * dpr);
      shader.setFloat(1, height * dpr);
      shader.setFloat(2, s);
      shader.setFloat(3, k);
      shader.setFloat(4, dpr);
      return ui.ImageFilter.shader(shader, filterQuality: FilterQuality.medium);
    }
    return ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14);
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    final mq = MediaQuery.of(context);
    final dpr = mq.devicePixelRatio;
    final bottomInset = math.max(20.0, mq.padding.bottom + 8.0);

    // Auto-hide when keyboard is open
    if (mq.viewInsets.bottom > 100) {
      return const SizedBox.shrink();
    }

    if (_hidden) {
      return Positioned(
        left: 0,
        right: 0,
        bottom: bottomInset,
        child: Center(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _hidden = false);
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(
                    color: c.isDark
                        ? Colors.white.withOpacity(0.10)
                        : Colors.white.withOpacity(0.65),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: c.isDark
                          ? Colors.white.withOpacity(0.20)
                          : Colors.black.withOpacity(0.14),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.keyboard_arrow_up_rounded, size: 18, color: c.ink),
                      const SizedBox(width: 4),
                      Text(
                        'Menu',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final screenW = mq.size.width;
    final targetW = math.min(380.0, screenW - 48.0);
    if ((targetW - _dockW).abs() > 0.5) {
      _dockW = targetW;
      if (!_dragging) _cx = _center(_highlightIdx);
    }
    if (_cx == 0.0) _cx = _center(_highlightIdx);

    // Exact indicator geometry from script.js:
    // w = pressT ? slot + 46 : slot - 4
    // h = pressT ? H + 30 : H - 12
    final isPressed = _pressT > 0.5;
    final indW = isPressed ? _slot() + 46.0 : _slot() - 4.0;
    final indH = isPressed ? _dockH + 30.0 : _dockH - 12.0;
    final indLeft = _cx - indW / 2.0;
    final indTop = (_dockH - indH) / 2.0;

    final navFill = c.isDark
        ? Colors.white.withOpacity(0.04)
        : Colors.white.withOpacity(0.20);
    final indFill = isPressed
        ? (c.isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.10))
        : (c.isDark ? Colors.white.withOpacity(0.14) : Colors.white.withOpacity(0.45));
    final ringColor = c.isDark
        ? Colors.white.withOpacity(0.16)
        : Colors.black.withOpacity(0.14);
    final shadowColor = c.isDark
        ? Colors.black.withOpacity(0.65)
        : const Color(0xFF141414).withOpacity(0.28);

    return Positioned(
      left: 0,
      right: 0,
      bottom: bottomInset,
      child: Center(
        child: SizedBox(
          width: _dockW,
          height: _dockH,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: (_) => _onPointerUp(),
            onPointerCancel: (_) => _onPointerUp(),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Main Glass Bar (.gnav)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: 36,
                          spreadRadius: -14,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: _buildGlassFilter(
                          isInd: false,
                          width: _dockW,
                          height: _dockH,
                          dpr: dpr,
                        ),
                        child: CustomPaint(
                          painter: _GlassRimPainter(
                            fillColor: navFill,
                            ringColor: ringColor,
                            isPressed: false,
                            disp: 0.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. Sliding Liquid Lens Indicator (.ind) — expands beyond dock on hold!
                AnimatedPositioned(
                  duration: _follow
                      ? Duration.zero
                      : const Duration(milliseconds: 480),
                  curve: NeyhraMotion.spring,
                  left: indLeft,
                  top: indTop,
                  width: indW,
                  height: indH,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: isPressed ? 44 : 26,
                          spreadRadius: -14,
                          offset: Offset(0, isPressed ? 22 : 12),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: _buildGlassFilter(
                          isInd: true,
                          width: indW,
                          height: indH,
                          dpr: dpr,
                        ),
                        child: CustomPaint(
                          painter: _GlassRimPainter(
                            fillColor: indFill,
                            ringColor: ringColor,
                            isPressed: isPressed,
                            disp: _disp,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. Tabs (.tabs)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _pad),
                    child: Row(
                      children: List.generate(widget.items.length, (i) {
                        final item = widget.items[i];
                        final on = i == _highlightIdx;
                        return Expanded(
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 220),
                            opacity: on ? 1.0 : 0.62,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  on ? item.activeIcon : item.icon,
                                  size: 24,
                                  color: c.ink,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    height: 1.0,
                                    color: c.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders the 135° specular glass border (`.glass::before`), radial top-left
/// inner highlight (`.ind::after`), and subtle prismatic edge rim when pressed.
class _GlassRimPainter extends CustomPainter {
  final Color fillColor;
  final Color ringColor;
  final bool isPressed;
  final double disp;

  const _GlassRimPainter({
    required this.fillColor,
    required this.ringColor,
    required this.isPressed,
    required this.disp,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(size.height / 2));

    // Base glass fill
    canvas.drawRRect(rrect, Paint()..color = fillColor);

    // Inner top-left radial gloss (matches .ind::after)
    final glossAlpha = isPressed ? 0.42 : 0.18;
    final glossPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.44, -0.84),
        radius: 1.15,
        colors: [
          Colors.white.withOpacity(glossAlpha),
          Colors.transparent,
        ],
        stops: const [0.0, 0.58],
      ).createShader(rect);
    canvas.drawRRect(rrect, glossPaint);

    // 135° Specular Rim (.glass::before)
    final rimRect = rect.deflate(0.75);
    final rimRRect = RRect.fromRectAndRadius(rimRect, Radius.circular(rimRect.height / 2));
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.92),
          Colors.white.withOpacity(0.06),
          Colors.white.withOpacity(0.06),
          Colors.white.withOpacity(0.68),
        ],
        stops: const [0.0, 0.32, 0.66, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rimRRect, rimPaint);

    // Subtle hairline outer ring
    canvas.drawRRect(
      rrect.deflate(0.25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = ringColor,
    );

    // Extra subtle RGB prismatic rim glint while held/dragged (reinforces shader on dark bg)
    if (disp > 0.02) {
      final a = (0.38 * disp).clamp(0.0, 0.45);
      final rgbPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = SweepGradient(
          colors: [
            const Color(0xFFFF3B6B).withOpacity(a),
            const Color(0xFF34FF9A).withOpacity(a * 0.75),
            const Color(0xFF00C8FF).withOpacity(a),
            const Color(0xFFFF3B6B).withOpacity(a),
          ],
        ).createShader(rect);
      canvas.drawRRect(rimRRect.deflate(0.8), rgbPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter old) =>
      old.fillColor != fillColor ||
      old.ringColor != ringColor ||
      old.isPressed != isPressed ||
      (old.disp - disp).abs() > 0.005;
}
