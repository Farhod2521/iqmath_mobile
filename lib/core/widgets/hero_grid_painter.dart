import 'package:flutter/material.dart';

/// Qora hero foni: o'ng tomonda bitta ingichka parabola (to'rsiz). Parabola joylashuvi hero o'lchamiga nisbatan beriladi,
/// shuning uchun uni matnga tegmaydigan qilib sozlash mumkin.
class HeroGridPainter extends CustomPainter {
  /// Parabola cho'qqisi (eni va bo'yiga nisbatan, 0..1).
  final double vertexX;
  final double vertexY;

  /// Parabola shoxlarining yuqori uchi (bo'yiga nisbatan).
  final double topY;

  /// Parabolaning yarim eni (eniga nisbatan).
  final double halfWidth;

  const HeroGridPainter({
    this.vertexX = 0.875,
    this.vertexY = 0.74,
    this.topY = 0.36,
    this.halfWidth = 0.075,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withOpacity(0.22)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    // y = a·x²
    final vx = size.width * vertexX;
    final vy = size.height * vertexY;
    final top = size.height * topY;
    final hw = size.width * halfWidth;
    final a = (vy - top) / (hw * hw);

    final path = Path();
    for (double dx = -hw; dx <= hw; dx += 1) {
      final p = Offset(vx + dx, vy - a * dx * dx);
      dx == -hw ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);

    // O'q chizig'i va cho'qqi nuqtasi
    final axis = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(vx, vy),
      Offset(vx, vy + (size.height - vy) * 0.55),
      axis,
    );
    canvas.drawCircle(
      Offset(vx, vy),
      2.5,
      Paint()..color = Colors.white.withOpacity(0.35),
    );
  }

  @override
  bool shouldRepaint(covariant HeroGridPainter oldDelegate) =>
      oldDelegate.vertexX != vertexX ||
      oldDelegate.vertexY != vertexY ||
      oldDelegate.topY != topY ||
      oldDelegate.halfWidth != halfWidth;
}
