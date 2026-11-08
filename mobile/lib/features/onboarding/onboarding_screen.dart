import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'onboarding_controller.dart';

/// 3 pages : bienvenue, consentement, avertissement médical.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _lastPage = 2;
  static const List<String> _buttonLabels = [
    'Commencer',
    'Continuer',
    "J'ai compris",
  ];

  final PageController _pages = PageController();
  int _page = 0;
  bool _consent = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  // Sur la page de consentement, il faut cocher la case pour continuer.
  bool get _canContinue => _page != 1 || _consent;

  void _onPrimaryPressed() {
    if (_page < _lastPage) {
      _goTo(_page + 1);
    } else {
      ref.read(onboardingCompleteProvider.notifier).complete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pages,
                  // On avance avec les boutons (pour imposer le consentement).
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _InfoPage(
                      icon: Icons.face_retouching_natural,
                      title: 'Bienvenue sur PeauScan',
                      children: [
                        Text(
                          "Prenez 3 photos guidées de votre visage. "
                          "PeauScan repère l'acné, les rides et les taches "
                          "brunes, puis vous propose une routine de soin "
                          "personnalisée.",
                          style: textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                    _InfoPage(
                      icon: Icons.lock_outline,
                      title: 'Vos photos',
                      children: [
                        Text(
                          "Vos 3 photos sont envoyées à notre serveur "
                          "uniquement pour être analysées.",
                          style: textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Vous pouvez supprimer vos données à tout moment "
                          "depuis les Réglages.",
                          style: textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        CheckboxListTile(
                          value: _consent,
                          onChanged: (v) =>
                              setState(() => _consent = v ?? false),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            "J'accepte que mes photos soient analysées.",
                            style: textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                    _InfoPage(
                      icon: Icons.health_and_safety_outlined,
                      title: 'Important',
                      children: [
                        Text(
                          "PeauScan n'est pas un dispositif médical. Les "
                          "résultats sont donnés à titre indicatif et ne "
                          "remplacent pas l'avis d'un dermatologue ou d'un "
                          "médecin.",
                          style: textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "En cas de doute ou de problème de peau qui "
                          "persiste, consultez un professionnel de santé.",
                          style: textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _PageDots(current: _page, count: _lastPage + 1),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _canContinue ? _onPrimaryPressed : null,
                child: Text(_buttonLabels[_page]),
              ),
              // Hauteur fixe pour que le bouton principal ne bouge pas.
              SizedBox(
                height: 48,
                child: _page > 0
                    ? TextButton(
                        onPressed: () => _goTo(_page - 1),
                        child: const Text('Retour'),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une page : grande icône, titre, puis le contenu.
class _InfoPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _InfoPage({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 96, color: theme.colorScheme.primary),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Les petits points qui indiquent la page courante.
class _PageDots extends StatelessWidget {
  final int current;
  final int count;

  const _PageDots({required this.current, required this.count});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return Semantics(
      label: 'Page ${current + 1} sur $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final active = i == current;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: active ? 24 : 10,
            height: 10,
            decoration: BoxDecoration(
              color: active ? color : color.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(5),
            ),
          );
        }),
      ),
    );
  }
}