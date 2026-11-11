import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'capture_state.dart';
import 'crop_info.dart';

String _kb(int bytes) => '${(bytes / 1024).round()} Ko';

/// Écran de debug : montre exactement les images envoyées au serveur.
class CropDebugScreen extends ConsumerWidget {
  const CropDebugScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infos = ref.watch(cropInfoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Images envoyées (debug)')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              "Ces images sont exactement celles envoyées au serveur. "
              "Le rectangle vert montre le visage détecté ; s'il n'y en a "
              "pas, l'ovale jaune montre le guide affiché à l'écran.",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            for (final angle in CaptureAngle.values)
              _CropCard(angle: angle, info: infos[angle]),
          ],
        ),
      ),
    );
  }
}

class _CropCard extends StatelessWidget {
  final CaptureAngle angle;
  final CropInfo? info;

  const _CropCard({required this.angle, required this.info});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final info = this.info;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(angle.label, style: textTheme.titleMedium),
            const SizedBox(height: 8),
            if (info == null)
              const Text('Pas encore de photo.')
            else ...[
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: AspectRatio(
                    aspectRatio: info.width / info.height,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(info.path), fit: BoxFit.fill),
                        CustomPaint(painter: _GuidePainter(info)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                info.faceDetected
                    ? 'Méthode : visage détecté (ML Kit)'
                    : "Méthode : ovale du guide (aucun visage détecté)",
              ),
              Text(
                'Envoyée : ${info.width} × ${info.height} px · ${_kb(info.bytes)}',
              ),
              Text(
                "Photo d'origine : ${info.sourceWidth} × ${info.sourceHeight} px",
              ),
              Text('Zone recadrée : x ${info.cropX}, y ${info.cropY}'),
              if (!info.faceDetected)
                Text(
                  'Miroir (caméra frontale) pris en compte : '
                  '${info.mirrored ? 'oui' : 'non'}',
                ),
              if (!info.meetsMinSide)
                _Warning(
                  'Côté court de ${info.shorterSide} px : '
                  'moins de $kMinCropSide px.',
                ),
              if (info.aspectMismatch)
                _Warning(
                  "Le format de l'aperçu et celui de la photo diffèrent de "
                  '${(info.aspectGap! * 100).toStringAsFixed(1)} % : '
                  'le cadrage peut être décalé.',
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  final String text;

  const _Warning(this.text);

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber, size: 20, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}

class _GuidePainter extends CustomPainter {
  final CropInfo info;

  _GuidePainter(this.info);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(
      info.guideLeft * size.width,
      info.guideTop * size.height,
      info.guideRight * size.width,
      info.guideBottom * size.height,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = info.faceDetected
          ? const Color(0xFF00E676)
          : const Color(0xFFFFEB3B);
    if (info.faceDetected) {
      canvas.drawRect(rect, paint);
    } else {
      canvas.drawOval(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GuidePainter oldDelegate) =>
      oldDelegate.info != info;
}