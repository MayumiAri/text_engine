import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/main.dart';
import 'package:text_engine/ui/desktop_window.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
      'Windows caption sets up the frame and dispatches its window controls',
      (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('window_manager');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method.startsWith('is') ? false : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    expect(await configureWindowsFrame('ERA 文字游戏'), isTrue);
    final style =
        calls.singleWhere((call) => call.method == 'setTitleBarStyle');
    expect(style.arguments, {
      'titleBarStyle': 'hidden',
      'windowButtonVisibility': false,
    });

    await tester.pumpWidget(const EraGameApp(desktopFrame: true));
    await tester.pumpAndSettle();
    final captionButtons = find.byType(WindowCaptionButton);
    expect(captionButtons, findsNWidgets(3));
    for (var index = 0; index < 3; index++) {
      await tester.tap(captionButtons.at(index));
      await tester.pump();
    }
    expect(calls.map((call) => call.method),
        containsAllInOrder(['minimize', 'maximize', 'close']));
  });

  testWidgets(
      'EraGameApp launches GameLibraryPage, plays Starport Chronicle, and exposes debug toolbar in debug mode',
      (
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

  testWidgets(
      'the Windows command field keeps keyboard focus across actions and targets',
      (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const EraGameApp(initialGame: feiBaFenQianGame),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('开始新旅程').first);
    await tester.pumpAndSettle();

    final input = find.byType(TextField);
    final focus = tester.widget<TextField>(input).focusNode!;
    await tester.tap(input);
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    final feima = find.widgetWithText(ChoiceChip, '飞马');
    expect(find.widgetWithText(ChoiceChip, '李赣'), findsNothing);
    await tester.tap(feima);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(feima).selected, isTrue);
    expect(find.textContaining('带好白粥和迎宾酒'), findsOneWidget);
    expect(focus.hasFocus, isTrue);

    await tester.tap(find.byTooltip('展开快捷行动'));
    await tester.pumpAndSettle();
    final rest = find.widgetWithText(OutlinedButton, '[002] 休整歇息');
    await tester.tap(rest);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);

    tester.testTextInput.enterText('901');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    expect(find.textContaining('公交车上'), findsWidgets);
  });

  testWidgets(
      'Story choices replace the action dock and disable after selection',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(
      const EraGameApp(initialGame: starportChronicleGame),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('开始新旅程').first);
    await tester.pumpAndSettle();

    Future<void> enterCommand(String command) async {
      await tester.enterText(find.byType(TextField), command);
      await tester.pump();
      await tester.tap(find.text('发送'));
      await tester.pumpAndSettle();
    }

    await enterCommand('901');
    await enterCommand('旧观星台');
    expect(find.text('诺拉'), findsOneWidget);
    expect(find.text('输入选项编号'), findsOneWidget);
    expect(find.text('全部'), findsNothing);

    final choiceLabel = find.text('站到粉笔线旁，仔细听回声');
    final choice = find.ancestor(
      of: choiceLabel,
      matching: find.byType(OutlinedButton),
    );
    expect(tester.widget<OutlinedButton>(choice).onPressed, isNotNull);

    tester.view.physicalSize = const Size(1600, 980);
    await tester.pumpAndSettle();
    final widthWithSidebar = tester.getSize(choice).width;
    expect(widthWithSidebar, greaterThan(1000));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('隐藏状态栏'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final midAnimationWidth = tester.getSize(choice).width;
    expect(midAnimationWidth, greaterThan(widthWithSidebar));
    expect(midAnimationWidth, lessThan(widthWithSidebar + 340));
    await tester.pumpAndSettle();
    expect(tester.getSize(choice).width, greaterThan(widthWithSidebar + 300));

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    await tester.tap(find.byTooltip('显示状态栏'));
    await tester.pump();
    expect(tester.getSize(choice).width, closeTo(widthWithSidebar, 1));

    tester.view.physicalSize = const Size(390, 820);
    await tester.pumpAndSettle();
    await tester.ensureVisible(choiceLabel);
    await tester.tap(choiceLabel);
    await tester.pumpAndSettle();

    expect(tester.widget<OutlinedButton>(choice).onPressed, isNull);
    expect(find.textContaining('第二声更轻'), findsOneWidget);
    expect(find.text('全部'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, size) in [
    ('desktop', const Size(1440, 920)),
    ('mobile', const Size(390, 820)),
  ]) {
    testWidgets('Li Gan trial works through the $name game UI', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const EraGameApp(initialGame: feiBaFenQianGame));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('开始新旅程').first);
      await tester.pumpAndSettle();

      Future<void> input(String text) async {
        await tester.enterText(find.byType(TextField), text);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      Future<void> tapOption(String text) async {
        final option = find.text(text).first;
        await tester.ensureVisible(option);
        await tester.tap(option);
        await tester.pumpAndSettle();
      }

      await input('901');
      await input('公交车上');
      await input('901');
      await input('成都 6324 工作室');
      await input('0');
      expect(find.textContaining('你在这里碰见了李赣'), findsOneWidget);
      await input('12');
      await tapOption('跟李赣试播三轮');
      expect(find.text('三轮直播控场'), findsWidgets);
      await tapOption('[1] 正面回应');
      expect(find.textContaining('第 2/3 轮'), findsWidgets);
      await input('2');
      await tapOption('[3] 请李赣救场');

      expect(find.textContaining('我帮你盯着弹幕'), findsOneWidget);
      expect(find.textContaining('这三轮接得稳'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'Mobile narrow viewport (375x812) renders without overflow and opens swipe status drawer from bottom dock',
      (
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
