import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_background.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/glass_card.dart';
import '../capture/capture_screen.dart';
import '../history/history_screen.dart';

/// Écran d'accueil : le bouton lance la capture guidée.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final topInset = MediaQuery.of(context).padding.top + kToolbarHeight;
    final now = DateTime.now();
    final date = '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/${now.year}';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('PeauScan')),
      body: AppBackground(
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, topInset + 8, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - topInset - 32,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 18, color: AppTheme.inkSoft),
                          const SizedBox(width: 8),
                          Text(
                            "Aujourd'hui, $date",
                            style: textTheme.bodyMedium
                                ?.copyWith(color: AppTheme.inkSoft),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Analysez votre peau',
                          style: textTheme.headlineMedium),
                      const SizedBox(height: 12),
                      Text(
                        "Prenez 3 photos guidées de votre visage pour détecter "
                        "l'acné, les rides et les taches brunes.",
                        style: textTheme.bodyLarge
                            ?.copyWith(color: AppTheme.inkSoft),
                      ),
                      const SizedBox(height: 24),
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Votre analyse', style: textTheme.titleLarge),
                            const SizedBox(height: 16),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _PhotoStep(
                                    icon: Icons.face_outlined, label: 'Face'),
                                _PhotoStep(
                                    icon: Icons.turn_left, label: 'Gauche'),
                                _PhotoStep(
                                    icon: Icons.turn_right, label: 'Droite'),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _Pill(label: 'Acné', color: AppTheme.violet),
                                _Pill(label: 'Rides', color: AppTheme.sky),
                                _Pill(label: 'Taches', color: AppTheme.rose),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      GlassCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline,
                                color: AppTheme.inkSoft),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "PeauScan n'est pas un dispositif médical. "
                                "Les résultats ne remplacent pas l'avis d'un dermatologue.",
                                style: textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 16),
                      // Utile pendant le développement : quel mode d'API est actif.
                      Text(
                        AppConfig.useMockApi
                            ? 'Mode : API simulée (mock)'
                            : 'Mode : serveur réel',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppTheme.inkSoft),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const CaptureScreen()),
                        ),
                        child: const Text("Commencer l'analyse"),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const HistoryScreen()),
                        ),
                        child: const Text('Historique'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une des 3 photos demandées : pastille ronde translucide + libellé.
class _PhotoStep extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PhotoStep({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xB3FFFFFF),
            border: Border.all(color: const Color(0xCCFFFFFF)),
          ),
          child: Icon(icon, color: AppTheme.ink, size: 28),
        ),
        const SizedBox(height: 8),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

/// Petite pastille arrondie avec un point de couleur.
class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xB3FFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xCCFFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}