// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'package:flutter_test/flutter_test.dart';
import 'package:hsr/hsr_scene.dart';

void main() {
  test('renders a full 80x24 frame with the HSR badge', () {
    final scene = HsrScene(
      width: 80,
      height: 24,
      style: 1,
      moveRight: false,
      passengerCars: 0,
      freightCars: 0,
      speedLevel: 5,
      z186: false,
    );

    final frame = scene.frameAt(scene.duration / 2);
    final lines = frame.split('\n');

    expect(lines.length, 24);
    expect(lines.every((line) => line.length == 80), isTrue);
    expect(frame, contains('[HSR]'));
  });

  test('falls back to compact art on a small grid', () {
    final scene = HsrScene(
      width: 20,
      height: 6,
      style: 1,
      moveRight: false,
      passengerCars: 0,
      freightCars: 0,
      speedLevel: 5,
      z186: false,
    );

    final frame = scene.frameAt(scene.duration / 2);
    final lines = frame.split('\n');

    expect(lines.length, 6);
    expect(lines.every((line) => line.length == 20), isTrue);
    expect(frame, contains('HSR'));
  });

  test('renders carriages at the default car width', () {
    final scene = HsrScene(
      width: 160,
      height: 24,
      style: 1,
      moveRight: false,
      passengerCars: 1,
      freightCars: 1,
      speedLevel: 5,
      z186: false,
    );

    expect(scene.train.width, 180);
    expect(scene.train.rows.any((row) => row.contains('####|####')), isTrue);
  });

  test('renders the Z186 compact fallback', () {
    final scene = HsrScene(
      width: 20,
      height: 6,
      style: 1,
      moveRight: false,
      passengerCars: 0,
      freightCars: 0,
      speedLevel: 5,
      z186: true,
    );

    final frame = scene.frameAt(scene.duration / 2);

    expect(frame, contains('Z186'));
  });
}
