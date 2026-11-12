import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/core/api/mock_scan_repository.dart';
import 'package:peauscan/core/api/models/scan_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Le mock renvoie le résultat de démonstration', () async {
    final result = await MockScanRepository().createScan(photos: const []);

    expect(result.status, ResultStatus.ok);
    expect(result.hasScores, isTrue);
    expect(result.acne?.level, Level.moderate);
    expect(result.acne?.score, 48);
    expect(result.acne?.count, 9);
    expect(result.spots?.level, Level.high);
    expect(result.images.length, 3);
    expect(result.images.first.acneBoxes.length, 2);
    expect(result.recommendations.first.morning, contains('SPF 50'));
  });
}