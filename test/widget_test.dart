import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_grid_quest/app.dart';
import 'package:smart_grid_quest/data/app_state.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('主城展示核心入口并可进入冒险地图', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      SmartGridQuestApp(controller: AppController(preferences)..load()),
    );
    await tester.pumpAndSettle();

    expect(find.text('聪明格'), findsOneWidget);
    expect(find.text('继续闯关'), findsOneWidget);
    expect(find.text('每日一题'), findsOneWidget);
    expect(find.text('自由练习'), findsOneWidget);

    await tester.tap(find.text('冒险地图'));
    await tester.pumpAndSettle();

    expect(find.text('第 1 章 · 加法小岛'), findsOneWidget);
    expect(find.textContaining('1. 贝壳初见'), findsOneWidget);
  });

  testWidgets('首页英雄卡片在 375px 与 430px 宽度下文案不碰徽章', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(preferences)..load();

    for (final width in const [375.0, 430.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(SmartGridQuestApp(controller: controller));
      await tester.pumpAndSettle();

      final copy = tester.getRect(find.byKey(const ValueKey('hero-copy')));
      final compass = tester.getRect(
        find.byKey(const ValueKey('hero-compass')),
      );
      expect(
        copy.right + 12,
        lessThanOrEqualTo(compass.left + 0.1),
        reason: '$width px hero spacing',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('家长设置可以关闭冲突提示', (tester) async {
    final preferences = await SharedPreferences.getInstance();
    final controller = AppController(preferences)..load();
    await tester.pumpWidget(SmartGridQuestApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.emoji_events_rounded));
    await tester.pumpAndSettle();

    expect(find.text('成就与家长设置'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('行列冲突提示'),
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(find.text('行列冲突提示'), findsOneWidget);
    await tester.tap(find.widgetWithText(SwitchListTile, '行列冲突提示'));
    await tester.pumpAndSettle();

    expect(controller.settings.conflictHints, isFalse);
  });

  testWidgets('核心游戏页支持选格、数字输入、草稿与撤销', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      SmartGridQuestApp(controller: AppController(preferences)..load()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('继续闯关'));
    await tester.pumpAndSettle();

    expect(find.text('贝壳初见'), findsOneWidget);
    expect(find.byKey(const ValueKey('number-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('cell-0-0')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cell-0-0')));
    await tester.tap(find.byKey(const ValueKey('number-1')));
    await tester.pump();
    await tester.tap(find.text('草稿'));
    await tester.tap(find.byKey(const ValueKey('number-2')));
    await tester.pump();
    await tester.tap(find.text('撤销'));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
