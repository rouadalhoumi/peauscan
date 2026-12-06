import 'package:flutter/material.dart';

/// Fond en dégradé (bleu, lavande, rose) avec deux halos de lumière.
/// À placer dans le `body` d'un Scaffold.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFBBD0FF), // bleu ciel
                Color(0xFFCDBFF7), // lavande
                Color(0xFFEBCBF3), // rose lilas
              ],
            ),
          ),
        ),
        const Positioned(
          top: -80,
          right: -60,
          child: _Glow(size: 300, color: Color(0x99FFFFFF)),
        ),
        const Positioned(
          bottom: -120,
          left: -100,
          child: _Glow(size: 360, color: Color(0x80A78BFA)),
        ),
        child,
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;

  const _Glow({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withAlpha(0)]),
      ),
    );
  }
}