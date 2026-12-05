import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/core/api/models/scan_result.dart';
import 'package:peauscan/features/results/status_message.dart';

final Map<String, dynamic> _overall = {
  'acne': {'level': 'moderate', 'score': 48},
  'wrinkles': {'level': 'low', 'score': 22, 'area_pct': 3.4},
  'spots': {'level': 'high', 'score': 71, 'area_pct': 6.8},
};

Map<String, dynamic> _json(Map<String, dynamic> extra) => {
      'scan_id': 'test-1',
      'created_at': '2026-11-12T10:00:00Z',
      ...extra,
    };

void main() {
  test('sans champ status, le statut est ok et les scores sont affichés', () {
    final r = ScanResult.fromJson(_json({'overall': _overall}));
    expect(r.status, ResultStatus.ok);
    expect(r.hasScores, isTrue);
    expect(r.acne?.score, 48);
    expect(resultNotice(r), isNull);
  });

  test('status normal sans overall : accepté, message neutre', () {
    final r = ScanResult.fromJson(_json({'status': 'normal'}));
    expect(r.status, ResultStatus.normal);
    expect(r.acne, isNull);
    expect(r.images, isEmpty);
    expect(r.hasScores, isFalse);
    expect(resultNotice(r), kNormalMessage);
  });

  test('status uncertain : message d\'incertitude', () {
    final r = ScanResult.fromJson(_json({'status': 'uncertain'}));
    expect(r.status, ResultStatus.uncertain);
    expect(resultNotice(r), kUncertainMessage);
  });

  test('un statut inconnu est traité comme incertain', () {
    final r = ScanResult.fromJson(
      _json({'status': 'weird', 'overall': _overall}),
    );
    expect(r.status, ResultStatus.uncertain);
    expect(r.hasScores, isFalse);
    expect(resultNotice(r), kUncertainMessage);
  });

  test('acne_boxes vide et overlay_url nul sont acceptés', () {
    final r = ScanResult.fromJson(_json({
      'overall': _overall,
      'images': [
        {'angle': 'front', 'overlay_url': null, 'acne_boxes': []},
      ],
    }));
    expect(r.images.single.acneBoxes, isEmpty);
    expect(r.images.single.overlayUrl, isNull);
  });

  test('status ok mais un score manquant : message d\'incertitude', () {
    final r = ScanResult.fromJson(_json({
      'status': 'ok',
      'overall': {
        'acne': {'level': 'low', 'score': 10},
      },
    }));
    expect(r.hasScores, isFalse);
    expect(resultNotice(r), kUncertainMessage);
  });
}