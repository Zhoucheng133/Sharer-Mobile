import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The same coastline at dusk (0) and with the beacon lit at night (1).
class Beacon extends CustomPainter {
  const Beacon(this.progress);

  final double progress;
  static const _lamp = Offset(248, 61);

  Color _blend(int dusk, int night) =>
      Color.lerp(Color(dusk), Color(night), progress)!;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _blend(0xff8263d9, 0xff171957),
            _blend(0xffd298da, 0xff4842ad),
            _blend(0xffffba96, 0xff8388f6),
          ],
          stops: const [0, .46, .78],
        ).createShader(bounds),
    );

    // Keep the 350 × 205 scene anchored to the lower right.
    final scale = math.min(size.width / 350, size.height / 205);
    canvas.save();
    canvas.translate(size.width - 350 * scale, size.height - 205 * scale);
    canvas.scale(scale);
    _sky(canvas);
    _beam(canvas);
    _coast(canvas);
    canvas.translate(_lamp.dx, _lamp.dy);
    _tower(canvas);
    canvas.restore();

    // Keep the heading and controls legible against both skies.
    final purple = _blend(0xff6942b8, 0xff3d318e);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          colors: [
            _blend(0xff55329c, 0xff282060),
            purple,
            purple.withValues(alpha: 0),
          ],
          stops: const [0, .45, .77],
        ).createShader(bounds),
    );
  }

  void _sky(Canvas canvas) {
    // Keep the sunset clear of the heading on narrow cards.
    final sun = Offset(196, 106 + 84 * progress);
    canvas.drawCircle(sun, 46, Paint()..color = const Color(0x20fff0bc));
    canvas.drawCircle(sun, 31, Paint()..color = const Color(0x42fff0bc));
    canvas.drawCircle(sun, 19, Paint()..color = const Color(0xffffedbf));

    final star = Paint()..color = _blend(0x30ffffff, 0xdde3f6ff);
    for (final (x, y) in const [
      (-100, 37),
      (-56, 15),
      (-31, 56),
      (12, 29),
      (90, 128),
      (74, 49),
      (102, 16),
      (155, 37),
      (177, 71),
      (211, 19),
      (221, 96),
      (289, 21),
      (302, 76),
      (332, 56),
      (277, 107),
    ]) {
      canvas.drawCircle(
        Offset(x.toDouble(), y.toDouble()),
        x.isEven ? 1.1 : 1.6,
        star,
      );
    }
    for (final (x, y) in const [
      (45.0, 24.0),
      (192.0, 43.0),
      (317.0, 32.0),
      (128.0, 78.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 5, y)
          ..quadraticBezierTo(x, y, x, y - 6)
          ..quadraticBezierTo(x, y, x + 5, y)
          ..quadraticBezierTo(x, y, x, y + 6)
          ..quadraticBezierTo(x, y, x - 5, y),
        star,
      );
    }
  }

  void _beam(Canvas canvas) {
    final light = const Interval(.2, 1).transform(progress);
    if (light == 0) return;
    canvas.save();
    canvas.translate(_lamp.dx, _lamp.dy);
    canvas.rotate(.19 - .26 * (1 - light));
    const glow = Color(0xffffed97);
    for (final length in const [-210.0, 140.0]) {
      final spread = length.abs() * .17 * light;
      final beam = Path()
        ..moveTo(0, -5)
        ..lineTo(length, -spread)
        ..lineTo(length, spread)
        ..lineTo(0, 5)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: length < 0 ? Alignment.centerRight : Alignment.centerLeft,
            end: length < 0 ? Alignment.centerLeft : Alignment.centerRight,
            colors: [
              glow.withValues(alpha: .85 * light),
              glow.withValues(alpha: 0),
            ],
          ).createShader(beam.getBounds()),
      );
    }
    canvas.restore();
    final radius = 68 * light;
    canvas.drawCircle(
      _lamp,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: .65 * light),
            glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: _lamp, radius: radius)),
    );
  }

  void _coast(Canvas canvas) {
    _polygon(canvas, _blend(0xffab7ec6, 0xff535eb9), const [
      (-260, 158),
      (-45, 127),
      (14, 141),
      (55, 119),
      (121, 139),
      (170, 115),
      (209, 129),
      (256, 107),
      (282, 119),
      (350, 88),
      (350, 161),
      (-260, 161),
    ]);
    _polygon(canvas, _blend(0xff795cae, 0xff384494), const [
      (-260, 144),
      (-72, 120),
      (45, 154),
      (98, 141),
      (150, 154),
      (205, 126),
      (246, 142),
      (350, 111),
      (350, 161),
      (-260, 161),
    ]);
    canvas.drawRect(
      const Rect.fromLTRB(-260, 158, 350, 205),
      Paint()..color = _blend(0xff604ca3, 0xff233378),
    );
    final ripple = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5
      ..color = _blend(0xffa887d7, 0xff5465bc);
    for (final (x, y, width) in const <(double, double, double)>[
      (-92, 184, 52),
      (-38, 168, 34),
      (6, 177, 25),
      (53, 194, 30),
      (52, 165, 27),
      (99, 187, 20),
      (183, 166, 15),
      (78, 181, 10),
    ]) {
      final start = Offset(x, y);
      canvas.drawLine(start, start.translate(width, 0), ripple);
    }
    ripple.color = _blend(0xffffbdac, 0xff7886e8);
    for (final (x, y, width) in const <(double, double, double)>[
      (126, 164, 51),
      (140, 171, 23),
      (131, 178, 44),
      (148, 189, 13),
    ]) {
      final start = Offset(x, y);
      canvas.drawLine(start, start.translate(width, 0), ripple);
    }
  }

  void _polygon(Canvas canvas, Color color, List<(double, double)> points) {
    final path = Path()
      ..addPolygon([for (final (x, y) in points) Offset(x, y)], true);
    canvas.drawPath(path, Paint()..color = color);
  }

  void _tower(Canvas canvas) {
    // All tower details are relative to the light at the origin.
    void rect(
      double x,
      double y,
      double w,
      double h,
      Color color, [
      double radius = 0,
    ]) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(radius),
      ),
      Paint()..color = color,
    );
    void poly(Color color, List<(double, double)> points) =>
        _polygon(canvas, color, points);

    const navy = Color(0xff142456);
    const ivory = Color(0xfff2f7ff);
    const coral = Color(0xffff806c);
    // Lantern, balcony and striped tower.
    rect(-1, -32, 2, 14, navy);
    canvas.drawCircle(const Offset(0, -32), 2.5, Paint()..color = coral);
    poly(coral, const [(-17, -10), (-5, -22), (4, -22), (17, -10)]);
    poly(const Color(0xffdc5760), const [
      (0, -22),
      (4, -22),
      (17, -10),
      (7, -10),
    ]);
    rect(-18, -11, 36, 4, navy, 2);
    rect(-13, -7, 26, 16, navy);
    rect(-10, -7, 20, 15, _blend(0xff9cb8e5, 0xffffc959));
    canvas.drawCircle(
      Offset.zero,
      6 * progress,
      Paint()..color = const Color(0xfffffbd7),
    );
    rect(-7, -7, 1.5, 16, navy);
    rect(6, -7, 1.5, 16, navy);
    rect(-21, 8, 42, 5, navy, 2);
    rect(-20, 1, 40, 1.5, navy);
    for (final x in const [-20.0, -16.0, 14.0, 18.0]) {
      rect(x, 1, 1.5, 8, navy);
    }
    poly(ivory, const [(-13, 13), (13, 13), (24, 90), (-24, 90)]);
    poly(coral, const [(-15, 30), (15, 30), (18, 47), (-18, 47)]);
    poly(coral, const [(-20, 64), (20, 64), (23, 80), (-23, 80)]);
    poly(const Color(0x3322326b), const [
      (4, 13),
      (13, 13),
      (24, 90),
      (10, 90),
    ]);
    rect(-4, 18, 5, 9, navy, 2);
    rect(-6, 51, 6, 10, navy, 2);
    rect(22, 67, 32, 22, ivory);
    poly(coral, const [(18, 69), (28, 57), (49, 57), (59, 69)]);
    rect(28, 73, 6, 9, navy);
    rect(42, 73, 6, 6, _blend(0xff142456, 0xffffbb59));
    final cliff = _blend(0xff40377d, 0xff192965);
    for (final (x, y) in const [(79.0, 26.0), (62.0, 46.0), (-33.0, 62.0)]) {
      poly(cliff, [
        (x, y),
        (x - 10, y + 27),
        (x - 6, y + 27),
        (x - 13, y + 41),
        (x + 13, y + 41),
        (x + 6, y + 27),
        (x + 10, y + 27),
      ]);
    }
    poly(cliff, const [
      (-95, 144),
      (-65, 127),
      (-47, 123),
      (-40, 102),
      (-28, 95),
      (-21, 82),
      (10, 81),
      (25, 87),
      (59, 82),
      (102, 56),
      (102, 144),
    ]);
    final edge = _blend(0xff7759ae, 0xff3759aa);
    poly(edge, const [
      (-79, 136),
      (-45, 120),
      (-31, 96),
      (-6, 88),
      (-28, 111),
      (-30, 126),
    ]);
    poly(navy, const [
      (-36, 144),
      (-16, 124),
      (12, 116),
      (34, 99),
      (56, 100),
      (102, 74),
      (102, 144),
    ]);
    poly(edge, const [(6, 138), (36, 111), (59, 111), (35, 119)]);
  }

  @override
  bool shouldRepaint(Beacon oldDelegate) => oldDelegate.progress != progress;
}
