import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('EraGameApp launches GameLibraryPage, plays Starport Chronicle, and updates persistent summary', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const EraGameApp());
    await tester.pumpAndSettle();

    // 游戏库主页应展示两款已装配游戏
    expect(find.text('ERA 游戏库'), findsOneWidget);
    expect(find.text('星港纪事'), findsOneWidget);
    expect(find.text('新游开发模板'), findsOneWidget);

    // 点击「星港纪事」的进入游戏按钮
    await tester.tap(find.text('进入游戏').first);
    await tester.pumpAndSettle();

    // 标题画面应展示游戏标题与开始按钮
    expect(find.text('星港纪事'), findsWidgets);
    expect(find.textContaining('开始新旅程'), findsWidgets);

    // 开始新旅程进入主场景并自动写入持久化自动存档
    await tester.tap(find.textContaining('开始新旅程').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('林砚'), findsWidgets);
    expect(find.textContaining('艾莉亚'), findsWidgets);

    // 点击顶栏「游戏库」返回主页，确认持久化进度与「继续上次旅程」横幅出现
    await tester.tap(find.text('游戏库'));
    await tester.pumpAndSettle();

    expect(find.text('ERA 游戏库'), findsOneWidget);
    expect(find.textContaining('继续上次旅程 · 星港纪事'), findsOneWidget);
    expect(find.text('继续自动存档'), findsWidgets);
  });

  testWidgets('EraGameApp supports direct single-game launch via initialGame', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const EraGameApp(initialGame: starterTemplateGame),
    );
    await tester.pumpAndSettle();

    expect(find.text('新游开发模板'), findsWidgets);
    expect(find.text('游戏库'), findsNothing);
    expect(find.textContaining('开始新旅程'), findsWidgets);
  });
}
