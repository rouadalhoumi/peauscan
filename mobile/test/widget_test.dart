import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/app.dart';
import 'package:peauscan/core/storage/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Construit l'app avec de fausses préférences (stockage simulé en mémoire).
Future<Widget> buildApp(WidgetTester tester, Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await tester.runAsync(() => SharedPreferences.getInstance());
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs!)],
    child: const PeauScanApp(),
  );
}

void main() {
  testWidgets("Premier lancement : l'écran de bienvenue s'affiche",
      (tester) async {
    await tester.pumpWidget(await buildApp(tester, {}));

    expect(find.text('Bienvenue sur PeauScan'), findsOneWidget);
    expect(find.text('Analysez votre peau'), findsNothing);
  });

  testWidgets("Onboarding déjà terminé : l'accueil s'affiche", (tester) async {
    await tester.pumpWidget(
      await buildApp(tester, {'onboarding_complete': true}),
    );

    expect(find.text('Analysez votre peau'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
  });
}