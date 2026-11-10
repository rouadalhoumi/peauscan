import 'package:flutter/material.dart';

/// Assombrit l'écran autour d'un ovale où le visage doit se placer.
class FaceOvalPainter extends CustomPainter {
  final Color borderColor;

  const FaceOvalPainter({this.borderColor = Colors.white});

  /// Position de l'ovale pour un écran de taille [size].
  /// Elle sera réutilisée à l'étape 4b pour vérifier que le visage est centré.
  static Rect ovalRect(Size size) {
    final width = size.width * 0.72;
    final height = width * 1.3;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.45),
      width: width,
      height: height,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final oval = ovalRect(size);


    // Un rectangle plein avec un trou ovale (règle "evenOdd").
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(oval);
    canvas.drawPath(
      mask,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    canvas.drawOval(
      oval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = borderColor,
    );
  }

  @override
  bool shouldRepaint(covariant FaceOvalPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}