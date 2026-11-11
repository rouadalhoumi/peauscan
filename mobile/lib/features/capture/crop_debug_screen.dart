import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'capture_state.dart';
import 'crop_info.dart';

String _kb(int bytes) => '${(bytes / 1024).round()} Ko';

String _faceText(CropInfo info) {
  if (!info.faceFound) return 'non trouvé';
  return info.faceInside
      ? "trouvé, entièrement dans l'image"
      : "trouvé, mais coupé par le bord de l'image";
}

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
              "L'ovale jaune montre le guide affiché à l'écran, le rectangle "
              "vert le visage trouvé par ML Kit.",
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
                        ClipRect(
                          child: CustomPaint(painter: _GuidePainter(info)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                info.cropByFace
                    ? 'Recadrage : autour du visage détecté'
                    : 'Recadrage : ovale du guide + 8 % de marge',
              ),
              Text('Visage (ML Kit) : ${_faceText(info)}'),
              Text(
                'Envoyée : ${info.width} × ${info.height} px · ${_kb(info.bytes)}',
              ),
              if (info.upscaled)
                Text(
                  'Zone découpée : ${info.regionWidth} × ${info.regionHeight} px, '
                  'agrandie pour atteindre $kMinCropSide px de côté court',
                ),
              Text(
                "Photo d'origine : ${info.sourceWidth} × ${info.sourceHeight} px",
              ),
              Text('Zone recadrée : x ${info.cropX}, y ${info.cropY}'),
              if (!info.cropByFace)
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
              if (!info.faceFound)
                const _Warning("ML Kit n'a pas trouvé de visage dans cette image."),
              if (info.faceFound && !info.faceInside)
                const _Warning(
                  "Le visage dépasse de l'image : le cadrage est peut-être décalé.",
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
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    // Ce qui a guidé le recadrage : l'ovale (jaune) ou le visage (vert).
    final guide = Rect.fromLTRB(
      info.guideLeft * size.width,
      info.guideTop * size.height,
      info.guideRight * size.width,
      info.guideBottom * size.height,
    );
    if (info.cropByFace) {
      canvas.drawRect(guide, paint..color = const Color(0xFF00E676));
      return;
    }
    canvas.drawOval(guide, paint..color = const Color(0xFFFFEB3B));

    // Visage trouvé par ML Kit, pour vérifier qu'il est dans l'ovale.
    if (info.faceFound) {
      canvas.drawRect(
        Rect.fromLTRB(
          info.faceLeft! * size.width,
          info.faceTop! * size.height,
          info.faceRight! * size.width,
          info.faceBottom! * size.height,
        ),
        paint..color = const Color(0xFF00E676),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GuidePainter oldDelegate) =>
      oldDelegate.info != info;
}