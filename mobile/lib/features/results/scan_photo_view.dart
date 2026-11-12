import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/api/models/scan_result.dart';

/// Une photo analysée. On montre toujours la photo envoyée par l'app ;
/// si le serveur fournit `overlay_url` (PNG de même taille et même
/// orientation), il est dessiné par-dessus, jamais à la place. Les zones
/// d'acné éventuelles sont dessinées en jaune (coordonnées relatives à
/// l'image envoyée, de 0 à 1, coin haut-gauche).
class ScanPhotoView extends StatefulWidget {
  final String? path;
  final ScanImage image;
  final String label;

  const ScanPhotoView({
    super.key,
    required this.path,
    required this.image,
    required this.label,
  });

  @override
  State<ScanPhotoView> createState() => _ScanPhotoViewState();
}

class _ScanPhotoViewState extends State<ScanPhotoView> {
  double? _aspect;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void initState() {
    super.initState();
    final path = widget.path;
    if (path == null) return;

    final stream = FileImage(File(path)).resolve(const ImageConfiguration());
    final listener = ImageStreamListener(
      (info, _) {
        if (!mounted) return;
        setState(() => _aspect = info.image.width / info.image.height);
      },
      onError: (error, stackTrace) {},
    );
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  @override
  void dispose() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.image.overlayUrl;
    final path = widget.path;
    final Widget content;

    if (path == null) {
      content = const SizedBox(
        height: 60,
        child: Center(child: Text('Photo non disponible')),
      );
    } else if (_aspect == null) {
      content = const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      content = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 360),
          child: AspectRatio(
            aspectRatio: _aspect!,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(File(path), fit: BoxFit.fill),
                if (url != null)
                  Image.network(
                    url,
                    fit: BoxFit.fill,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                if (widget.image.acneBoxes.isNotEmpty)
                  CustomPaint(painter: _BoxesPainter(widget.image.acneBoxes)),
              ],
            ),
          ),
        ),
      );
    }

    return Semantics(
      image: true,
      label: 'Photo : ${widget.label}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: content,
      ),
    );
  }
}

class _BoxesPainter extends CustomPainter {
  final List<AcneBox> boxes;

  _BoxesPainter(this.boxes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xFFFFEB3B);
    for (final b in boxes) {
      canvas.drawRect(
        Rect.fromLTWH(
          b.x * size.width,
          b.y * size.height,
          b.w * size.width,
          b.h * size.height,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BoxesPainter oldDelegate) =>
      oldDelegate.boxes != boxes;
}