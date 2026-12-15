// Copyright (c) 2026 Zavier.
// Part of the HSR Flutter Android app. Licensed under CC BY-NC 4.0. See LICENSE-DART.

package com.tomatooyster.hsr;

import android.content.SharedPreferences;
import android.media.MediaPlayer;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private static final String AUDIO_CHANNEL = "com.tomatooyster.hsr/audio";
    private static final String SETTINGS_CHANNEL = "com.tomatooyster.hsr/settings";
    private static final String PREFS_NAME = "hsr_settings";
    private static final String SETTINGS_KEY = "settings_json";
    private static final String AGREEMENT_KEY = "agreement_accepted_version";

    private MediaPlayer player;

    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                AUDIO_CHANNEL
        ).setMethodCallHandler((call, result) -> {
            switch (call.method) {
                case "play":
                    playAudio();
                    result.success(null);
                    break;
                case "pause":
                    pauseAudio();
                    result.success(null);
                    break;
                case "restart":
                    restartAudio();
                    result.success(null);
                    break;
                case "stop":
                    stopAudio();
                    result.success(null);
                    break;
                default:
                    result.notImplemented();
                    break;
            }
        });

        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                SETTINGS_CHANNEL
        ).setMethodCallHandler((call, result) -> {
            SharedPreferences preferences = getSharedPreferences(
                    PREFS_NAME,
                    MODE_PRIVATE
            );
            switch (call.method) {
                case "load":
                    result.success(preferences.getString(SETTINGS_KEY, null));
                    break;
                case "save":
                    if (call.arguments instanceof String) {
                        preferences.edit()
                                .putString(SETTINGS_KEY, (String) call.arguments)
                                .apply();
                        result.success(null);
                    } else {
                        result.error(
                                "INVALID_ARGUMENT",
                                "Expected settings JSON string",
                                null
                        );
                    }
                    break;
                case "loadAgreement":
                    result.success(preferences.getInt(AGREEMENT_KEY, 0));
                    break;
                case "saveAgreement":
                    if (call.arguments instanceof Number) {
                        preferences.edit()
                                .putInt(
                                        AGREEMENT_KEY,
                                        ((Number) call.arguments).intValue()
                                )
                                .apply();
                        result.success(null);
                    } else {
                        result.error(
                                "INVALID_ARGUMENT",
                                "Expected agreement version number",
                                null
                        );
                    }
                    break;
                default:
                    result.notImplemented();
                    break;
            }
        });
    }

    private void ensurePlayer() {
        if (player != null) {
            return;
        }
        try {
            player = MediaPlayer.create(getApplicationContext(), R.raw.hsr_train);
            if (player != null) {
                player.setLooping(true);
                player.setVolume(1.0f, 1.0f);
            }
        } catch (Exception exception) {
            player = null;
        }
    }

    private void playAudio() {
        ensurePlayer();
        if (player == null) {
            return;
        }
        try {
            if (player.isPlaying()) {
                return;
            }
            if (player.getCurrentPosition() >= player.getDuration() - 100) {
                player.seekTo(0);
            }
            player.start();
        } catch (Exception exception) {
            // Audio is optional; ignore playback failures.
        }
    }

    private void pauseAudio() {
        if (player == null) {
            return;
        }
        try {
            if (player.isPlaying()) {
                player.pause();
            }
        } catch (Exception exception) {
            // Audio is optional; ignore playback failures.
        }
    }

    private void restartAudio() {
        ensurePlayer();
        if (player == null) {
            return;
        }
        try {
            player.seekTo(0);
            if (!player.isPlaying()) {
                player.start();
            }
        } catch (Exception exception) {
            // Audio is optional; ignore playback failures.
        }
    }

    private void stopAudio() {
        if (player == null) {
            return;
        }
        try {
            if (player.isPlaying()) {
                player.pause();
            }
            player.seekTo(0);
        } catch (Exception exception) {
            // Audio is optional; ignore playback failures.
        }
    }

    @Override
    protected void onDestroy() {
        if (player != null) {
            try {
                player.release();
            } catch (Exception exception) {
                // Nothing to release.
            }
            player = null;
        }
        super.onDestroy();
    }
}
