import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'results_screen.dart';
import 'scan_controller.dart';

/// Envoi des photos : progression, puis résultat ou message d'erreur.
class SendingScreen extends ConsumerStatefulWidget {
  const SendingScreen({super.key});

  @override
  ConsumerState<SendingScreen> createState() => _SendingScreenState();
}

class _SendingScreenState extends ConsumerState<SendingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(scanControllerProvider.notifier).send();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scanControllerProvider);

    ref.listen(scanControllerProvider, (previous, next) {
      if (next.status == ScanStatus.done) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ResultsScreen()),
        );
      }
    });

    final failed = state.status == ScanStatus.failed;

    return PopScope(
      canPop: failed,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Analyse'),
          automaticallyImplyLeading: failed,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: failed
                  ? _ErrorView(
                      message: state.error?.message ??
                          'Une erreur est survenue. Réessayez.',
                      onRetry: () =>
                          ref.read(scanControllerProvider.notifier).send(),
                      onBack: () => Navigator.of(context).pop(),
                    )
                  : _ProgressView(state: state),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressView extends StatelessWidget {
  final ScanState state;

  const _ProgressView({required this.state});

  @override
  Widget build(BuildContext context) {
    final sending = state.status == ScanStatus.idle ||
        state.status == ScanStatus.uploading;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          sending ? 'Envoi des photos…' : 'Analyse de votre peau…',
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        LinearProgressIndicator(
          value: sending ? state.progress : null,
          minHeight: 8,
        ),
        const SizedBox(height: 12),
        if (sending) Text('${(state.progress * 100).round()} %'),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
        const SizedBox(height: 16),
        Text(
          message,
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
        TextButton(onPressed: onBack, child: const Text('Revenir aux photos')),
      ],
    );
  }
}