// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'package:flutter/services.dart';

import 'hsr_settings.dart';

/// Android SharedPreferences bridge for persistent app settings.
class HsrSettingsStore {
  HsrSettingsStore._();

  static const MethodChannel _channel = MethodChannel(
    'com.tomatooyster.hsr/settings',
  );

  static Future<HsrSettings> load() async {
    try {
      final raw = await _channel.invokeMethod<String>('load');
      if (raw != null && raw.isNotEmpty) {
        return HsrSettings.fromJsonString(raw);
      }
    } on MissingPluginException {
      // Desktop/tests do not have the Android persistence bridge.
    } catch (_) {
      // Fall back to defaults if persisted data is unreadable.
    }
    return HsrSettings.defaults;
  }

  static Future<void> save(HsrSettings settings) async {
    try {
      await _channel.invokeMethod<void>('save', settings.toJsonString());
    } on MissingPluginException {
      // Nothing to persist on non-Android hosts.
    } catch (_) {
      // Settings should still work for the current session even if saving fails.
    }
  }
}
