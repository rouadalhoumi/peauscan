import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  // ProviderScope is required by Riverpod: it stores the state of the whole app.
  runApp(const ProviderScope(child: PeauScanApp()));
}