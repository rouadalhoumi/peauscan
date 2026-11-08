import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:peauscan/app.dart';

void main() {
  testWidgets('Home screen shows the French title', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PeauScanApp()));
    expect(find.text('Analysez votre peau'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
  });
}