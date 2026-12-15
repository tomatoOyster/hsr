// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hsr/hsr_agreement_store.dart';
import 'package:hsr/hsr_settings.dart';
import 'package:hsr/hsr_theme.dart';

void main() {
  test('settings round-trip through JSON', () {
    const settings = HsrSettings(
      style: 4,
      moveRight: true,
      loopCount: 12,
      speedLevel: 9,
      passengerCars: 5,
      freightCars: 7,
      carWidth: 40,
      z186: true,
      mute: false,
      controlsAtTop: true,
      themePreset: HsrThemePreset.amber,
      landscapeMode: true,
      trainHeight: 77,
    );

    final decoded = jsonDecode(settings.toJsonString()) as Map<String, dynamic>;
    final restored = HsrSettings.fromJson(decoded);

    expect(restored.style, 4);
    expect(restored.moveRight, isTrue);
    expect(restored.loopCount, 12);
    expect(restored.speedLevel, 9);
    expect(restored.passengerCars, 5);
    expect(restored.freightCars, 7);
    expect(restored.carWidth, 40);
    expect(restored.z186, isTrue);
    expect(restored.mute, isFalse);
    expect(restored.controlsAtTop, isTrue);
    expect(restored.themePreset, HsrThemePreset.amber);
    expect(restored.landscapeMode, isTrue);
    expect(restored.trainHeight, 77);
  });

  test('invalid persisted fields fall back to defaults', () {
    final restored = HsrSettings.fromJson(<String, dynamic>{
      'style': 99,
      'speedLevel': 0,
      'passengerCars': 5000,
      'carWidth': 2,
      'loopCount': 0,
      'themePreset': 'unknown',
      'mute': 'yes',
    });

    expect(restored.style, 1);
    expect(restored.speedLevel, 10);
    expect(restored.passengerCars, 20);
    expect(restored.carWidth, 28);
    expect(restored.loopCount, isNull);
    expect(restored.themePreset, HsrThemePreset.ice);
    expect(restored.mute, isTrue);
    expect(restored.controlsAtTop, isTrue);
    expect(restored.landscapeMode, isFalse);
    expect(restored.trainHeight, 50);
  });

  test('settings use the new defaults', () {
    const defaults = HsrSettings.defaults;
    expect(defaults.mute, isTrue);
    expect(defaults.controlsAtTop, isTrue);
    expect(defaults.themePreset, HsrThemePreset.ice);
    expect(defaults.speedLevel, 10);
    expect(defaults.passengerCars, 20);
    expect(defaults.freightCars, 5);
    expect(defaults.landscapeMode, isFalse);
    expect(defaults.trainHeight, 50);
    expect(defaults.z186, isFalse);
    expect(defaults.loopCount, isNull);
  });

  testWidgets('accepted agreement version is persisted', (tester) async {
    const channel = MethodChannel('com.tomatooyster.hsr/settings');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var storedVersion = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'loadAgreement') {
        return storedVersion;
      }
      if (call.method == 'saveAgreement') {
        storedVersion = call.arguments as int;
        return null;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    expect(await HsrAgreementStore.isAccepted(), isFalse);
    await HsrAgreementStore.saveAccepted();
    expect(storedVersion, 2);
    expect(await HsrAgreementStore.isAccepted(), isTrue);
  });
}
