// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'hsr_agreement.dart';
import 'hsr_engine.dart';
import 'hsr_settings.dart';
import 'hsr_theme.dart';

class HsrSettingsPage extends StatefulWidget {
  const HsrSettingsPage({super.key, required this.initial});

  final HsrSettings initial;

  @override
  State<HsrSettingsPage> createState() => _HsrSettingsPageState();
}

class _HsrSettingsPageState extends State<HsrSettingsPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _passengerController;
  late final TextEditingController _freightController;
  late final TextEditingController _carWidthController;
  late final TextEditingController _loopController;

  late int _style;
  late bool _moveRight;
  late int _speedLevel;
  late bool _infiniteLoop;
  late bool _z186;
  late bool _mute;
  late bool _controlsAtTop;
  late HsrThemePreset _themePreset;
  late bool _landscapeMode;
  late int _trainHeight;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _style = initial.style;
    _moveRight = initial.moveRight;
    _speedLevel = initial.speedLevel;
    _infiniteLoop = initial.loopCount == null;
    _z186 = initial.z186;
    _mute = initial.mute;
    _controlsAtTop = initial.controlsAtTop;
    _themePreset = initial.themePreset;
    _landscapeMode = initial.landscapeMode;
    _trainHeight = initial.trainHeight;
    _passengerController = TextEditingController(
      text: '${initial.passengerCars}',
    );
    _freightController = TextEditingController(text: '${initial.freightCars}');
    _carWidthController = TextEditingController(text: '${initial.carWidth}');
    _loopController = TextEditingController(text: '${initial.loopCount ?? 1}');
  }

  @override
  void dispose() {
    _passengerController.dispose();
    _freightController.dispose();
    _carWidthController.dispose();
    _loopController.dispose();
    super.dispose();
  }

  String? _validateRange(String? value, int min, int max) {
    final text = value?.trim() ?? '';
    final parsed = int.tryParse(text);
    if (parsed == null) {
      return '请输入数字';
    }
    if (parsed < min || parsed > max) {
      return '范围 $min–$max';
    }
    return null;
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  Widget _numberField({
    Key? key,
    required TextEditingController controller,
    required String label,
    required String suffix,
    required int min,
    required int max,
    bool enabled = true,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        key: key,
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
        ],
        decoration: InputDecoration(labelText: label, suffixText: suffix),
        validator:
            validator ?? (String? value) => _validateRange(value, min, max),
      ),
    );
  }

  void _apply() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final loopCount = _infiniteLoop
        ? null
        : int.parse(_loopController.text.trim());

    Navigator.of(context).pop(
      HsrSettings(
        style: _style,
        moveRight: _moveRight,
        loopCount: loopCount,
        speedLevel: _speedLevel,
        passengerCars: int.parse(_passengerController.text.trim()),
        freightCars: int.parse(_freightController.text.trim()),
        carWidth: int.parse(_carWidthController.text.trim()),
        z186: _z186,
        mute: _mute,
        controlsAtTop: _controlsAtTop,
        themePreset: _themePreset,
        landscapeMode: _landscapeMode,
        trainHeight: _trainHeight,
      ),
    );
  }

  void _resetDefaults() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(HsrSettings.defaults);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = theme.colorScheme.surface;
    const radius = 30.0;

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        Color.lerp(
                          background,
                          Colors.white,
                          0.08,
                        )!.withValues(alpha: 0.44),
                        background.withValues(alpha: 0.36),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 10, 4),
                        child: Row(
                          children: <Widget>[
                            IconButton(
                              tooltip: '返回',
                              onPressed: () {
                                Navigator.of(context).pop();
                              },
                              icon: const Icon(Icons.arrow_back),
                            ),
                            Expanded(
                              child: Text(
                                '设置',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _resetDefaults,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                minimumSize: const Size(0, 40),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('恢复默认'),
                            ),
                            TextButton(
                              onPressed: _apply,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                minimumSize: const Size(0, 40),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('应用'),
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: theme.colorScheme.outline.withValues(alpha: 0.3),
                      ),
                      Expanded(
                        child: Form(
                          key: _formKey,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
                            children: <Widget>[
                              _sectionTitle(context, '界面'),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('主题'),
                                trailing: DropdownButton<HsrThemePreset>(
                                  value: _themePreset,
                                  dropdownColor: Theme.of(context)
                                      .colorScheme
                                      .surface,
                                  items: <DropdownMenuItem<HsrThemePreset>>[
                                    for (final preset in HsrThemePreset.values)
                                      DropdownMenuItem<HsrThemePreset>(
                                        value: preset,
                                        child: Text(preset.label),
                                      ),
                                  ],
                                  onChanged: (HsrThemePreset? value) {
                                    if (value != null) {
                                      setState(() {
                                        _themePreset = value;
                                      });
                                    }
                                  },
                                ),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('控制栏置顶'),
                                subtitle: const Text('关闭时保持在默认底部'),
                                value: _controlsAtTop,
                                onChanged: (bool value) {
                                  setState(() {
                                    _controlsAtTop = value;
                                  });
                                },
                              ),
                              SwitchListTile(
                                key: const Key('landscapeModeSwitch'),
                                contentPadding: EdgeInsets.zero,
                                title: const Text('横屏模式'),
                                subtitle: const Text('关闭时保持竖屏'),
                                value: _landscapeMode,
                                onChanged: (bool value) {
                                  setState(() {
                                    _landscapeMode = value;
                                  });
                                },
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('列车高度'),
                                subtitle: const Text('0 最低，100 最高'),
                                trailing: Text('$_trainHeight'),
                              ),
                              Slider(
                                key: const Key('trainHeightSlider'),
                                value: _trainHeight.toDouble(),
                                min: 0,
                                max: 100,
                                divisions: 100,
                                label: '$_trainHeight',
                                onChanged: (double value) {
                                  setState(() {
                                    _trainHeight = value.round();
                                  });
                                },
                              ),
                              _sectionTitle(context, '车型与方向'),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('车型 (-y)'),
                                trailing: DropdownButton<int>(
                                  value: _style,
                                  dropdownColor: Theme.of(context)
                                      .colorScheme
                                      .surface,
                                  items: <DropdownMenuItem<int>>[
                                    for (
                                      var style = 1;
                                      style <= kStyleCount;
                                      style++
                                    )
                                      DropdownMenuItem<int>(
                                        value: style,
                                        child: Text('$style'),
                                      ),
                                  ],
                                  onChanged: (int? value) {
                                    if (value != null) {
                                      setState(() {
                                        _style = value;
                                      });
                                    }
                                  },
                                ),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('反向 (-z)'),
                                value: _moveRight,
                                onChanged: (bool value) {
                                  setState(() {
                                    _moveRight = value;
                                  });
                                },
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('速度 (-d)'),
                                trailing: Text('$_speedLevel'),
                              ),
                              Slider(
                                value: _speedLevel.toDouble(),
                                min: 1,
                                max: 10,
                                divisions: 9,
                                label: '$_speedLevel',
                                onChanged: (double value) {
                                  setState(() {
                                    _speedLevel = value.round();
                                  });
                                },
                              ),
                              _sectionTitle(context, '车厢'),
                              _numberField(
                                key: const Key('passengerCarsField'),
                                controller: _passengerController,
                                label: '客车数量 (-c)',
                                suffix: '节',
                                min: 0,
                                max: kMaxCarsPerType,
                              ),
                              _numberField(
                                key: const Key('freightCarsField'),
                                controller: _freightController,
                                label: '货车数量 (-hc)',
                                suffix: '节',
                                min: 0,
                                max: kMaxCarsPerType,
                              ),
                              _numberField(
                                key: const Key('carWidthField'),
                                controller: _carWidthController,
                                label: '车厢长度 (-cl)',
                                suffix: '列',
                                min: kMinCarWidth,
                                max: kMaxCarWidth,
                              ),
                              _sectionTitle(context, '播放'),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('无限循环'),
                                subtitle: const Text('关闭后可设置循环次数 (-x)'),
                                value: _infiniteLoop,
                                onChanged: (bool value) {
                                  setState(() {
                                    _infiniteLoop = value;
                                  });
                                },
                              ),
                              if (!_infiniteLoop)
                                _numberField(
                                  key: const Key('loopCountField'),
                                  controller: _loopController,
                                  label: '循环次数 (-x)',
                                  suffix: '次',
                                  min: 1,
                                  max: kMaxLoopCount,
                                ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('静音 (-g)'),
                                subtitle: const Text('关闭高铁环境音'),
                                value: _mute,
                                onChanged: (bool value) {
                                  setState(() {
                                    _mute = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 8),
                              const ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.volume_up),
                                title: Text('音效来源'),
                                subtitle: Text(
                                  'High-speed train (passage) #2\n'
                                  'Joseph Sardin / BigSoundBank · CC0 1.0',
                                ),
                              ),
                              const SizedBox(height: 8),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.description_outlined),
                                title: const Text('查看用户协议'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  showHsrAgreementDialog(context);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
