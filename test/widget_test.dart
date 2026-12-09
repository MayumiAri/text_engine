import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('EraGameApp launches GameLibraryPage, plays Starport Chronicle, and exposes debug toolbar in debug mode', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const EraGameApp());
    await tester.pumpAndSettle();

    // 游戏库主页应展示已装配游戏
    expect(find.text('ERA 游戏库'), findsOneWidget);
    expect(find.text('星港纪事'), findsOneWidget);
    expect(find.text('新游开发模板'), findsOneWidget);

    // 点击「星港纪事」的进入游戏按钮
    await tester.tap(find.text('进入游戏').first);
    await tester.pumpAndSettle();

    // 调试模式下应可见开发者调试工具栏与顶栏「调试」开关
    expect(find.text('热刷新 (F5)'), findsOneWidget);
    expect(find.text('直达测试'), findsOneWidget);
    expect(find.text('数值速调'), findsOneWidget);

    // 标题画面应展示游戏标题与开始按钮
    expect(find.text('星港纪事'), findsWidgets);
    expect(find.textContaining('开始新旅程'), findsWidgets);

    // 开始新旅程进入主场景并自动写入持久化自动存档
    await tester.tap(find.textContaining('开始新旅程').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('林砚'), findsWidgets);
    expect(find.textContaining('艾莉亚'), findsWidgets);

    // 点击「热刷新 (F5)」应立即更新热重载计数反馈
    await tester.tap(find.text('热刷新 (F5)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('热重载 #1'), findsOneWidget);

    // 打开「回看」剧情历史弹窗并确认正常展示后关闭
    expect(find.text('回看'), findsOneWidget);
    await tester.tap(find.text('回看'));
    await tester.pumpAndSettle();
    expect(find.text('剧情回看记录'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    // 打开「直达测试」弹窗并确认可见剧情/指令/地点分栏
    await tester.tap(find.text('直达测试'));
    await tester.pumpAndSettle();
    expect(find.text('开发直达测试'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();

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

  testWidgets('Mobile narrow viewport (375x812) renders without overflow and opens swipe status drawer from bottom dock', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const EraGameApp(initialGame: feiBaFenQianGame),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('飞爸坟前'), findsWidgets);

    // 进入主场景，渲染包含多条 BarSpan 数值条的终端与移动端底部拇指交互区
    await tester.tap(find.textContaining('开始新旅程').first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('回看'), findsOneWidget);
    expect(find.text('状态'), findsOneWidget);
    expect(find.text('存档'), findsOneWidget);
    expect(find.text('发送'), findsOneWidget);

    // 点击底部拇指区「状态」打开右侧滑出抽屉
    await tester.tap(find.text('状态'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('角色与属性'), findsOneWidget);
    expect(find.textContaining('张顺飞'), findsWidgets);
  });
}
