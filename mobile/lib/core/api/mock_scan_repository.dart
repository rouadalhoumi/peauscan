import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'models/scan_result.dart';
import 'scan_repository.dart';

/// Version simulée : lit le JSON local, avec un petit délai
/// pour imiter le temps de calcul du serveur.
class MockScanRepository implements ScanRepository {
  @override
  Future<ScanResult> createScan({
    required List<ScanPhoto> photos,
    void Function(double progress)? onProgress,
  }) async {
    // Simule un envoi en 5 étapes pour tester la barre de progression plus tard.
    for (var i = 1; i <= 5; i++) {
      await Future.delayed(const Duration(milliseconds: 300));
      onProgress?.call(i / 5);
    }
    await Future.delayed(const Duration(milliseconds: 800)); // "analyse"

    final text = await rootBundle.loadString('assets/mock/scan_response.json');
    return ScanResult.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  @override
  Future<bool> checkHealth() async => true;
}