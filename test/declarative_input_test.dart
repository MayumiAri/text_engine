import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/main.dart';

void main() {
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
