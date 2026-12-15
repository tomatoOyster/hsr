// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

// Pure-Dart renderer shared with the Flutter viewer.
// Extracted from ../hsr.dart; keep art and layout in sync with the CLI.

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

Train buildHsrTrain({
  required int availableWidth,
  required int style,
  required bool moveRight,
  required bool z186,
  required int passengerCars,
  required int freightCars,
  required int carWidth,
}) {
  return _makeTrain(
    availableWidth,
    style,
    moveRight,
    z186,
    passengerCars,
    freightCars,
    carWidth,
  );
}

String renderHsrFrame({
  required int width,
  required int height,
  required Train train,
  required int trainX,
  required double elapsed,
  required bool moveRight,
  required bool z186,
  required double columnsPerSecond,
}) {
  return _renderFrame(
    width,
    height,
    train,
    trainX,
    elapsed,
    moveRight,
    z186,
    columnsPerSecond,
  );
}

String compactHsrArt(int width, bool moveRight, bool z186) {
  return _compactArt(width, moveRight, z186);
}

int hsrStyleMinWidth(int style) {
  return _styleMinWidth(style);
}

int hsrStyleMinHeight(int style) {
  return _styleMinHeight(style);
}
