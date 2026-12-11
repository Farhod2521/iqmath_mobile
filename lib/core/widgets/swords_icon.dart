import 'package:flutter/material.dart';

/// Ingichka chiziqli "kesishgan qilichlar" ikonkasi (Battle uchun).
/// Material ikonkalari orasida yo'q, shu sababli qo'lda chiziladi.
class SwordsIcon extends StatelessWidget {
  final double size;
  final Color color;

  const SwordsIcon({super.key, this.size = 24, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SwordsPainter(color)),
    );
  }
}

class _SwordsPainter extends CustomPainter {
  final Color color;

  const _SwordsPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.075
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    void sword(Offset tip, Offset end) {
      final d = end - tip;
      Offset at(double t) => tip + d * t;
      // Qilich yo'nalishiga perpendikulyar birlik vektor
      final n = Offset(-d.dy, d.dx) / d.distance;
      final guard = at(0.70);
      final g = size.width * 0.13;
      canvas.drawLine(tip, guard, paint); // tig'
      canvas.drawLine(guard - n * g, guard + n * g, paint); // to'siq
      canvas.drawLine(guard, at(0.92), paint); // dasta
      canvas.drawCircle(at(0.97), size.width * 0.035, paint); // dasta uchi
    }

    final w = size.width;
    final h = size.height;
    sword(Offset(w * 0.12, h * 0.12), Offset(w * 0.92, h * 0.92));
    sword(Offset(w * 0.88, h * 0.12), Offset(w * 0.08, h * 0.92));
  }

  @override
  bool shouldRepaint(covariant _SwordsPainter oldDelegate) =>
      oldDelegate.color != color;
}
