// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

// hsr - a tiny ASCII high-speed train for the terminal.
//
// Dart port of hsr.cpp. It has the same command-line options and the same
// animation output. Only the Dart standard library is used.
//
//   dart run hsr.dart
//   hsr -y 2 -x 3 -c 2 -hc 2 -d 8 -z

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

const int kStyleCount = 4;
const int kDefaultCarWidth = 28;
const int kMinCarWidth = 8;
const int kMaxCarWidth = 999;
const int kCouplerWidth = 2;
const int kMaxCarsPerType = 999;
const int kMaxLoopCount = 1000000000;
const double kBaseColumnsPerSecond = 34.0;

class Train {
  Train(this.rows, this.width, {this.hasPantograph = false, this.pantoX = 0});

  List<String> rows;
  int width;
  bool hasPantograph;
  int pantoX;

  factory Train.empty() => Train(<String>[], 0);
}

List<List<String>> _blankGrid(int width, int height) {
  return List<List<String>>.generate(
    height,
    (_) => List<String>.filled(width, ' '),
  );
}

void _putText(List<List<String>> grid, int y, int x, String text) {
  if (y < 0 || y >= grid.length || text.isEmpty) {
    return;
  }

  var startX = x;
  var offset = 0;
  if (startX < 0) {
    offset = -startX;
    startX = 0;
    if (offset >= text.length) {
      return;
    }
  }

  final width = grid[y].length;
  if (startX >= width) {
    return;
  }

  final count = math.min(text.length - offset, width - startX);
  for (var i = 0; i < count; i++) {
    final ch = text[offset + i];
    if (ch != ' ') {
      grid[y][startX + i] = ch;
    }
  }
}

List<String> _joinGrid(List<List<String>> grid) {
  return grid.map((row) => row.join()).toList();
}

String _makeLowerLip(int width) {
  return '(${'_' * (width - 3)}|';
}

void _addWheelGroups(
  List<List<String>> rows,
  int y,
  int width,
  String glyph,
  int step,
) {
  var lastX = -1000;
  for (var x = 4; x + glyph.length <= width - 2; x += step) {
    _putText(rows, y, x, glyph);
    lastX = x;
  }
  final rearX = width - 6 - glyph.length;
  if (rearX > lastX + glyph.length + 4) {
    _putText(rows, y, rearX, glyph);
  }
}

void _addRoofEquipment(
  List<List<String>> rows,
  int startX,
  int step,
  int width,
) {
  for (var x = startX; x + 3 <= width - 2; x += step) {
    _putText(rows, 0, x, '[=]');
  }
}

void _addBaseDoors(
  List<List<String>> rows,
  int rowA,
  int rowB,
  int firstX,
  int width,
) {
  for (var x = firstX; x + 1 < width - 1; x += 21) {
    _putText(rows, rowA, x, '||');
    _putText(rows, rowB, x, '||');
  }
}

Train _makeStyle1(int availableWidth, bool z186) {
  // Original HSR silhouette. The renderer adds its pantograph and catenary.
  var windows = (availableWidth - 22) ~/ 7;
  windows = math.max(1, math.min(windows, 14));

  final width = 22 + windows * 7;
  final rows = _blankGrid(width, 7);

  for (var y = 1; y <= 5; y++) {
    rows[y][width - 1] = '|';
  }

  _putText(rows, 0, 22, '_' * (width - 23));
  _putText(rows, 1, 17, '____/');
  _putText(rows, 2, 12, '____/');
  _putText(rows, 3, 7, '____/');
  _putText(rows, 4, 2, '__/');
  _addRoofEquipment(rows, 30, 28, width);
  _putText(rows, 5, 1, _makeLowerLip(width));

  for (var i = 0; i < windows; i++) {
    _putText(rows, 1, 24 + i * 7, '[==]');
  }
  _putText(rows, 2, 18, '[==]');
  _addBaseDoors(rows, 2, 3, 28, width);

  _putText(rows, 4, 5, '-' * (width - 6));
  _putText(rows, 4, 2, 'oo');
  _putText(rows, 4, width ~/ 2 - (z186 ? 5 : 4), z186 ? '[Z186]' : '[HSR]');

  _addWheelGroups(rows, 6, width, '(@)  (@)', 20);

  final train = Train(_joinGrid(rows), width);
  if (width >= 40) {
    train.hasPantograph = true;
    train.pantoX = 22 + (width - 22) ~/ 2;
  }
  return train;
}

Train _makeStyle2(int availableWidth) {
  // CR400AF-inspired: sharper nose, wide cab glazing, bold livery band.
  var windows = (availableWidth - 32) ~/ 7;
  windows = math.max(1, math.min(windows, 14));

  final width = 32 + windows * 7;
  final rows = _blankGrid(width, 7);

  for (var y = 1; y <= 5; y++) {
    rows[y][width - 1] = '|';
  }

  _putText(rows, 0, 24, '_' * (width - 25));
  _putText(rows, 1, 18, '_____/');
  _putText(rows, 2, 13, '____/');
  _putText(rows, 3, 8, '____/');
  _putText(rows, 4, 4, '___/');
  _addRoofEquipment(rows, 32, 28, width);
  _putText(rows, 5, 1, _makeLowerLip(width));

  _putText(rows, 1, 26, '[====]');
  for (var i = 0; i < windows; i++) {
    _putText(rows, 1, 34 + i * 7, '[==]');
  }
  _addBaseDoors(rows, 2, 3, 38, width);
  _putText(rows, 4, 9, '=' * (width - 10));
  _putText(rows, 4, 4, 'oo');

  _addWheelGroups(rows, 6, width, 'O=O', 18);
  return Train(_joinGrid(rows), width);
}

Train _makeStyle3(int availableWidth) {
  // CRH380A / E5-inspired: a very long, low nose.
  var windows = (availableWidth - 36) ~/ 7;
  windows = math.max(1, math.min(windows, 14));

  final width = 36 + windows * 7;
  final rows = _blankGrid(width, 7);

  for (var y = 1; y <= 5; y++) {
    rows[y][width - 1] = '|';
  }

  _putText(rows, 0, 30, '_' * (width - 31));
  _putText(rows, 1, 24, '______/');
  _putText(rows, 2, 18, '______/');
  _putText(rows, 3, 12, '_____/');
  _putText(rows, 4, 6, '____/');
  _addRoofEquipment(rows, 38, 28, width);
  _putText(rows, 5, 1, _makeLowerLip(width));

  for (var i = 0; i < windows; i++) {
    _putText(rows, 1, 38 + i * 7, '[==]');
  }
  _putText(rows, 2, 26, '[==]');
  _addBaseDoors(rows, 2, 3, 42, width);
  _putText(rows, 4, 11, '-' * (width - 12));
  _putText(rows, 4, 6, 'oo');

  _addWheelGroups(rows, 6, width, '(@)  (@)', 20);
  return Train(_joinGrid(rows), width);
}

Train _makeStyle4(int availableWidth) {
  // TGV Duplex-inspired: a tall body with two rows of windows.
  var windows = (availableWidth - 26) ~/ 7;
  windows = math.max(1, math.min(windows, 14));

  final width = 26 + windows * 7;
  final rows = _blankGrid(width, 9);

  for (var y = 1; y <= 7; y++) {
    rows[y][width - 1] = '|';
  }

  _putText(rows, 0, 22, '_' * (width - 23));
  _putText(rows, 1, 18, '____/');
  _putText(rows, 2, 14, '____/');
  _putText(rows, 3, 10, '____/');
  _putText(rows, 4, 6, '____/');
  _putText(rows, 5, 3, '__/');
  _putText(rows, 6, 1, '__/');
  _addRoofEquipment(rows, 30, 28, width);

  _putText(rows, 7, 0, '(${'_' * (width - 2)}|');

  for (var i = 0; i < windows; i++) {
    _putText(rows, 1, 28 + i * 7, '[==]');
    _putText(rows, 4, 28 + i * 7, '[==]');
  }
  _putText(rows, 2, 20, '[==]');
  _addBaseDoors(rows, 2, 5, 32, width);
  _putText(rows, 3, 15, '-' * (width - 16));
  _putText(rows, 6, 5, '-' * (width - 6));
  _putText(rows, 6, 1, 'oo');

  _addWheelGroups(rows, 8, width, '(@)  (@)', 20);
  return Train(_joinGrid(rows), width);
}

String _makeCarBodyRow(int width, String fill) {
  return '|${fill * (width - 2)}|';
}

String _makePassengerWindowRow(int width) {
  final row = List<String>.filled(width, ' ');
  row[0] = '|';
  row[width - 1] = '|';

  // Keep the old 14-column car's two-window layout while spreading more
  // windows evenly across longer cars.
  final windows = (width - 2) ~/ 6;
  final leftover = width - windows * 6;
  var x = 1 + leftover ~/ 2;
  for (var i = 0; i < windows; i++) {
    row[x] = '[';
    row[x + 1] = '=';
    row[x + 2] = '=';
    row[x + 3] = ']';
    x += 6;
  }
  return row.join();
}

String _makeCarWheelsRow(int width) {
  final row = List<String>.filled(width, ' ');
  const glyph = '(@)  (@)';

  void place(int x) {
    if (x >= 0 && x + glyph.length <= row.length) {
      for (var i = 0; i < glyph.length; i++) {
        row[x + i] = glyph[i];
      }
    }
  }

  if (width >= 24) {
    place(3);
    place(width - 11);
  } else if (width >= glyph.length) {
    place((width - glyph.length) ~/ 2);
  }
  return row.join();
}

String _makeCarRoof(int width) {
  final roof = List<String>.filled(width, '_');
  if (width >= 14) {
    final x = (width - 3) ~/ 2;
    roof[x] = '[';
    roof[x + 1] = '=';
    roof[x + 2] = ']';
  }
  return roof.join();
}

List<String> _makePassengerCar(int height, int carWidth) {
  final roof = _makeCarRoof(carWidth);
  final windowRow = _makePassengerWindowRow(carWidth);
  final wallRow = _makeCarBodyRow(carWidth, ' ');
  final dashRow = _makeCarBodyRow(carWidth, '-');
  final stripeRow = _makeCarBodyRow(carWidth, '=');
  final lowerRow = _makeCarBodyRow(carWidth, '_');
  final wheelsRow = _makeCarWheelsRow(carWidth);
  var doorRow = wallRow;
  if (carWidth >= 20) {
    doorRow = doorRow
        .replaceRange(2, 4, '||')
        .replaceRange(carWidth - 4, carWidth - 2, '||');
  }

  if (height == 9) {
    return <String>[
      roof,
      windowRow,
      doorRow,
      dashRow,
      windowRow,
      doorRow,
      stripeRow,
      lowerRow,
      wheelsRow,
    ];
  }
  return <String>[
    roof,
    windowRow,
    doorRow,
    doorRow,
    stripeRow,
    lowerRow,
    wheelsRow,
  ];
}

List<String> _makeFreightCar(int height, int carWidth) {
  final roof = _makeCarRoof(carWidth);
  final cargo = List<String>.filled(carWidth - 4, '#');
  for (var i = 4; i + 1 < cargo.length; i += 5) {
    cargo[i] = '|';
  }
  final cargoRow = '| ${cargo.join()} |';
  final stripeRow = _makeCarBodyRow(carWidth, '=');
  final lowerRow = _makeCarBodyRow(carWidth, '_');
  final wheelsRow = _makeCarWheelsRow(carWidth);

  if (height == 9) {
    return <String>[
      roof,
      cargoRow,
      cargoRow,
      cargoRow,
      cargoRow,
      cargoRow,
      stripeRow,
      lowerRow,
      wheelsRow,
    ];
  }
  return <String>[
    roof,
    cargoRow,
    cargoRow,
    cargoRow,
    stripeRow,
    lowerRow,
    wheelsRow,
  ];
}

void _appendCars(
  Train train,
  int passengerCars,
  int freightCars,
  int carWidth,
) {
  if (passengerCars <= 0 && freightCars <= 0) {
    return;
  }

  final height = train.rows.length;
  final baseWidth = train.width;
  final carCount = passengerCars + freightCars;
  final finalWidth = baseWidth + carCount * (kCouplerWidth + carWidth);
  final rows = List<List<String>>.generate(
    height,
    (_) => List<String>.filled(finalWidth, ' '),
  );

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < baseWidth; x++) {
      rows[y][x] = train.rows[y][x];
    }
  }

  final passenger = _makePassengerCar(height, carWidth);
  final freight = _makeFreightCar(height, carWidth);
  var x = baseWidth;
  for (var i = 0; i < carCount; i++) {
    final car = i < passengerCars ? passenger : freight;

    rows[height - 3][x] = '=';
    rows[height - 3][x + 1] = '=';
    rows[height - 2][x] = '_';
    rows[height - 2][x + 1] = '_';
    x += kCouplerWidth;

    for (var y = 0; y < height; y++) {
      for (var j = 0; j < carWidth; j++) {
        rows[y][x + j] = car[y][j];
      }
    }
    x += carWidth;
  }

  train.rows = _joinGrid(rows);
  train.width = finalWidth;
}

String _mirrorRow(String row) {
  var result = row.split('').reversed.join();

  // These glyphs are not palindromes. Restore the readable form after
  // reversing the geometry.
  result = result.replaceAll(']==[', '[==]');
  result = result.replaceAll(']====[', '[====]');
  result = result.replaceAll(')@(', '(@)');
  result = result.replaceAll(']RSH[', '[HSR]');
  result = result.replaceAll(']681Z[', '[Z186]');
  result = result.replaceAll(']=[', '[=]');
  result = result.replaceAll('/', '\\');
  return result;
}

int _styleMinWidth(int style) {
  switch (style) {
    case 2:
      return 41;
    case 3:
      return 45;
    case 4:
      return 35;
    case 1:
    default:
      return 31;
  }
}

int _styleMinHeight(int style) {
  return style == 4 ? 10 : 8;
}

String _styleName(int style) {
  switch (style) {
    case 2:
      return 'CR400AF-style';
    case 3:
      return 'CRH380A/E5-style';
    case 4:
      return 'TGV Duplex-style';
    case 1:
    default:
      return 'streamliner';
  }
}

Train _makeTrain(
  int availableWidth,
  int style,
  bool moveRight,
  bool z186,
  int passengerCars,
  int freightCars,
  int carWidth,
) {
  Train train;
  if (style == 2) {
    train = _makeStyle2(availableWidth);
  } else if (style == 3) {
    train = _makeStyle3(availableWidth);
  } else if (style == 4) {
    train = _makeStyle4(availableWidth);
  } else {
    train = _makeStyle1(availableWidth, z186);
  }

  _appendCars(train, passengerCars, freightCars, carWidth);

  if (moveRight) {
    train.rows = train.rows.map(_mirrorRow).toList();
    if (train.hasPantograph) {
      train.pantoX = train.width - 1 - train.pantoX;
    }
  }
  return train;
}

String _compactArt(int width, bool moveRight, bool z186) {
  final badge = z186 ? 'Z186' : 'HSR';
  if (width >= 24) {
    return moveRight ? '===[ $badge ]==>' : '<==[ $badge ]===';
  }
  return moveRight ? '==[$badge]==>' : '<==[$badge]==';
}

class Canvas {
  Canvas(this.width, this.height)
    : rows = List<List<String>>.generate(
        height,
        (_) => List<String>.filled(width, ' '),
      );

  final int width;
  final int height;
  final List<List<String>> rows;

  void put(int y, int x, String text, {bool opaque = false}) {
    if (y < 0 || y >= height || text.isEmpty) {
      return;
    }

    var startX = x;
    var offset = 0;
    if (startX < 0) {
      offset = -startX;
      startX = 0;
      if (offset >= text.length) {
        return;
      }
    }
    if (startX >= width) {
      return;
    }

    final count = math.min(text.length - offset, width - startX);
    for (var i = 0; i < count; i++) {
      final ch = text[offset + i];
      if (opaque || ch != ' ') {
        rows[y][startX + i] = ch;
      }
    }
  }

  void horizontalLine(int y, String ch) {
    if (y >= 0 && y < height) {
      rows[y] = List<String>.filled(width, ch);
    }
  }

  String str() {
    return rows.map((row) => row.join()).join('\n');
  }
}

class _SpeedLayer {
  const _SpeedLayer(
    this.above,
    this.spacing,
    this.baseLength,
    this.ch,
    this.shift,
  );

  final int above;
  final int spacing;
  final int baseLength;
  final String ch;
  final int shift;
}

const List<_SpeedLayer> _speedLayers = <_SpeedLayer>[
  _SpeedLayer(2, 19, 4, '-', 0),
  _SpeedLayer(4, 27, 5, '-', 9),
  _SpeedLayer(6, 37, 4, '_', 21),
];

void _drawSpeedLines(
  Canvas canvas,
  int trainY,
  int width,
  double scroll,
  bool moveRight,
  int extraAbove,
) {
  for (var i = 0; i < _speedLayers.length; i++) {
    final layer = _speedLayers[i];
    final y = trainY - layer.above - extraAbove;
    if (y < 0) {
      continue;
    }

    final period = layer.spacing;
    var offset = ((scroll * (1.4 + 0.25 * i)) % period).toInt();
    offset = (offset + layer.shift) % period;
    final start = moveRight ? offset : -offset;
    for (var x = start; x < width; x += period) {
      canvas.put(y, x, layer.ch * layer.baseLength);
    }
  }
}

String _renderFrame(
  int width,
  int height,
  Train train,
  int trainX,
  double elapsed,
  bool moveRight,
  bool z186,
  double columnsPerSecond,
) {
  final canvas = Canvas(width, height);

  if (train.width == 0) {
    final art = _compactArt(width, moveRight, z186);
    final y = math.max(0, height ~/ 2 - 1);
    canvas.put(y, trainX, art);
    canvas.horizontalLine(math.min(height - 1, y + 1), '=');
    return canvas.str();
  }

  final bodyHeight = train.rows.length;
  final railY = math.max(bodyHeight, math.min(height - 3, (height * 4) ~/ 5));
  final bodyY = railY - bodyHeight;
  final power = train.hasPantograph && bodyY >= 2;
  final wireY = bodyY - 2;

  canvas.horizontalLine(railY, '=');

  if (power) {
    canvas.horizontalLine(wireY, '-');
    for (var mast = 14; mast < width; mast += 46) {
      canvas.put(wireY, mast, '+');
      for (var y = wireY + 1; y < railY; y++) {
        canvas.put(y, mast, '|');
      }
    }
  }

  _drawSpeedLines(
    canvas,
    bodyY,
    width,
    elapsed * columnsPerSecond,
    moveRight,
    power ? 3 : 0,
  );

  if (!moveRight) {
    if (trainX > 4 && bodyY + 2 < height) {
      final ahead = math.min(9, trainX - 2);
      canvas.put(bodyY + 2, trainX - ahead - 2, '-' * ahead);
      if (bodyY + 4 < height) {
        canvas.put(bodyY + 4, trainX - ahead ~/ 2 - 5, '-' * (ahead ~/ 2));
      }
    }
    if (trainX + train.width + 2 < width && bodyY + 2 < height) {
      final behind = math.min(9, width - (trainX + train.width + 2));
      canvas.put(bodyY + 2, trainX + train.width + 2, '-' * behind);
    }
  } else {
    final noseX = trainX + train.width - 1;
    if (noseX + 4 < width && bodyY + 2 < height) {
      final ahead = math.min(9, width - noseX - 3);
      canvas.put(bodyY + 2, noseX + 2, '-' * ahead);
      if (bodyY + 4 < height) {
        canvas.put(bodyY + 4, noseX + 5, '-' * (ahead ~/ 2));
      }
    }
    if (trainX > 4 && bodyY + 2 < height) {
      final behind = math.min(9, trainX - 2);
      canvas.put(bodyY + 2, trainX - behind - 2, '-' * behind);
    }
  }

  for (var y = 0; y < train.rows.length; y++) {
    canvas.put(bodyY + y, trainX, train.rows[y], opaque: true);
  }

  if (power) {
    final cx = trainX + train.pantoX;
    canvas.put(wireY, cx - 3, '======');
    canvas.put(wireY + 1, cx - 3, '/    \\');
    canvas.put(bodyY, cx - 5, '__/____\\__');
  }

  return canvas.str();
}

int _envInt(String name, int fallback) {
  final value = Platform.environment[name];
  if (value == null || value.isEmpty) {
    return fallback;
  }
  final parsed = int.tryParse(value);
  if (parsed == null || parsed <= 0) {
    return fallback;
  }
  return math.min(parsed, 1000);
}

class Terminal {
  bool _active = false;
  bool _interactive = false;
  bool _rawSaved = false;
  bool _oldEcho = false;
  bool _oldLine = false;
  int width = 80;
  int height = 24;

  bool get interactive => _interactive;

  Future<bool> _write(String text) async {
    try {
      stdout.write(text);
      await stdout.flush();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> start() async {
    var hasTty = false;
    var ansi = false;
    try {
      hasTty = stdout.hasTerminal;
      if (hasTty) {
        ansi = stdout.supportsAnsiEscapes;
      }
    } catch (_) {
      hasTty = false;
    }

    // POSIX terminals are ANSI-capable in practice. On Windows require the
    // terminal to report VT support; otherwise fall back to plain frames.
    _interactive = hasTty && (!Platform.isWindows || ansi);
    updateSize();

    if (_interactive) {
      _enterRawMode();
      await _write('\x1b[?1049h\x1b[?25l\x1b[?7l\x1b[2J\x1b[H');
    }
    _active = true;
  }

  void _enterRawMode() {
    try {
      if (!stdin.hasTerminal) {
        return;
      }
      _oldEcho = stdin.echoMode;
      _oldLine = stdin.lineMode;
      stdin.echoMode = false;
      stdin.lineMode = false;
      _rawSaved = true;
    } catch (_) {
      _rawSaved = false;
    }
  }

  void _leaveRawMode() {
    if (!_rawSaved) {
      return;
    }
    try {
      stdin.lineMode = _oldLine;
      stdin.echoMode = _oldEcho;
    } catch (_) {
      // The terminal may already be gone.
    }
    _rawSaved = false;
  }

  Future<void> stop() async {
    if (!_active) {
      return;
    }
    if (_interactive) {
      await _write('\x1b[?25h\x1b[?7h\x1b[2J\x1b[H\x1b[?1049l');
    }
    _leaveRawMode();
    _active = false;
  }

  void updateSize() {
    var w = 0;
    var h = 0;
    if (stdout.hasTerminal) {
      try {
        w = stdout.terminalColumns;
        h = stdout.terminalLines;
      } catch (_) {
        w = 0;
        h = 0;
      }
    }
    if (w <= 0 || h <= 0) {
      w = _envInt('COLUMNS', 80);
      h = _envInt('LINES', 24);
    }
    width = math.max(16, math.min(w, 500));
    height = math.max(4, math.min(h, 200));
  }

  Future<void> clearScreen() async {
    if (!_interactive) {
      return;
    }
    await _write('\x1b[2J\x1b[H');
  }

  Future<bool> present(String frame) async {
    if (!_interactive) {
      return _write('$frame\n');
    }

    final out = StringBuffer('\x1b[H');
    for (var i = 0; i < frame.length; i++) {
      final ch = frame[i];
      if (ch == '\n') {
        out.write('\r');
      }
      out.write(ch);
    }
    return _write(out.toString());
  }
}

class _StopFlag {
  bool value = false;
}

List<StreamSubscription<ProcessSignal>> _installSignalHandlers(_StopFlag stop) {
  final subscriptions = <StreamSubscription<ProcessSignal>>[];

  void add(ProcessSignal signal) {
    try {
      final subscription = signal.watch().listen((_) {
        stop.value = true;
      }, onError: (Object error, StackTrace stackTrace) {});
      subscriptions.add(subscription);
    } catch (_) {
      // Signal not available on this platform.
    }
  }

  add(ProcessSignal.sigint);
  add(ProcessSignal.sigterm);
  add(ProcessSignal.sighup);
  return subscriptions;
}

int? _parseIntInRange(String value, int minimum, int maximum) {
  // Match C++ strtol + full-string validation: leading ASCII whitespace and
  // an optional sign are allowed, but trailing characters (including
  // whitespace) are not. Dart's int.tryParse alone accepts trailing spaces.
  if (!RegExp(r'^[ \t\n\v\f\r]*[+-]?[0-9]+$').hasMatch(value)) {
    return null;
  }
  final parsed = int.tryParse(value);
  if (parsed == null || parsed < minimum || parsed > maximum) {
    return null;
  }
  return parsed;
}

void _printUsage() {
  stderr.writeln(
    'usage: hsr [-z] [-y STYLE] [-x COUNT] [-c COUNT] [-hc COUNT] [-cl LENGTH] [-d 1..10] [-g]',
  );
  stderr.writeln(
    'styles: 1=${_styleName(1)}, 2=${_styleName(2)}, '
    '3=${_styleName(3)}, 4=${_styleName(4)}',
  );
}

Future<void> main(List<String> args) async {
  var moveRight = false;
  var z186 = false;
  var style = 1;
  var loopCount = 1;
  var speedLevel = 5;
  var passengerCars = 0;
  var freightCars = 0;
  var carWidth = kDefaultCarWidth;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '-z') {
      moveRight = true;
    } else if (arg == '-Z186') {
      // Easter egg: replace the [HSR] badge with [Z186].
      z186 = true;
    } else if (arg == '-y') {
      if (i + 1 >= args.length) {
        stderr.writeln('hsr: -y requires a style number');
        _printUsage();
        exitCode = 2;
        return;
      }
      final value = _parseIntInRange(args[++i], 1, kStyleCount);
      if (value == null) {
        stderr.writeln('hsr: style must be between 1 and $kStyleCount');
        _printUsage();
        exitCode = 2;
        return;
      }
      style = value;
    } else if (arg == '-x') {
      if (i + 1 >= args.length) {
        stderr.writeln('hsr: -x requires a loop count');
        _printUsage();
        exitCode = 2;
        return;
      }
      final value = _parseIntInRange(args[++i], 1, kMaxLoopCount);
      if (value == null) {
        stderr.writeln('hsr: loop count must be between 1 and $kMaxLoopCount');
        _printUsage();
        exitCode = 2;
        return;
      }
      loopCount = value;
    } else if (arg == '-d') {
      if (i + 1 >= args.length) {
        stderr.writeln('hsr: -d requires a speed');
        _printUsage();
        exitCode = 2;
        return;
      }
      final value = _parseIntInRange(args[++i], 1, 10);
      if (value == null) {
        stderr.writeln('hsr: speed must be between 1 and 10');
        _printUsage();
        exitCode = 2;
        return;
      }
      speedLevel = value;
    } else if (arg == '-c') {
      if (i + 1 >= args.length) {
        stderr.writeln('hsr: -c requires a passenger car count');
        _printUsage();
        exitCode = 2;
        return;
      }
      final value = _parseIntInRange(args[++i], 0, kMaxCarsPerType);
      if (value == null) {
        stderr.writeln(
          'hsr: passenger car count must be between 0 and $kMaxCarsPerType',
        );
        _printUsage();
        exitCode = 2;
        return;
      }
      passengerCars = value;
    } else if (arg == '-hc') {
      if (i + 1 >= args.length) {
        stderr.writeln('hsr: -hc requires a freight car count');
        _printUsage();
        exitCode = 2;
        return;
      }
      final value = _parseIntInRange(args[++i], 0, kMaxCarsPerType);
      if (value == null) {
        stderr.writeln(
          'hsr: freight car count must be between 0 and $kMaxCarsPerType',
        );
        _printUsage();
        exitCode = 2;
        return;
      }
      freightCars = value;
    } else if (arg == '-cl') {
      if (i + 1 >= args.length) {
        stderr.writeln('hsr: -cl requires a car length');
        _printUsage();
        exitCode = 2;
        return;
      }
      final value = _parseIntInRange(args[++i], kMinCarWidth, kMaxCarWidth);
      if (value == null) {
        stderr.writeln(
          'hsr: car length must be between $kMinCarWidth and $kMaxCarWidth',
        );
        _printUsage();
        exitCode = 2;
        return;
      }
      carWidth = value;
    } else if (arg == '-g') {
      // Reserved mute switch. Audio output is not implemented.
    } else {
      stderr.writeln("hsr: unknown option '$arg'");
      _printUsage();
      exitCode = 2;
      return;
    }
  }

  final stop = _StopFlag();
  final signalSubscriptions = _installSignalHandlers(stop);
  final terminal = Terminal();
  await terminal.start();

  try {
    if (!stop.value) {
      final columnsPerSecond = kBaseColumnsPerSecond * speedLevel / 5.0;
      var completedLoops = 0;
      var firstRun = true;
      var outputFailed = false;

      while (!stop.value && !outputFailed && completedLoops < loopCount) {
        if (!firstRun) {
          await terminal.clearScreen();
          await Future<void>.delayed(const Duration(milliseconds: 180));
          if (stop.value) {
            break;
          }
        }
        firstRun = false;

        final runWatch = Stopwatch()..start();
        var nextFrameUs = 0;
        var lastWidth = -1;
        var lastHeight = -1;
        var train = Train.empty();
        var duration = 1.0;

        while (!stop.value && !outputFailed) {
          terminal.updateSize();
          final width = terminal.width;
          final height = terminal.height;

          if (width != lastWidth || height != lastHeight) {
            if (lastWidth >= 0) {
              await terminal.clearScreen();
            }
            if (width >= _styleMinWidth(style) &&
                height >= _styleMinHeight(style)) {
              train = _makeTrain(
                width - 2,
                style,
                moveRight,
                z186,
                passengerCars,
                freightCars,
                carWidth,
              );
            } else {
              train = Train.empty();
            }
            lastWidth = width;
            lastHeight = height;

            final trainWidth = train.width > 0
                ? train.width
                : _compactArt(width, moveRight, z186).length;
            duration = (width + trainWidth) / columnsPerSecond;
            nextFrameUs = runWatch.elapsedMicroseconds;
          }

          final elapsed = runWatch.elapsedMicroseconds / 1000000.0;
          if (elapsed >= duration) {
            break;
          }

          final progress = math.max(0.0, math.min(elapsed / duration, 1.0));
          final activeTrainWidth = train.width > 0
              ? train.width
              : _compactArt(width, moveRight, z186).length;
          final travel = width + activeTrainWidth;
          final trainX = moveRight
              ? -(activeTrainWidth - 1.0) + progress * travel
              : (width - 1) - progress * travel;

          final frame = _renderFrame(
            width,
            height,
            train,
            trainX.round(),
            elapsed,
            moveRight,
            z186,
            columnsPerSecond,
          );
          if (!await terminal.present(frame)) {
            outputFailed = true;
            break;
          }

          nextFrameUs += 33000;
          final nowUs = runWatch.elapsedMicroseconds;
          if (nextFrameUs < nowUs) {
            nextFrameUs = nowUs;
          }
          final waitUs = nextFrameUs - nowUs;
          if (waitUs > 0) {
            await Future<void>.delayed(Duration(microseconds: waitUs));
          }
        }

        if (stop.value || outputFailed) {
          break;
        }
        completedLoops++;
      }
    }
  } finally {
    await terminal.stop();
    for (final subscription in signalSubscriptions) {
      await subscription.cancel();
    }
  }

  exitCode = stop.value ? 130 : 0;
}
