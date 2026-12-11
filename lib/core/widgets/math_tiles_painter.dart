import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Qora hero foni uchun minimalistik bezak: chetlarda bir nechta xira,
/// biroz qiyshaygan to'rtburchak plitkalar, har birida bitta matematik belgi.
/// Joylashuv hero o'lchamiga nisbatan beriladi va o'rtadagi kontentga
/// (avatar, ism) tegmaydi.
class MathTilesPainter extends CustomPainter {
  const MathTilesPainter();

  // (markaz x, markaz y — 0..1), o'lcham (px), burilish (gradus), belgi
  static const List<(double, double, double, double, String)> _tiles = [
    (0.86, 0.20, 50, 8, '∑'),
    (0.09, 0.42, 42, -10, 'π'),
    (0.91, 0.47, 36, -6, '∞'),
    (0.14, 0.68, 34, 7, '√'),
    (0.80, 0.70, 30, 12, 'x²'),
    (0.73, 0.35, 26, -8, '÷'),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = Colors.white.withOpacity(0.03);
    final stroke = Paint()
      ..color = Colors.white.withOpacity(0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final (rx, ry, side, deg, symbol) in _tiles) {
      final center = Offset(size.width * rx, size.height * ry);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(deg * math.pi / 180);

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: side, height: side),
        Radius.circular(side * 0.24),
      );
      canvas.drawRRect(rect, fill);
      canvas.drawRRect(rect, stroke);

      final tp = TextPainter(
        text: TextSpan(
          text: symbol,
          style: TextStyle(
            color: Colors.white.withOpacity(0.32),
            fontSize: side * 0.46,
            fontWeight: FontWeight.w500,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant MathTilesPainter oldDelegate) => false;
}
