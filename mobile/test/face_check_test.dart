import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:peauscan/features/capture/face_check.dart';

final _oval = Rect.fromCenter(
  center: const Offset(200, 400),
  width: 200,
  height: 260,
);

Rect _face({double dx = 0, double dy = 0, double h = 220}) => Rect.fromCenter(
      center: Offset(200 + dx, 400 + dy),
      width: h * 0.7,
      height: h,
    );

void main() {
  test('aucun visage', () {
    final r = assessFace(faces: [], oval: _oval);
    expect(r.issue, FaceIssue.noFace);
  });

  test('plusieurs visages', () {
    final r = assessFace(faces: [_face(), _face(dx: 50)], oval: _oval);
    expect(r.issue, FaceIssue.multipleFaces);
  });

  test('visage bien placé : conditions correctes', () {
    final r = assessFace(faces: [_face()], oval: _oval);
    expect(r.isOk, isTrue);
    expect(r.ratio, closeTo(220 / 260, 0.001));
  });

  test('visage trop petit : trop loin', () {
    final r = assessFace(faces: [_face(h: 100)], oval: _oval);
    expect(r.issue, FaceIssue.tooFar);
  });

  test('visage trop grand : trop près', () {
    final r = assessFace(faces: [_face(h: 320)], oval: _oval);
    expect(r.issue, FaceIssue.tooClose);
  });

  test('visage décalé à droite', () {
    final r = assessFace(faces: [_face(dx: 60)], oval: _oval);
    expect(r.issue, FaceIssue.offRight);
  });

  test('visage trop haut', () {
    final r = assessFace(faces: [_face(dy: -80)], oval: _oval);
    expect(r.issue, FaceIssue.offUp);
  });

  test('mapFaceToScreen : miroir pour la caméra frontale', () {
    final r = mapFaceToScreen(
      box: const Rect.fromLTRB(10, 20, 30, 60),
      imageSize: const Size(100, 200),
      screen: const Size(100, 200),
      mirror: true,
    );
    expect(r, const Rect.fromLTRB(70, 20, 90, 60));
  });

  test('mapFaceToScreen : recadrage en mode cover', () {
    final r = mapFaceToScreen(
      box: const Rect.fromLTRB(25, 25, 50, 50),
      imageSize: const Size(100, 100),
      screen: const Size(200, 400),
      mirror: false,
    );
    expect(r, const Rect.fromLTRB(0, 100, 100, 200));
  });
}