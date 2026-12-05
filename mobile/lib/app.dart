import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_controller.dart';
import 'features/onboarding/onboarding_screen.dart';

/// Widget racine : thème, langue française et premier écran.
class PeauScanApp extends ConsumerWidget {
  const PeauScanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Onboarding terminé -> accueil ; sinon on affiche l'onboarding.
    final onboardingDone = ref.watch(onboardingCompleteProvider);

    return MaterialApp(
      title: 'PeauScan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: onboardingDone ? const HomeScreen() : const OnboardingScreen(),
    );
  }
}