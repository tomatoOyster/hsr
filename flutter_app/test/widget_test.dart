// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'package:flutter_test/flutter_test.dart';
import 'package:hsr/main.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpOverlay(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('first launch requires agreement, then starts playback', (
    tester,
  ) async {
    await tester.pumpWidget(const HsrApp());
    await tester.pumpAndSettle();

    expect(find.text('HSR 用户协议'), findsOneWidget);
    expect(find.text('同意并继续'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);

    await tester.tap(find.text('同意并继续'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('HSR 用户协议'), findsNothing);
    expect(find.byIcon(Icons.pause), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('settings page exposes the CLI options', (tester) async {
    await tester.pumpWidget(const HsrApp(agreementAccepted: true));

    expect(find.byIcon(Icons.pause), findsOneWidget);
    expect(find.byIcon(Icons.replay), findsOneWidget);
    expect(find.byIcon(Icons.tune), findsOneWidget);

    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('横屏模式'), findsOneWidget);
    expect(find.text('列车高度'), findsOneWidget);
    expect(find.text('Z186 彩蛋 (-Z186)'), findsNothing);
    expect(find.text('车型 (-y)'), findsOneWidget);
    expect(find.text('反向 (-z)'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await pumpOverlay(tester);

    expect(find.byKey(const Key('passengerCarsField')), findsOneWidget);
    expect(find.byKey(const Key('freightCarsField')), findsOneWidget);
    expect(find.byKey(const Key('carWidthField')), findsOneWidget);
    expect(find.text('无限循环'), findsOneWidget);
    expect(find.text('静音 (-g)'), findsOneWidget);
    expect(find.text('Z186 彩蛋 (-Z186)'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('main and settings fit a phone-sized viewport', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const HsrApp(agreementAccepted: true));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('theme and top control bar apply from settings', (tester) async {
    await tester.pumpWidget(const HsrApp(agreementAccepted: true));
    expect(find.byIcon(Icons.volume_off), findsOneWidget);
    expect(tester.getTopLeft(find.byIcon(Icons.tune)).dy, lessThan(200));

    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);

    await tester.tap(find.text('深海'));
    await pumpOverlay(tester);
    await tester.tap(find.text('矩阵').last);
    await pumpOverlay(tester);
    expect(find.text('矩阵'), findsOneWidget);
    await tester.tap(find.text('控制栏置顶'));
    await tester.pump();
    await tester.tap(find.text('应用'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pumpAndSettle();

    final theme = Theme.of(tester.element(find.byIcon(Icons.tune)));
    expect(theme.colorScheme.surface, const Color(0xFF020B05));
    expect(tester.getTopLeft(find.byIcon(Icons.tune)).dy, greaterThan(500));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ten quick replay taps toggle the hidden Z186 easter egg', (
    tester,
  ) async {
    await tester.pumpWidget(const HsrApp(agreementAccepted: true));
    expect(tester.widget<HsrPage>(find.byType(HsrPage)).settings.z186, isFalse);

    for (var tap = 0; tap < 10; tap++) {
      await tester.tap(find.byIcon(Icons.replay));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(tester.widget<HsrPage>(find.byType(HsrPage)).settings.z186, isTrue);

    for (var tap = 0; tap < 10; tap++) {
      await tester.tap(find.byIcon(Icons.replay));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(tester.widget<HsrPage>(find.byType(HsrPage)).settings.z186, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('landscape mode and train height apply from settings', (
    tester,
  ) async {
    await tester.pumpWidget(const HsrApp(agreementAccepted: true));
    final initialTrainTop = tester
        .getTopLeft(find.byKey(const Key('hsrTrainDrawing')))
        .dy;
    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);

    await tester.tap(find.byKey(const Key('landscapeModeSwitch')));
    await tester.pump();
    final slider = find.byKey(const Key('trainHeightSlider'));
    final rect = tester.getRect(slider);
    await tester.tapAt(Offset(rect.right - rect.width * 0.08, rect.center.dy));
    await tester.pump();
    await tester.tap(find.text('应用'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final page = tester.widget<HsrPage>(find.byType(HsrPage));
    expect(page.settings.landscapeMode, isTrue);
    expect(page.settings.trainHeight, greaterThan(80));
    expect(
      tester.getTopLeft(find.byKey(const Key('hsrTrainDrawing'))).dy,
      lessThan(initialTrainTop),
    );

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('settings can open the user agreement dialog', (tester) async {
    await tester.pumpWidget(const HsrApp(agreementAccepted: true));
    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);

    final verticalScrollable = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('查看用户协议'),
      300,
      scrollable: verticalScrollable,
    );
    await tester.tap(find.text('查看用户协议'));
    await pumpOverlay(tester);

    expect(find.text('HSR 用户协议'), findsOneWidget);
    expect(find.text('关闭'), findsOneWidget);
    expect(find.text('同意并继续'), findsNothing);

    await tester.tap(find.text('关闭'));
    await pumpOverlay(tester);
    expect(find.text('HSR 用户协议'), findsNothing);
    expect(find.text('设置'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('settings apply, persist, and reset car length and loop count', (
    tester,
  ) async {
    await tester.pumpWidget(const HsrApp(agreementAccepted: true));
    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);

    final verticalScrollable = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    final carWidth = find.byKey(const Key('carWidthField'));
    await tester.scrollUntilVisible(
      carWidth,
      200,
      scrollable: verticalScrollable,
    );
    await tester.enterText(carWidth, '40');

    await tester.scrollUntilVisible(
      find.text('无限循环'),
      200,
      scrollable: verticalScrollable,
    );
    await tester.tap(find.text('无限循环'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('loopCountField')), '3');

    await tester.tap(find.text('应用'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('carWidthField')),
      200,
      scrollable: verticalScrollable,
    );
    final widthField = tester.widget<TextFormField>(
      find.byKey(const Key('carWidthField')),
    );
    expect(widthField.controller?.text, '40');
    await tester.scrollUntilVisible(
      find.byKey(const Key('loopCountField')),
      200,
      scrollable: verticalScrollable,
    );
    expect(find.byKey(const Key('loopCountField')), findsOneWidget);

    await tester.tap(find.text('恢复默认'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.tune));
    await pumpOverlay(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('carWidthField')),
      200,
      scrollable: verticalScrollable,
    );
    final resetWidthField = tester.widget<TextFormField>(
      find.byKey(const Key('carWidthField')),
    );
    expect(resetWidthField.controller?.text, '28');
    expect(find.byKey(const Key('loopCountField')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
