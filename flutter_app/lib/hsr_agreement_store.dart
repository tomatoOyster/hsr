// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'package:flutter/services.dart';

import 'hsr_agreement.dart';

/// Android SharedPreferences bridge for the first-run agreement.
class HsrAgreementStore {
  HsrAgreementStore._();

  static const MethodChannel _channel = MethodChannel(
    'com.tomatooyster.hsr/settings',
  );

  static Future<bool> isAccepted() async {
    try {
      final acceptedVersion = await _channel.invokeMethod<int>('loadAgreement');
      return (acceptedVersion ?? 0) >= kAgreementVersion;
    } on MissingPluginException {
      // Widget tests have no Android persistence bridge.
    } catch (_) {
      // Unreadable consent data should show the agreement again.
    }
    return false;
  }

  static Future<void> saveAccepted() async {
    try {
      await _channel.invokeMethod<void>('saveAgreement', kAgreementVersion);
    } on MissingPluginException {
      // Nothing to persist in tests.
    } catch (_) {
      // The current session can continue even if saving fails.
    }
  }
}
