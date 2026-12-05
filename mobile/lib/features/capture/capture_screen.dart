import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'capture_state.dart';
import 'face_oval_painter.dart';
import 'image_quality.dart';
import 'review_screen.dart';

/// Caméra frontale avec ovale de guidage et contrôles de qualité.
/// Prend les 3 photos à la suite (face, gauche, droite), ou une seule
/// si [onlyAngle] est donné (reprise depuis l'écran de relecture).
class CaptureScreen extends ConsumerStatefulWidget {
  final CaptureAngle? onlyAngle;

  const CaptureScreen({super.key, this.onlyAngle});

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  String? _error;
  bool _taking = false;
  bool _wasInactive = false;
  int _index = 0;

  // Contrôles de qualité (luminosité, netteté).
  QualityResult? _quality;
  bool _qualityAvailable = false;
  DateTime _lastAnalysis = DateTime.fromMillisecondsSinceEpoch(0);

  List<CaptureAngle> get _angles =>
      widget.onlyAngle == null ? CaptureAngle.values : [widget.onlyAngle!];

  CaptureAngle get _current => _angles[_index];

  /// Si les contrôles sont indisponibles, on laisse quand même prendre la photo.
  bool get _canShoot => !_qualityAvailable || (_quality?.isOk ?? false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.onlyAngle == null) {
      // Nouvelle série : on efface les photos de la série précédente.
      Future.microtask(() => ref.read(capturedPhotosProvider.notifier).clear());
    }
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  // Libère la caméra quand l'app passe en arrière-plan, la rouvre au retour.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      final c = _controller;
      if (c != null) {
        _controller = null;
        _wasInactive = true;
        if (mounted) setState(() {});
        c.dispose();
      }
    } else if (state == AppLifecycleState.resumed && _wasInactive) {
      _wasInactive = false;
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showError('Aucune caméra trouvée sur cet appareil.');
        return;
      }
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      // veryHigh = 1080p. On pourra passer à ultraHigh si Personne B le demande.
      final controller = CameraController(
        front,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await controller.initialize(); // demande la permission caméra au besoin
      if (!mounted) {
        await controller.dispose();
        return;
      }
      var streaming = false;
      try {
        await controller.startImageStream(_onFrame);
        streaming = true;
      } on CameraException {
        // Contrôles indisponibles : on laisse quand même prendre la photo.
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _error = null;
        _controller = controller;
        _quality = null;
        _qualityAvailable = streaming;
      });
    } on CameraException catch (e) {
      _showError(
        e.code == 'CameraAccessDenied'
            ? "L'accès à la caméra est refusé. Autorisez-le dans les réglages "
                "du téléphone (Applications > PeauScan > Autorisations), "
                "puis réessayez."
            : 'Impossible de démarrer la caméra (${e.code}).',
      );
    }
  }

  // Analyse une image sur ~2,5 par seconde (le plan 0 est la luminance).
  void _onFrame(CameraImage image) {
    final now = DateTime.now();
    if (now.difference(_lastAnalysis) < const Duration(milliseconds: 400)) {
      return;
    }
    _lastAnalysis = now;
    final plane = image.planes.first;
    final result = assessQuality(
      luma: plane.bytes,
      width: image.width,
      height: image.height,
      rowStride: plane.bytesPerRow,
    );
    if (mounted) setState(() => _quality = result);
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _taking ||
        !_canShoot) {
      return;
    }
    setState(() => _taking = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      ref.read(capturedPhotosProvider.notifier).setPhoto(_current, file.path);
      if (_index < _angles.length - 1) {
        // Photo suivante.
        setState(() {
          _index++;
          _taking = false;
        });
      } else if (widget.onlyAngle != null) {
        // Reprise d'une seule photo : retour à l'écran de relecture.
        Navigator.of(context).pop();
      } else {
        // Les 3 photos sont prises : relecture.
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ReviewScreen()),
        );
      }
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() => _taking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("La photo n'a pas pu être prise (${e.code}). Réessayez."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Colors.black, body: _buildBody());
  }

  Widget _buildBody() {
    if (_error != null) {
      return _ErrorView(
        message: _error!,
        onRetry: () {
          setState(() => _error = null);
          _initCamera();
        },
        onClose: () => Navigator.of(context).pop(),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    // previewSize est en paysage : on échange largeur et hauteur (écran en portrait).
    final preview = controller.value.previewSize!;
    final quality = _quality;
    final ovalColor = quality == null
        ? Colors.white
        : (quality.isOk ? Colors.greenAccent : Colors.orangeAccent);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Aperçu qui remplit l'écran (recadré si besoin).
        ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: preview.height,
              height: preview.width,
              child: CameraPreview(controller),
            ),
          ),
        ),
        // Masque sombre avec l'ovale de guidage (vert si les conditions sont bonnes).
        SizedBox.expand(
          child: CustomPaint(painter: FaceOvalPainter(borderColor: ovalColor)),
        ),
        SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Fermer',
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              _PromptBanner(
                step: 'Photo ${_index + 1} sur ${_angles.length}',
                prompt: _current.prompt,
              ),
              const Spacer(),
              _QualityHint(result: quality),
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: _ShutterButton(
                  busy: _taking || !_canShoot,
                  onTap: _takePhoto,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bandeau avec le numéro de la photo et la consigne.
class _PromptBanner extends StatelessWidget {
  final String step;
  final String prompt;

  const _PromptBanner({required this.step, required this.prompt});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            step,
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            prompt,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Message sur la qualité de l'image (luminosité, netteté).
class _QualityHint extends StatelessWidget {
  final QualityResult? result;

  const _QualityHint({required this.result});

  @override
  Widget build(BuildContext context) {
    final r = result;
    if (r == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: (r.isOk ? Colors.green : Colors.deepOrange)
            .withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            r.isOk ? 'Conditions correctes' : r.issues.first.message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (kShowQualityDebug)
            Text(
              'Luminosité ${r.brightness.round()} · Netteté ${r.sharpness.round()}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
        ],
      ),
    );
  }
}

/// Gros bouton rond pour prendre la photo.
class _ShutterButton extends StatelessWidget {
  final bool busy;
  final VoidCallback onTap;

  const _ShutterButton({required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Prendre la photo',
      child: GestureDetector(
        onTap: busy ? null : onTap,
        child: Container(
          width: 88,
          height: 88,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: busy ? Colors.white54 : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Message d'erreur clair (permission refusée, caméra introuvable...).
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.no_photography_outlined,
                size: 72, color: Colors.white),
            const SizedBox(height: 24),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 32),
            FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onClose,
              child: const Text(
                'Retour',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}