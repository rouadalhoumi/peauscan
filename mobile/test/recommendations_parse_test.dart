import 'package:flutter_test/flutter_test.dart';

import 'package:peauscan/core/api/models/scan_result.dart';

Map<String, dynamic> _json({
  List<dynamic> recommendations = const [],
  List<dynamic>? safetyNotes,
}) =>
    {
      'scan_id': 'abc',
      'created_at': '2026-12-06T10:00:00Z',
      'status': 'normal',
      'images': [],
      'recommendations': recommendations,
      'safety_notes': ?safetyNotes,
      'disclaimer': 'Avertissement',
    };

void main() {
  test('conseil d\'entretien : level null, notes de sécurité lues', () {
    final result = ScanResult.fromJson(_json(
      recommendations: [
        {
          'problem': 'normal',
          'level': null,
          'ingredients': ['Crème hydratante'],
          'routine': {
            'morning': ['Nettoyer'],
            'evening': ['Hydrater'],
          },
          'advice': ['Protéger du soleil'],
          'see_professional': false,
        },
      ],
      safetyNotes: ['Note 1', 'Note 2'],
    ));

    final rec = result.recommendations.single;
    expect(rec.problem, 'normal');
    expect(rec.level, isNull);
    expect(rec.seeProfessional, isFalse);
    expect(rec.morning, ['Nettoyer']);
    expect(result.safetyNotes, ['Note 1', 'Note 2']);
  });

  test('see_professional lu ; ancien format sans safety_notes accepté', () {
    final result = ScanResult.fromJson(_json(
      recommendations: [
        {
          'problem': 'acne',
          'level': 'high',
          'see_professional': true,
        },
      ],
    ));

    final rec = result.recommendations.single;
    expect(rec.level, Level.high);
    expect(rec.seeProfessional, isTrue);
    expect(result.safetyNotes, isEmpty);
  });
}