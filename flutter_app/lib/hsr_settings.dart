// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'dart:convert';

import 'hsr_engine.dart';
import 'hsr_theme.dart';

class HsrSettings {
  const HsrSettings({
    required this.style,
    required this.moveRight,
    required this.loopCount,
    required this.speedLevel,
    required this.passengerCars,
    required this.freightCars,
    required this.carWidth,
    required this.z186,
    required this.mute,
    required this.controlsAtTop,
    required this.themePreset,
    required this.landscapeMode,
    required this.trainHeight,
  });

  final int style;
  final bool moveRight;

  /// Null means play forever, which is the viewer default. A finite value
  /// matches the CLI's `-x` option.
  final int? loopCount;

  final int speedLevel;
  final int passengerCars;
  final int freightCars;
  final int carWidth;
  final bool z186;

  /// Mirrors the CLI's `-g` switch. The APK defaults to muted.
  final bool mute;
  final bool controlsAtTop;
  final HsrThemePreset themePreset;
  final bool landscapeMode;

  /// Vertical placement of the train in the stage: 0 bottom, 100 top.
  final int trainHeight;

  static const HsrSettings defaults = HsrSettings(
    style: 1,
    moveRight: false,
    loopCount: null,
    speedLevel: 10,
    passengerCars: 20,
    freightCars: 5,
    carWidth: kDefaultCarWidth,
    z186: false,
    mute: true,
    controlsAtTop: true,
    themePreset: HsrThemePreset.ice,
    landscapeMode: false,
    trainHeight: 50,
  );

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'style': style,
      'moveRight': moveRight,
      'loopCount': loopCount,
      'speedLevel': speedLevel,
      'passengerCars': passengerCars,
      'freightCars': freightCars,
      'carWidth': carWidth,
      'z186': z186,
      'mute': mute,
      'controlsAtTop': controlsAtTop,
      'themePreset': themePreset.name,
      'landscapeMode': landscapeMode,
      'trainHeight': trainHeight,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  static HsrSettings fromJsonString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return fromJson(decoded);
      }
    } catch (_) {
      // Corrupt or old data falls back to defaults.
    }
    return defaults;
  }

  static HsrSettings fromJson(Map<String, dynamic> json) {
    final fallback = defaults;

    int intValue(String key, int fallbackValue, int min, int max) {
      final value = json[key];
      if (value is int && value >= min && value <= max) {
        return value;
      }
      return fallbackValue;
    }

    bool boolValue(String key, bool fallbackValue) {
      final value = json[key];
      return value is bool ? value : fallbackValue;
    }

    final rawLoop = json['loopCount'];
    final loopCount = rawLoop is int && rawLoop >= 1 && rawLoop <= kMaxLoopCount
        ? rawLoop
        : null;
    final rawTheme = json['themePreset'];
    final themePreset = rawTheme is String
        ? HsrThemePreset.values.firstWhere(
            (preset) => preset.name == rawTheme,
            orElse: () => fallback.themePreset,
          )
        : fallback.themePreset;

    return HsrSettings(
      style: intValue('style', fallback.style, 1, kStyleCount),
      moveRight: boolValue('moveRight', fallback.moveRight),
      loopCount: loopCount,
      speedLevel: intValue('speedLevel', fallback.speedLevel, 1, 10),
      passengerCars: intValue(
        'passengerCars',
        fallback.passengerCars,
        0,
        kMaxCarsPerType,
      ),
      freightCars: intValue(
        'freightCars',
        fallback.freightCars,
        0,
        kMaxCarsPerType,
      ),
      carWidth: intValue(
        'carWidth',
        fallback.carWidth,
        kMinCarWidth,
        kMaxCarWidth,
      ),
      z186: boolValue('z186', fallback.z186),
      mute: boolValue('mute', fallback.mute),
      controlsAtTop: boolValue('controlsAtTop', fallback.controlsAtTop),
      themePreset: themePreset,
      landscapeMode: boolValue('landscapeMode', fallback.landscapeMode),
      trainHeight: intValue('trainHeight', fallback.trainHeight, 0, 100),
    );
  }

  HsrSettings copyWith({
    bool? z186,
    bool? mute,
    bool? controlsAtTop,
    HsrThemePreset? themePreset,
    bool? landscapeMode,
    int? trainHeight,
  }) {
    return HsrSettings(
      style: style,
      moveRight: moveRight,
      loopCount: loopCount,
      speedLevel: speedLevel,
      passengerCars: passengerCars,
      freightCars: freightCars,
      carWidth: carWidth,
      z186: z186 ?? this.z186,
      mute: mute ?? this.mute,
      controlsAtTop: controlsAtTop ?? this.controlsAtTop,
      themePreset: themePreset ?? this.themePreset,
      landscapeMode: landscapeMode ?? this.landscapeMode,
      trainHeight: trainHeight ?? this.trainHeight,
    );
  }
}
