// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'hsr_engine.dart';

/// A single train run at a fixed terminal-like grid size.
///
/// The scene owns the train geometry and timing; the UI only asks for a frame
/// at a given number of elapsed seconds.
class HsrScene {
  HsrScene({
    required this.width,
    required this.height,
    required this.style,
    required this.moveRight,
    required this.passengerCars,
    required this.freightCars,
    required this.speedLevel,
    required this.z186,
    this.carWidth = kDefaultCarWidth,
  }) : columnsPerSecond = kBaseColumnsPerSecond * speedLevel / 5.0 {
    if (width >= hsrStyleMinWidth(style) &&
        height >= hsrStyleMinHeight(style)) {
      train = buildHsrTrain(
        availableWidth: width - 2,
        style: style,
        moveRight: moveRight,
        z186: z186,
        passengerCars: passengerCars,
        freightCars: freightCars,
        carWidth: carWidth,
      );
    } else {
      train = Train.empty();
    }

    activeTrainWidth = train.width > 0
        ? train.width
        : compactHsrArt(width, moveRight, z186).length;
    duration = (width + activeTrainWidth) / columnsPerSecond;
  }

  final int width;
  final int height;
  final int style;
  final bool moveRight;
  final int passengerCars;
  final int freightCars;
  final int speedLevel;
  final bool z186;
  final int carWidth;
  final double columnsPerSecond;

  late final Train train;
  late final int activeTrainWidth;
  late final double duration;

  String frameAt(double seconds) {
    final progress = (seconds / duration).clamp(0.0, 1.0).toDouble();
    final travel = width + activeTrainWidth;
    final trainX = moveRight
        ? -(activeTrainWidth - 1.0) + progress * travel
        : (width - 1) - progress * travel;

    return renderHsrFrame(
      width: width,
      height: height,
      train: train,
      trainX: trainX.round(),
      elapsed: seconds,
      moveRight: moveRight,
      z186: z186,
      columnsPerSecond: columnsPerSecond,
    );
  }
}
