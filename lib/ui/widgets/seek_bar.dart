import 'dart:math';
import 'package:flutter/material.dart';
import '../../state/settings_controller.dart';

/// Слайдер перемотки в 5 стилях: обычный, тонкий, плавный, волновой, волнистый.
class SeekBar extends StatefulWidget {
  const SeekBar({
    super.key,
    required this.progress,
    required this.style,
    this.onChanged,
    this.onChangeEnd,
    this.seed = 1,
    this.animate = false,
    this.height = 44,
  });

  final double progress; // 0..1
  final SliderStyle style;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final int seed;
  final bool animate; // анимация волны (только squiggly)
  final double height;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  double _last = 0;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant SeekBar old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = widget.animate && widget.style == SliderStyle.squiggly;
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      double f(Offset o) => (o.dx / w).clamp(0.0, 1.0);
      final interactive = widget.onChanged != null;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: interactive ? (d) { _last = f(d.localPosition); widget.onChanged!(_last); } : null,
        onTapUp: interactive ? (_) => widget.onChangeEnd?.call(_last) : null,
        onHorizontalDragUpdate: interactive ? (d) { _last = f(d.localPosition); widget.onChanged!(_last); } : null,
        onHorizontalDragEnd: interactive ? (_) => widget.onChangeEnd?.call(_last) : null,
        child: SizedBox(
          height: widget.height,
          width: w,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(
              painter: _Painter(widget.style, widget.progress, cs.primary,
                  cs.onSurface.withAlpha(46), _c.value * 2 * pi, widget.seed),
            ),
          ),
        ),
      );
    });
  }
}

class _Painter extends CustomPainter {
  _Painter(this.style, this.progress, this.active, this.inactive, this.phase, this.seed);
  final SliderStyle style;
  final double progress;
  final Color active, inactive;
  final double phase;
  final int seed;

  double _r(int k) {
    final v = sin((seed * 131 + k) * 12.9898) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, cy = s.height / 2;
    final p = progress.clamp(0.0, 1.0);
    final x = p * w;
    final a = Paint()..color = active;
    final i = Paint()..color = inactive;
    RRect bar(double x0, double x1, double h) =>
        RRect.fromLTRBR(x0, cy - h / 2, max(x1, x0 + h), cy + h / 2, Radius.circular(h / 2));

    switch (style) {
      case SliderStyle.normal:
        c.drawRRect(bar(0, w, 6), i);
        if (x > 0) c.drawRRect(bar(0, x, 6), a);
        break;
      case SliderStyle.thin:
        c.drawRRect(bar(0, w, 3), i);
        if (x > 0) c.drawRRect(bar(0, x, 3), a);
        c.drawCircle(Offset(x, cy), 9, a);
        break;
      case SliderStyle.smooth:
        const gap = 8.0;
        if (x - gap > 0) c.drawRRect(bar(0, x - gap, 8), a);
        if (x + gap < w) c.drawRRect(bar(x + gap, w, 8), i);
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, cy), width: 5, height: 30), const Radius.circular(3)),
            a);
        break;
      case SliderStyle.wave:
        final n = max(8, (w / 8).floor());
        final step = w / n, bw = step * 0.55;
        for (var k = 0; k < n; k++) {
          final h = (0.25 + 0.75 * _r(k)) * s.height * 0.85;
          final cx = step * (k + 0.5);
          c.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(center: Offset(cx, cy), width: bw, height: h), Radius.circular(bw / 2)),
              (k + 0.5) / n <= p ? a : i);
        }
        break;
      case SliderStyle.squiggly:
        if (x < w) c.drawRRect(bar(x, w, 4), i);
        if (x > 0) {
          final path = Path();
          const amp = 5.0, wl = 30.0;
          for (double dx = 0; dx <= x; dx += 1.5) {
            final k = min(1.0, dx / 14) * min(1.0, (x - dx) / 6 + 0.35).clamp(0.35, 1.0);
            final y = cy + amp * k * sin(dx / wl * 2 * pi - phase);
            dx == 0 ? path.moveTo(dx, y) : path.lineTo(dx, y);
          }
          c.drawPath(
              path,
              Paint()
                ..color = active
                ..style = PaintingStyle.stroke
                ..strokeWidth = 5
                ..strokeCap = StrokeCap.round);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _Painter o) => true;
}
