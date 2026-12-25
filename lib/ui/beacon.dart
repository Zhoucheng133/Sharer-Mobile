import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Coastal scene drawn in card coordinates. The beacon lights up while serving.
class Beacon extends CustomPainter {
  const Beacon(this.lit);
  final bool lit;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: lit
              ? const [Color(0xff231c62), Color(0xff4939b0), Color(0xff937af4)]
              : const [Color(0xff302968), Color(0xff5346b6), Color(0xffa99df3)],
        ).createShader(bounds),
    );
    final scale = math.min(w / 350, h / 205);
    canvas.translate(w - 350 * scale, h - 205 * scale);
    canvas.scale(scale);
    void circle(double x, double y, double r, int c) =>
        canvas.drawCircle(Offset(x, y), r, Paint()..color = Color(c));
    void rect(
      double x,
      double y,
      double width,
      double height,
      int c, [
      double r = 0,
    ]) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        Radius.circular(r),
      ),
      Paint()..color = Color(c),
    );
    void poly(int color, List<double> points) {
      final path = Path()..moveTo(points[0], points[1]);
      for (int i = 2; i < points.length; i += 2) {
        path.lineTo(points[i], points[i + 1]);
      }
      canvas.drawPath(path..close(), Paint()..color = Color(color));
    }

    for (final (x, y) in [
      (185, 29),
      (206, 76),
      (312, 26),
      (237, 19),
      (332, 83),
      (154, 15),
      (224, 108),
      (326, 124),
      (257, 40),
      (196, 104),
      (300, 72),
      (170, 60),
    ]) {
      circle(x.toDouble(), y.toDouble(), x.isEven ? 1 : 1.45, 0x99ffffff);
    }
    for (final (x, y) in [(226.0, 46.0), (316.0, 95.0), (191.0, 91.0)]) {
      poly(0xffd2f3ff, [
        x - 4,
        y,
        x - 1,
        y - 1,
        x,
        y - 5,
        x + 1,
        y - 1,
        x + 4,
        y,
        x + 1,
        y + 1,
        x,
        y + 5,
        x - 1,
        y + 1,
      ]);
    }
    circle(271, 61, 66, 0x0dffffff);
    circle(271, 61, 45, 0x10ffffff);
    circle(271, 61, 25, 0x18ffffff);
    if (lit) {
      final beam = Path()
        ..moveTo(271, 56)
        ..lineTo(128, 6)
        ..lineTo(128, 77)
        ..lineTo(271, 65)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00ffe697), Color(0xccfff1ad)],
          ).createShader(beam.getBounds()),
      );
      poly(0x55fff2a9, [272, 57, 350, 40, 350, 83, 272, 64]);
    }
    poly(0xff6387d4, [
      52,
      166,
      148,
      140,
      171,
      144,
      208,
      123,
      234,
      132,
      272,
      120,
      350,
      105,
      350,
      180,
      52,
      180,
    ]);
    poly(0xff476bc0, [
      110,
      163,
      169,
      158,
      214,
      137,
      246,
      142,
      350,
      111,
      350,
      175,
      110,
      175,
    ]);
    rect(-1000, 158, 1350, 48, 0xff24448e);
    for (final (x, y, l) in [
      (34, 187, 36),
      (88, 192, 16),
      (191, 166, 35),
      (154, 180, 40),
      (204, 187, 25),
      (136, 194, 59),
      (222, 173, 10),
      (79, 174, 22),
      (9, 198, 23),
    ]) {
      rect(x.toDouble(), y.toDouble(), l.toDouble(), 2, 0x884e7fda, 1);
    }
    const navy = 0xff122653;
    const ivory = 0xfff2f7ff;
    const coral = 0xffff886e;
    // Lantern, balcony and striped tower.
    rect(270, 29, 2, 14, navy);
    circle(271, 29, 2.5, 0xffffcb74);
    poly(coral, [254, 51, 266, 39, 275, 39, 288, 51]);
    poly(0xffdc5760, [271, 39, 275, 39, 288, 51, 278, 51]);
    rect(253, 50, 36, 4, navy, 2);
    rect(258, 54, 26, 16, navy);
    rect(261, 54, 20, 15, lit ? 0xffffd567 : 0xffa5cdf8);
    if (lit) circle(271, 61, 6, 0xfffff9d6);
    rect(264, 54, 1.5, 16, navy);
    rect(277, 54, 1.5, 16, navy);
    rect(250, 69, 42, 5, navy, 2);
    rect(251, 62, 40, 1.5, navy);
    for (final x in [251, 255, 285, 289]) {
      rect(x.toDouble(), 62, 1.5, 8, navy);
    }
    poly(ivory, [258, 74, 284, 74, 295, 151, 247, 151]);
    poly(coral, [256, 91, 286, 91, 289, 108, 253, 108]);
    poly(coral, [251, 125, 291, 125, 294, 141, 248, 141]);
    poly(0x3322326b, [275, 74, 284, 74, 295, 151, 281, 151]);
    rect(267, 79, 5, 9, navy, 2);
    rect(265, 112, 6, 10, navy, 2);
    rect(293, 128, 32, 22, ivory);
    poly(coral, [289, 130, 299, 118, 320, 118, 330, 130]);
    rect(299, 134, 6, 9, navy);
    rect(313, 134, 6, 6, lit ? 0xffffbb59 : navy);
    for (final (x, y) in [(338.0, 92.0), (324.0, 109.0), (238.0, 121.0)]) {
      poly(0xff183973, [
        x,
        y,
        x - 10,
        y + 27,
        x - 6,
        y + 27,
        x - 13,
        y + 41,
        x + 13,
        y + 41,
        x + 6,
        y + 27,
        x + 10,
        y + 27,
      ]);
    }
    poly(0xff172f6e, [
      176,
      205,
      206,
      188,
      224,
      184,
      231,
      163,
      243,
      156,
      250,
      143,
      281,
      142,
      296,
      148,
      330,
      143,
      350,
      127,
      350,
      205,
    ]);
    poly(0xff3759aa, [
      192,
      197,
      226,
      181,
      240,
      157,
      265,
      149,
      243,
      172,
      241,
      187,
    ]);
    poly(navy, [
      235,
      205,
      255,
      185,
      283,
      177,
      305,
      160,
      327,
      161,
      350,
      148,
      350,
      205,
    ]);
    poly(0xff3451a1, [277, 199, 307, 172, 330, 172, 306, 180]);
  }

  @override
  bool shouldRepaint(Beacon oldDelegate) => oldDelegate.lit != lit;
}
