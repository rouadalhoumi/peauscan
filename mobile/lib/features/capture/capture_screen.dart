import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'
    show
        FaceDetector,
        FaceDetectorMode,
        FaceDetectorOptions,
        InputImage,
        InputImageFormat,
        InputImageMetadata,
        InputImageRotation;

import '../../core/api/providers.dart';
import 'capture_state.dart';
import 'crop_info.dart';
import 'photo_cropper.dart';
import 'face_check.dart';
import 'face_oval_painter.dart';
import 'image_quality.dart';
import 'review_screen.dart';

/// Caméra frontale avec ovale de guidage et contrôles de qualité
/// (luminosité, netteté, visage détecté et centré).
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

  // Contrôles de qualité (luminosité, netteté, visage).
  final _detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.fast,
      minFaceSize: 0.15,
    ),
  );
  QualityResult? _quality;
  FaceCheck? _face;
  bool _qualityAvailable = false;
  bool _faceFailed = false; // détection du visage indisponible : on ne bloque pas
  bool _analyzing = false;
  Size? _viewSize;
  DateTime _lastAnalysis = DateTime.fromMillisecondsSinceEpoch(0);

  List<CaptureAngle> get _angles =>
      widget.onlyAngle == null ? CaptureAngle.values : [widget.onlyAngle!];

  CaptureAngle get _current => _angles[_index];

  bool get _checksPassed {
    final q = _quality;
    if (q == null || !q.isOk) return false;
    return _faceFailed || (_face?.isOk ?? false);
  }

  /// Si les contrôles sont indisponibles, on laisse quand même prendre la photo.
  bool get _canShoot => !_qualityAvailable || _checksPassed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Réveille le serveur gratuit (il s'endort après ~15 min sans requête).
    ref.read(scanRepositoryProvider).checkHealth();
    if (widget.onlyAngle == null) {
      // Nouvelle série : on efface les photos de la série précédente.
      Future.microtask(() {
        ref.read(capturedPhotosProvider.notifier).clear();
        ref.read(cropInfoProvider.notifier).clear();
      });
    }
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _detector.close();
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
      // veryHigh = 1080p. NV21 est le format attendu par ML Kit sur Android.
      final controller = CameraController(
        front,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize(); // demande la permission caméra au besoin
      if (!mounted) {
        await controller.dispose();
        return;
      }
      var streaming = false;
      try {
        await controller.startImageStream((image) => _onFrame(image, controller));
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
        _face = null;
        _faceFailed = false;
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

  // Analyse une image sur ~2,5 par seconde, sans empiler les analyses.
  void _onFrame(CameraImage image, CameraController controller) {
    final now = DateTime.now();
    if (_analyzing ||
        now.difference(_lastAnalysis) < const Duration(milliseconds: 400)) {
      return;
    }
    _lastAnalysis = now;
    _analyzing = true;
    _analyze(image, controller).whenComplete(() => _analyzing = false);
  }

  Future<void> _analyze(CameraImage image, CameraController controller) async {
    // 1. Luminosité et netteté (le plan 0 est la luminance).
    final plane = image.planes.first;
    final quality = assessQuality(
      luma: plane.bytes,
      width: image.width,
      height: image.height,
      rowStride: plane.bytesPerRow,
    );

    // 2. Visage détecté et centré dans l'ovale.
    FaceCheck? face;
    final rotation = _rotationFor(controller.description.sensorOrientation);
    final input = _toInputImage(image, rotation);
    final view = _viewSize;
    if (input == null) {
      _faceFailed = true;
    } else if (view != null && !_faceFailed) {
      try {
        final faces = await _detector.processImage(input);
        final turned = rotation == InputImageRotation.rotation90deg ||
            rotation == InputImageRotation.rotation270deg;
        final upright = turned
            ? Size(image.height.toDouble(), image.width.toDouble())
            : Size(image.width.toDouble(), image.height.toDouble());
        final mirror =
            controller.description.lensDirection == CameraLensDirection.front;
        face = assessFace(
          faces: [
            for (final f in faces)
              mapFaceToScreen(
                box: f.boundingBox,
                imageSize: upright,
                screen: view,
                mirror: mirror,
              ),
          ],
          oval: FaceOvalPainter.ovalRect(view),
        );
      } catch (_) {
        _faceFailed = true;
      }
    }

    if (mounted) {
      setState(() {
        _quality = quality;
        _face = face;
      });
    }
  }

  // L'application est verrouillée en portrait : la rotation de l'image est
  // celle du capteur.
  InputImageRotation? _rotationFor(int degrees) => switch (degrees) {
        0 => InputImageRotation.rotation0deg,
        90 => InputImageRotation.rotation90deg,
        180 => InputImageRotation.rotation180deg,
        270 => InputImageRotation.rotation270deg,
        _ => null,
      };

  InputImage? _toInputImage(CameraImage image, InputImageRotation? rotation) {
    if (rotation == null || image.planes.length != 1) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  /// Recadre la photo autour de l'ovale, en pleine résolution, et la garde
  /// à la place de la photo d'origine.
  Future<bool> _storeCrop(
    CameraController controller,
    String sourcePath,
  ) async {
    final view = _viewSize;
    if (view == null) {
      _cropFailed();
      return false;
    }
    try {
      final preview = controller.value.previewSize;
      final info = await cropSelfie(
        sourcePath: sourcePath,
        angle: _current,
        viewSize: view,
        oval: FaceOvalPainter.ovalRect(view),
        mirror:
            controller.description.lensDirection == CameraLensDirection.front,
        // previewSize est en paysage : largeur / hauteur en portrait.
        previewAspect: preview == null ? null : preview.height / preview.width,
      );
      if (!mounted) return false;
      ref.read(cropInfoProvider.notifier).setInfo(_current, info);
      ref.read(capturedPhotosProvider.notifier).setPhoto(_current, info.path);
      return true;
    } catch (_) {
      _cropFailed();
      return false;
    }
  }

  void _cropFailed() {
    if (!mounted) return;
    setState(() => _taking = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Le recadrage de la photo a échoué. Réessayez.'),
      ),
    );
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
      final saved = await _storeCrop(controller, file.path);
      if (!saved || !mounted) return;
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
        : (_checksPassed ? Colors.greenAccent : Colors.orangeAccent);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Taille de la zone d'affichage : sert à placer le visage par rapport à l'ovale.
        _viewSize = constraints.biggest;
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
            // Masque sombre avec l'ovale de guidage (vert si tout est bon).
            SizedBox.expand(
              child: CustomPaint(
                painter: FaceOvalPainter(borderColor: ovalColor),
              ),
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
                  _QualityHint(
                    quality: quality,
                    face: _face,
                    faceRequired: !_faceFailed,
                  ),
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
      },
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

/// Message sur la qualité de l'image (luminosité, netteté, visage).
class _QualityHint extends StatelessWidget {
  final QualityResult? quality;
  final FaceCheck? face;
  final bool faceRequired;

  const _QualityHint({
    required this.quality,
    required this.face,
    required this.faceRequired,
  });

  @override
  Widget build(BuildContext context) {
    final q = quality;
    if (q == null) return const SizedBox.shrink();

    // Un seul message à la fois : d'abord la lumière et la netteté, puis le visage.
    String? problem;
    if (!q.isOk) {
      problem = q.issues.first.message;
    } else if (faceRequired) {
      problem = face == null ? 'Analyse du visage…' : face!.issue?.message;
    }
    final ok = problem == null;

    final f = face;
    final faceDebug = (f == null || f.ratio == null)
        ? 'Visage : aucun'
        : 'Visage ${(f.ratio! * 100).round()} % · '
            'dx ${(f.dx! * 100).round()} · dy ${(f.dy! * 100).round()}';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: (ok ? Colors.green : Colors.deepOrange).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            ok ? 'Conditions correctes' : problem,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (kShowQualityDebug)
            Text(
              'Luminosité ${q.brightness.round()} · Netteté ${q.sharpness.round()}'
              '${faceRequired ? '\n$faceDebug' : ''}',
              textAlign: TextAlign.center,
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