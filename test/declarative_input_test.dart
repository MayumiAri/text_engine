import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/main.dart';

const _introEventId = 'input_test_intro';

class _InteractiveOpening extends EraModule {
  @override
  String get id => 'interactive_opening';

  @override
  String get name => '开场输入测试';

  @override
  void onRegister(EraEngine engine) {
    engine.registry
      ..registerCharacter(Character(id: 'player', name: '玩家'))
      ..registerEvent(EraEvent(
        id: _introEventId,
        title: '测试开场',
        trigger: EngineLifecycleEvent.onGameStart,
        body: (_) => Sequence([
          ReadInput<String>(
            InputRequest.text(prompt: '输入称呼'),
            onResult: (_, result) => Narrate('你好，${result.value}。'),
          ),
          ReadInput<String>(
            InputRequest.text(prompt: '输入问候'),
            onResult: (_, result) => Narrate('收到 ${result.value}。'),
          ),
        ]),
      ));
  }
}

void main() {
  testWidgets('Delay waits without input and stops on session reset',
      (tester) async {
    final engine = EraEngine();
    addTearDown(engine.dispose);
    const duration = Duration(seconds: 1);
    final first =
        engine.runNode(const Sequence([Delay(duration), Narrate('延时结束')]));
    engine.sendInput(1);
    await tester.pump(const Duration(milliseconds: 999));
    expect(engine.buffer.toPlainText(), isNot(contains('延时结束')));
    await tester.pump(const Duration(milliseconds: 1));
    await first;
    expect(engine.buffer.toPlainText(), contains('延时结束'));

    final old =
        engine.runNode(const Sequence([Delay(duration), Narrate('上一局内容')]));
    final cancelled = expectLater(old, throwsA(isA<Exception>()));
    await engine.start();
    await tester.pump(duration);
    await cancelled;
    expect(engine.buffer.toPlainText(), isNot(contains('上一局内容')));
  });

  testWidgets('an opening event can be reset twice, debugged and replayed',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = InMemorySaveStorage();
    await tester.pumpWidget(EraGameApp(
      initialGame: const GameEntry(
        id: 'interactive_opening',
        title: '开场输入测试',
        subtitle: '',
        description: '',
        createModule: _InteractiveOpening.new,
      ),
      storageBuilder: (_) => storage,
    ));
    await tester.pumpAndSettle();

    Future<void> input(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.textContaining('开始新旅程').first);
    await tester.pumpAndSettle();
    for (final answer in ['上一局', '刚重启的上一局']) {
      expect(find.text('输入称呼'), findsWidgets);
      await input(answer);
      expect(find.text('输入问候'), findsWidgets);
      await tester.tap(find.text('重置本局'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining(answer), findsNothing);
    }
    await input('当前玩家');
    await input('早上好');
    expect(find.textContaining('收到 早上好'), findsOneWidget);
    final original = (await storage.read(SaveManager.autoSaveSlotId))!;
    expect(original.stateJson['triggeredEvents'], contains(_introEventId));

    await tester.tap(find.text('直达测试'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('事件 (1)'));
    await tester.pumpAndSettle();
    expect(find.text('$_introEventId · onGameStart'), findsOneWidget);
    await tester.tap(find.text('试跑事件'));
    await tester.pumpAndSettle();
    await input('试跑玩家');
    expect(find.text('输入问候'), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.f6);
    await tester.pumpAndSettle();
    expect(find.textContaining('试跑玩家'), findsNothing);
    expect(find.text('输入称呼'), findsWidgets);
    await input('重放玩家');
    await input('下次见');
    expect(find.textContaining('收到 下次见'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'typed input validates and ignores old requests after replacement',
      (tester) async {
    final engine = EraEngine();
    addTearDown(engine.dispose);

    final first = engine.readInput(InputRequest.text(
      prompt: '呼号',
      timeout: const Duration(seconds: 1),
      validate: (value) => value.length == 3 ? null : '需要三位呼号。',
    ));
    final stale = engine.activeInput!;
    await tester.pump(const Duration(milliseconds: 400));
    expect(engine.submitTypedInput(stale, '42'), isFalse);
    expect(engine.activeInput, same(stale));
    expect(engine.buffer.toPlainText(), contains('需要三位呼号'));
    expect(engine.submitTypedInput(stale, '042'), isTrue);
    final typed = await first;
    expect(typed.end, InputEnd.submitted);
    expect(typed.value, '042');

    final second = engine.readInput(InputRequest.integer(
      prompt: '频道',
      defaultValue: 3,
      timeout: const Duration(seconds: 2),
      allowCancel: true,
    ));
    final current = engine.activeInput!;
    expect(engine.submitTypedInput(stale, '9'), isFalse);
    engine.cancelTypedInput(stale);
    await tester.pump(const Duration(seconds: 1));
    expect(engine.activeInput, same(current));
    await tester.pump(const Duration(seconds: 1));
    final timed = await second;
    expect(timed.end, InputEnd.timedOut);
    expect(timed.value, 3);

    final third = engine.readInput(InputRequest.integer(
      prompt: '新频道',
      defaultValue: 3,
    ));
    final thirdPrompt = engine.activeInput!;
    engine.cancelTypedInput(thirdPrompt);
    expect(engine.activeInput, same(thirdPrompt));
    expect(engine.submitTypedInput(thirdPrompt, ''), isTrue);
    expect((await third).end, InputEnd.defaulted);

    final last = engine.readInput(InputRequest.text(
      prompt: '新呼号',
      allowCancel: true,
    ));
    engine.cancelTypedInput(engine.activeInput!);
    final cancelled = await last;
    expect(cancelled.end, InputEnd.cancelled);
    expect(cancelled.value, isNull);

    final abandoned = engine.readInput(InputRequest.text(
      prompt: '即将替换的输入',
      timeout: const Duration(milliseconds: 50),
    ));
    final rejected = expectLater(abandoned, throwsA(isA<Exception>()));
    final replacement = engine.readInput(InputRequest.integer(
      prompt: '替换后的输入',
    ));
    await rejected;
    await tester.pump(const Duration(milliseconds: 100));
    expect(engine.activeInput?.text, '替换后的输入');
    expect(engine.submitTypedInput(engine.activeInput!, '8'), isTrue);
    expect((await replacement).value, 8);
  });

  testWidgets('starter beacon uses typed input and settles one declared cost',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final storage = InMemorySaveStorage();

    Future<GameState> savedState() async {
      final record = await storage.read(SaveManager.autoSaveSlotId);
      return GameState()..loadFromJson(record!.stateJson);
    }

    await tester.pumpWidget(EraGameApp(
      initialGame: starterTemplateGame,
      storageBuilder: (_) => storage,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('开始新旅程').first);
    await tester.pumpAndSettle();
    final before = await savedState();
    expect(find.byTooltip('设置电台呼号，在倒计时内选定频道。 · 消耗 体力 40'), findsWidgets);

    Future<void> enter(String value) async {
      await tester.enterText(find.byType(TextField), value);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
    }

    await enter('3');
    await tester.pumpAndSettle();
    await enter('5');
    expect(find.text('呼号必须是三位数字。'), findsOneWidget);
    await enter('007');
    expect(find.textContaining('登记的呼号是 007'), findsOneWidget);
    expect(find.text('取消输入'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();

    expect(find.textContaining('信标自动调到 3 号频道'), findsOneWidget);
    expect(find.textContaining('007，007，信号清楚'), findsOneWidget);
    final after = await savedState();
    expect(after.master.getBase('体力').current,
        before.master.getBase('体力').current - 40);
    expect(after.master.experiences['探索经验'], 10);
    expect(after.turnCount, before.turnCount + 1);
    expect(tester.takeException(), isNull);
  });
}
