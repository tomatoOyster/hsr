# HSR Flutter viewer

A Flutter text playback interface for the hsr ASCII train animation. It is
written in Dart and does not use the C++ implementation or Termux. Audio is
implemented with the Android MediaPlayer bridge in `MainActivity.java`.

## Controls

The main screen has play/pause, replay, mute, and a settings button. The
settings screen exposes the command-line options plus display preferences:

The settings screen is a translucent "liquid glass" panel over the live train
animation. Opening it keeps the animation and sound running behind the blurred
backdrop; returning without applying leaves the current settings unchanged.

| Setting | CLI flag | Range / default |
|---|---|---|
| Theme | — | 经典 / 矩阵 / 琥珀 / 深海 / 赤红; default 深海 |
| Control bar position | — | top by default; optionally bottom |
| Landscape mode | — | portrait by default; optionally locked landscape |
| Train height | — | 0–100, default 50 (50 centered) |
| Style | `-y` | 1–4, default 1 |
| Direction | `-z` | left / right |
| Speed | `-d` | 1–10, default 10 |
| Passenger cars | `-c` | 0–999, default 20 |
| Freight cars | `-hc` | 0–999, default 5 |
| Car length | `-cl` | 8–999, default 28 |
| Loop count | `-x` | 1–1,000,000,000; the UI defaults to infinite loop |
| Sound | `-g` | off (muted) by default; the mute button/switch toggles it |

The APK uses the automatic compact fallback on small screens. Sound starts
muted; use the main mute button or the `-g` switch to enable it.

The `列车高度` slider moves the rendered train vertically within its stage
(0 = lowest, 100 = highest, 50 = centered). It does not change the ASCII art
content or font size.

The settings app bar has `恢复默认` next to `应用`. It immediately applies the
default settings (theme 深海, control bar on top, speed 10, 20 passenger cars,
5 freight cars, mute, and the other defaults) and returns to the player.

The Z186 easter egg is no longer shown in settings. Toggle it by quickly
tapping the control-bar `重来` button ten times (each tap within 0.7 seconds).

All settings (including quick mute changes) are saved to Android
SharedPreferences and restored after the app restarts. Corrupt or unknown
saved fields fall back to their defaults.

On the first launch, a non-dismissible HSR user-agreement dialog is shown.
Accepting it stores the agreement version in SharedPreferences and starts
playback; later launches skip the dialog. Declining exits the app, and the
dialog appears again on the next launch. Increase `kAgreementVersion` in
`lib/hsr_agreement.dart` if the agreement is changed materially.

The bottom of the settings list has `查看用户协议`; it opens the same agreement
in a read-only dialog with a `关闭` button.

Audio source and license: see [AUDIO_CREDITS.md](AUDIO_CREDITS.md).

## License

The HSR Dart/Flutter code is licensed under Creative Commons
Attribution-NonCommercial 4.0 International (CC BY-NC 4.0). See
[`LICENSE-DART`](../LICENSE-DART) and [`LICENSING.md`](../LICENSING.md) in the
repository root. Third-party components and the bundled sound retain their own
licenses.

## Run

```sh
flutter pub get
flutter run
```

## Build an APK

```sh
flutter build apk --release --split-per-abi
```

Outputs in `build/app/outputs/flutter-apk/`:

- `app-armeabi-v7a-release.apk`
- `app-arm64-v8a-release.apk`
- `app-x86_64-release.apk`
