// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'package:flutter/services.dart';

/// Android-only bridge to the bundled Shinkansen sound.
///
/// The method channel is implemented by MainActivity using MediaPlayer. Keep
/// the calls no-ops when running in tests or on a platform without the channel.
class HsrAudio {
  HsrAudio._();

  static const MethodChannel _channel = MethodChannel(
    'com.tomatooyster.hsr/audio',
  );

  static Future<void> play() => _invoke('play');
  static Future<void> pause() => _invoke('pause');
  static Future<void> restart() => _invoke('restart');
  static Future<void> stop() => _invoke('stop');

  static Future<void> _invoke(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // Widget tests and non-Android hosts have no audio bridge.
    } catch (_) {
      // Audio should never interrupt the animation.
    }
  }
}
