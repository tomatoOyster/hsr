// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'hsr_agreement.dart';
import 'hsr_agreement_store.dart';
import 'hsr_audio.dart';
import 'hsr_scene.dart';
import 'hsr_settings.dart';
import 'hsr_settings_page.dart';
import 'hsr_settings_store.dart';
import 'hsr_theme.dart';

Future<void> applyHsrOrientation(bool landscape) async {
  try {
    await SystemChrome.setPreferredOrientations(
      landscape
          ? const <DeviceOrientation>[
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const <DeviceOrientation>[DeviceOrientation.portraitUp],
    );
  } catch (_) {
    // Widget tests and non-Android hosts may not support orientation locking.
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final initialSettings = await HsrSettingsStore.load();
  final agreementAccepted = await HsrAgreementStore.isAccepted();
  runApp(
    HsrApp(
      initialSettings: initialSettings,
      agreementAccepted: agreementAccepted,
    ),
  );
}

class HsrApp extends StatefulWidget {
  const HsrApp({
    super.key,
    this.initialSettings = HsrSettings.defaults,
    this.agreementAccepted = false,
  });

  final HsrSettings initialSettings;
  final bool agreementAccepted;

  @override
  State<HsrApp> createState() => _HsrAppState();
}

class _HsrAppState extends State<HsrApp> {
  late HsrSettings _settings;
  late bool _agreementAccepted;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
    _agreementAccepted = widget.agreementAccepted;
    unawaited(applyHsrOrientation(_settings.landscapeMode));
  }

  void _updateSettings(HsrSettings settings) {
    final orientationChanged =
        _settings.landscapeMode != settings.landscapeMode;
    setState(() {
      _settings = settings;
    });
    unawaited(HsrSettingsStore.save(settings));
    if (orientationChanged) {
      unawaited(applyHsrOrientation(settings.landscapeMode));
    }
  }

  void _acceptAgreement() {
    setState(() {
      _agreementAccepted = true;
    });
    unawaited(HsrAgreementStore.saveAccepted());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HSR',
      debugShowCheckedModeBanner: false,
      theme: buildHsrTheme(_settings.themePreset),
      home: HsrPage(
        settings: _settings,
        onSettingsChanged: _updateSettings,
        agreementAccepted: _agreementAccepted,
        onAgreementAccepted: _acceptAgreement,
      ),
    );
  }
}

class HsrPage extends StatefulWidget {
  const HsrPage({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
    required this.agreementAccepted,
    required this.onAgreementAccepted,
  });

  final HsrSettings settings;
  final ValueChanged<HsrSettings> onSettingsChanged;
  final bool agreementAccepted;
  final VoidCallback onAgreementAccepted;

  @override
  State<HsrPage> createState() => _HsrPageState();
}

class _HsrPageState extends State<HsrPage> with WidgetsBindingObserver {
  TextStyle _artStyle(HsrPalette palette) {
    return TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: const <String>['Roboto Mono', 'Courier New'],
      fontSize: 11,
      height: 1.15,
      color: palette.foreground,
      letterSpacing: 0,
    );
  }

  bool _playing = true;
  int _replayToken = 0;
  bool _showingAgreement = false;
  DateTime? _lastReplayTap;
  int _replayTapCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.agreementAccepted) {
      _playing = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showAgreement();
        }
      });
    } else if (!widget.settings.mute) {
      HsrAudio.play();
    }
  }

  Future<void> _showAgreement() async {
    if (_showingAgreement) {
      return;
    }
    _showingAgreement = true;

    final accepted = await showHsrAgreementDialog(context, firstRun: true);
    _showingAgreement = false;
    if (!mounted) {
      return;
    }

    if (accepted == true) {
      setState(() {
        _playing = true;
      });
      widget.onAgreementAccepted();
      if (!widget.settings.mute) {
        HsrAudio.play();
      }
    } else {
      SystemNavigator.pop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HsrAudio.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_playing && !widget.settings.mute) {
        HsrAudio.play();
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      HsrAudio.pause();
    }
  }

  void _togglePlay() {
    setState(() {
      _playing = !_playing;
    });
    if (!widget.settings.mute) {
      if (_playing) {
        HsrAudio.play();
      } else {
        HsrAudio.pause();
      }
    }
  }

  void _replay() {
    const tapWindow = Duration(milliseconds: 700);
    final now = DateTime.now();
    if (_lastReplayTap == null || now.difference(_lastReplayTap!) > tapWindow) {
      _replayTapCount = 0;
    }
    _lastReplayTap = now;
    _replayTapCount++;

    var toggleZ186 = false;
    if (_replayTapCount >= 10) {
      _replayTapCount = 0;
      _lastReplayTap = null;
      toggleZ186 = true;
    }

    setState(() {
      _playing = true;
      _replayToken++;
    });
    if (toggleZ186) {
      widget.onSettingsChanged(
        widget.settings.copyWith(z186: !widget.settings.z186),
      );
    }
    if (!widget.settings.mute) {
      HsrAudio.restart();
    }
  }

  void _toggleMute() {
    final mute = !widget.settings.mute;
    widget.onSettingsChanged(widget.settings.copyWith(mute: mute));
    if (mute) {
      HsrAudio.stop();
    } else if (_playing) {
      HsrAudio.restart();
    }
  }

  Future<void> _openSettings() async {
    final updated = await Navigator.of(context).push<HsrSettings>(
      PageRouteBuilder<HsrSettings>(
        opaque: false,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (BuildContext context, _, _) {
          return HsrSettingsPage(initial: widget.settings);
        },
        transitionsBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
              Widget child,
            ) {
              final curved = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              );
              return FadeTransition(
                opacity: curved,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
                  child: child,
                ),
              );
            },
      ),
    );
    if (!mounted) {
      return;
    }
    if (updated == null) {
      return;
    }

    setState(() {
      _playing = true;
      _replayToken++;
    });
    widget.onSettingsChanged(updated);

    if (updated.mute) {
      HsrAudio.stop();
    } else {
      HsrAudio.restart();
    }
  }

  Widget _buildControlBar(BuildContext context, {required bool atTop}) {
    final palette = widget.settings.themePreset.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(
          top: atTop ? BorderSide.none : BorderSide(color: palette.border),
          bottom: atTop ? BorderSide(color: palette.border) : BorderSide.none,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: <Widget>[
            IconButton(
              tooltip: _playing ? '暂停' : '播放',
              onPressed: _togglePlay,
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            ),
            IconButton(
              tooltip: '重来',
              onPressed: _replay,
              icon: const Icon(Icons.replay),
            ),
            IconButton(
              tooltip: widget.settings.mute ? '取消静音' : '静音',
              onPressed: _toggleMute,
              icon: Icon(
                widget.settings.mute ? Icons.volume_off : Icons.volume_up,
              ),
            ),
            IconButton(
              tooltip: '设置',
              onPressed: _openSettings,
              icon: const Icon(Icons.tune),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final palette = settings.themePreset.palette;
    final artStyle = _artStyle(palette);

    final stage = Expanded(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final layout = _StageLayout.fromConstraints(constraints, artStyle);

          return _AnimationStage(
            key: ValueKey<String>('${layout.cols}x${layout.rows}'),
            cols: layout.cols,
            rows: layout.rows,
            style: settings.style,
            moveRight: settings.moveRight,
            passengerCars: settings.passengerCars,
            freightCars: settings.freightCars,
            speedLevel: settings.speedLevel,
            carWidth: settings.carWidth,
            z186: settings.z186,
            loopCount: settings.loopCount,
            trainHeight: settings.trainHeight,
            playing: _playing,
            replayToken: _replayToken,
            textStyle: artStyle,
            onFinished: () {
              if (mounted) {
                setState(() {
                  _playing = false;
                });
              }
              HsrAudio.stop();
            },
          );
        },
      ),
    );
    final controls = _buildControlBar(context, atTop: settings.controlsAtTop);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: settings.controlsAtTop
              ? <Widget>[controls, stage]
              : <Widget>[stage, controls],
        ),
      ),
    );
  }
}

class _StageLayout {
  const _StageLayout(this.cols, this.rows);

  final int cols;
  final int rows;

  static _StageLayout fromConstraints(
    BoxConstraints constraints,
    TextStyle style,
  ) {
    if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
      return const _StageLayout(80, 24);
    }

    final painter = TextPainter(
      text: TextSpan(text: 'M', style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final charWidth = painter.width;
    final lineHeight = painter.height;
    if (charWidth <= 0 || lineHeight <= 0) {
      return const _StageLayout(80, 24);
    }

    final cols = (constraints.maxWidth / charWidth)
        .floor()
        .clamp(16, 140)
        .toInt();
    final rows = (constraints.maxHeight / lineHeight)
        .floor()
        .clamp(4, 80)
        .toInt();
    return _StageLayout(cols, rows);
  }
}

class _AnimationStage extends StatefulWidget {
  const _AnimationStage({
    super.key,
    required this.cols,
    required this.rows,
    required this.style,
    required this.moveRight,
    required this.passengerCars,
    required this.freightCars,
    required this.speedLevel,
    required this.carWidth,
    required this.z186,
    required this.loopCount,
    required this.trainHeight,
    required this.playing,
    required this.replayToken,
    required this.textStyle,
    required this.onFinished,
  });

  final int cols;
  final int rows;
  final int style;
  final bool moveRight;
  final int passengerCars;
  final int freightCars;
  final int speedLevel;
  final int carWidth;
  final bool z186;
  final int? loopCount;
  final int trainHeight;
  final bool playing;
  final int replayToken;
  final TextStyle textStyle;
  final VoidCallback onFinished;

  @override
  State<_AnimationStage> createState() => _AnimationStageState();
}

class _AnimationStageState extends State<_AnimationStage> {
  late HsrScene _scene;
  final Stopwatch _clock = Stopwatch();
  Timer? _timer;
  int _completedLoops = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _configureScene();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _AnimationStage oldWidget) {
    super.didUpdateWidget(oldWidget);

    final sceneChanged =
        oldWidget.cols != widget.cols ||
        oldWidget.rows != widget.rows ||
        oldWidget.style != widget.style ||
        oldWidget.moveRight != widget.moveRight ||
        oldWidget.passengerCars != widget.passengerCars ||
        oldWidget.freightCars != widget.freightCars ||
        oldWidget.speedLevel != widget.speedLevel ||
        oldWidget.carWidth != widget.carWidth ||
        oldWidget.z186 != widget.z186 ||
        oldWidget.loopCount != widget.loopCount;
    final replayRequested = oldWidget.replayToken != widget.replayToken;

    if (sceneChanged || replayRequested) {
      _configureScene();
    }

    if (oldWidget.playing != widget.playing) {
      if (widget.playing && _finished) {
        _configureScene();
      }
      _syncTimer();
    }
  }

  void _configureScene() {
    _scene = HsrScene(
      width: widget.cols,
      height: widget.rows,
      style: widget.style,
      moveRight: widget.moveRight,
      passengerCars: widget.passengerCars,
      freightCars: widget.freightCars,
      carWidth: widget.carWidth,
      z186: widget.z186,
      speedLevel: widget.speedLevel,
    );
    _completedLoops = 0;
    _finished = false;
    _clock.reset();
    if (widget.playing) {
      _clock.start();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;

    if (!widget.playing) {
      if (_clock.isRunning) {
        _clock.stop();
      }
      return;
    }

    if (!_clock.isRunning) {
      _clock.start();
    }

    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!mounted) {
        return;
      }
      setState(() {});
    });
  }

  String _currentFrame() {
    if (_finished) {
      return _scene.frameAt(_scene.duration);
    }

    var elapsed = _clock.elapsedMicroseconds / 1000000.0;
    if (elapsed >= _scene.duration) {
      _completedLoops++;

      final limit = widget.loopCount;
      if (limit != null && _completedLoops >= limit) {
        _finished = true;
        _timer?.cancel();
        _timer = null;
        _clock.stop();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.onFinished();
          }
        });
        return _scene.frameAt(_scene.duration);
      }

      _clock.reset();
      _clock.start();
      elapsed = 0;
    }
    return _scene.frameAt(elapsed);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = _currentFrame();
    final shiftFraction = (50 - widget.trainHeight) / 50 * 0.4;

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return ClipRect(
            child: Transform.translate(
              offset: Offset(0, constraints.maxHeight * shiftFraction),
              child: Center(
                child: RepaintBoundary(
                  key: const Key('hsrTrainDrawing'),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      frame,
                      style: widget.textStyle,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
