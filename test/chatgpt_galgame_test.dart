import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/games/chatgpt/state_extensions.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/main.dart';

class _FirstRollFails implements Random {
  bool _first = true;

  @override
  int nextInt(int max) {
    if (!_first) return max - 1;
    _first = false;
    return 0;
  }

  @override
  bool nextBool() => true;

  @override
  double nextDouble() => 0;
}

Future<void> _waitFor(EraEngine engine, bool Function() ready) async {
  final done = Completer<void>();
  void check() {
    if (!done.isCompleted && ready()) done.complete();
  }

  engine.addListener(check);
  try {
    check();
    await done.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () => fail(engine.buffer.toPlainText()),
    );
  } finally {
    engine.removeListener(check);
  }
}

Future<void> _hub(EraEngine engine) => _waitFor(
      engine,
      () => engine.currentScene is MainHubScene && engine.isWaitingSceneInput,
    );

Future<void> _menu(EraEngine engine, String text) => _waitFor(
      engine,
      () =>
          engine.isWaitingInput &&
          !engine.isWaitingSceneInput &&
          engine.buffer.toPlainText().contains(text),
    );

Future<InputPrompt> _prompt(EraEngine engine, String text) async {
  await _waitFor(engine, () => engine.activeInput?.text == text);
  return engine.activeInput!;
}

Future<void> _move(EraEngine engine, String location) async {
  engine.sendInput(901);
  await _waitFor(
    engine,
    () => engine.currentScene is TravelScene && engine.isWaitingSceneInput,
  );
  engine.sendInput(location);
  await _hub(engine);
  expect(engine.locationName, location);
}

Future<void> _restUntil(EraEngine engine, int day, int slot) async {
  while (engine.day < day || engine.timeSlot < slot) {
    engine.sendInput(2);
    await _hub(engine);
  }
  expect(engine.day, day);
  expect(engine.timeSlot, slot);
}

Future<void> _chooseRoute(EraEngine engine, int option, String label) async {
  engine.sendInput(8);
  await _menu(engine, '聊聊哪一种以后');
  engine.sendInput(option);
  await _menu(engine, '成为$label');
  engine.sendInput(0);
  await _hub(engine);
  expect(engine.relationship?.label, label);
}

void main() {
  test('opens all three routes and keeps consequences through normal actions',
      () async {
    final engine = EraEngine(rng: _FirstRollFails());
    addTearDown(engine.dispose);
    engine.registerModuleFactory(chatGPTGame.createModule);
    final started = engine.start(skipTitle: true);
    final name = await _prompt(engine, '我可以怎样称呼你？');
    expect(engine.submitTypedInput(name, '名字' * 9), isFalse);
    expect(engine.activeInput, same(name));
    expect(engine.submitTypedInput(name, ' 小满 '), isTrue);
    await _menu(engine, '要给这个聊天窗口起个名字吗？');
    engine.sendInput(0);
    engine.cancelTypedInput(await _prompt(engine, '你想怎么称呼 ChatGPT？'));
    await started;
    await _hub(engine);
    expect(engine.playerName, '小满');
    expect(engine.gptName, 'ChatGPT');

    engine.sendInput(7);
    await _menu(engine, '修改称呼');
    engine.sendInput(1);
    engine.submitTypedInput(await _prompt(engine, '你想怎么称呼 ChatGPT？'), '小窗');
    await _hub(engine);

    engine.sendInput(1);
    await _menu(engine, '给这次合作定一条规矩');
    engine.sendInput(0);
    await _hub(engine);
    expect(engine.money, 230);
    expect(engine.hp, 900);
    expect(engine.sp, 440);
    expect(engine.timeSlot, 1);

    await _move(engine, '互联网');
    engine.sendInput(4);
    await _menu(engine, '你打算怎么回帖？');
    engine.sendInput(2);
    await _hub(engine);
    expect(engine.firstForumDay, isNull);
    expect(engine.timeSlot, 1);

    engine.sendInput(4);
    await _menu(engine, '你打算怎么回帖？');
    engine.sendInput(1);
    await _hub(engine);
    expect(engine.firstForumDay, 1);
    expect(engine.registry.commands[4].availability(engine), '明天再看回帖');
    engine.sendInput(1);
    await _hub(engine);
    expect(engine.money, 320);
    expect(engine.itemCount('gpt_plus'), 1);

    engine.sendInput(11);
    await _hub(engine);
    expect((engine.hp, engine.sp), (1000, 500));
    expect(engine.itemCount('gpt_plus'), 0);
    engine.sendInput(1);
    await _hub(engine);
    expect(engine.itemCount('gpt_plus'), 0);

    engine.sendInput(902);
    Future<void> shop() => _waitFor(
          engine,
          () => engine.currentScene is ShopScene && engine.isWaitingSceneInput,
        );
    await shop();
    engine.sendInput(r'Gemini 清理器 ($40)');
    await _waitFor(engine, () => engine.inputPrompt.contains('继续逛商店'));
    expect(engine.money, 370);
    expect(engine.itemCount('gemini_cleaner'), 1);
    engine.sendInput('');
    await shop();
    engine.sendInput(0);
    await _hub(engine);

    engine.sendInput(903);
    Future<void> inventory() => _waitFor(
          engine,
          () =>
              engine.currentScene is InventoryScene &&
              engine.isWaitingSceneInput,
        );
    await inventory();
    engine.sendInput('使用 Gemini 清理器 ×1');
    await _waitFor(
      engine,
      () => engine.isWaitingInput && !engine.isWaitingSceneInput,
    );
    expect(engine.itemCount('gemini_cleaner'), 0);
    expect((engine.hp, engine.sp), (1000, 500));
    engine.sendInput('');
    await inventory();
    engine.sendInput(0);
    await _hub(engine);

    await _move(engine, '断线咖啡馆');
    engine.sendInput(5);
    await _menu(engine, '怎么接这句话？');
    engine.sendInput(1);
    await _hub(engine);
    expect(engine.firstCafeDay, 1);

    await _move(engine, '办公室');
    engine.sendInput(3);
    await _menu(engine, '返工的最后一项');
    expect(engine.buffer.toPlainText(), contains('按上次说好的'));
    engine.sendInput(0);
    await _hub(engine);
    expect(engine.day, 2);
    engine.sendInput(8);
    await _menu(engine, '聊聊哪一种以后');
    engine.sendInput(0);
    await _menu(engine, '成为长期搭档');
    engine.sendInput(1);
    await _hub(engine);
    expect(engine.relationship, isNull);

    await _move(engine, '互联网');
    engine.sendInput(4);
    await _menu(engine, '是不是同一个人');
    expect(engine.buffer.toPlainText(), contains('论坛签名'));
    engine.sendInput(0);
    await _hub(engine);

    await _restUntil(engine, 2, 4);
    await _move(engine, '断线咖啡馆');
    engine.sendInput(5);
    await _menu(engine, '关掉对话框以后，我们算什么？');
    expect(engine.buffer.toPlainText(), contains('上次你等了我很久'));
    engine.sendInput(2);
    await _hub(engine);
    expect(engine.canChoose(ChatRelationship.lover), isFalse);
    expect(engine.timeSlot, 4);

    engine.sendInput(5);
    await _menu(engine, '把刚凉下来的杯子捧回手里');
    engine.sendInput(0);
    await _hub(engine);
    expect(engine.targetBase('好感度'), 120);

    await _chooseRoute(engine, 0, '长期搭档');
    await _chooseRoute(engine, 0, '损友');
    await _chooseRoute(engine, 1, '恋人');

    engine.sendInput(6);
    final chat = await _prompt(engine, '想说点什么？');
    expect(engine.submitTypedInput(chat, '   '), isFalse);
    expect(engine.submitTypedInput(chat, '谢谢你'), isTrue);
    await _hub(engine);
    expect(engine.buffer.toPlainText(), contains('靠窗的位子'));

    engine.sendInput(9);
    engine.submitTypedInput(await _prompt(engine, '在便笺上留一句话'), '  明天见！  ');
    await _hub(engine);
    await engine.saveManager.saveToSlot(
      slotId: 'slot_1',
      state: engine.state,
      locationName: engine.locationName,
    );
    expect(await engine.loadFromSlot('slot_1'), isTrue);
    await _hub(engine);
    expect(engine.relationship, ChatRelationship.lover);
    expect(engine.gptName, '小窗');
    expect(engine.playerName, '小满');
    expect(engine.flag<String>('chatgpt_note'), '  明天见！  ');
    engine.sendInput(10);
    await _hub(engine);
    expect(engine.buffer.toPlainText(), contains('明天见！'));

    engine.sendInput(5);
    await _hub(engine);
    expect(engine.buffer.toPlainText(), contains('今晚我们早点来'));
    expect(engine.day, 3);
  });

  test('loads a legacy layout and refreshes exhausted quota on the next week',
      () async {
    final engine = EraEngine();
    addTearDown(engine.dispose);
    engine.registerModuleFactory(chatGPTGame.createModule);
    final started = engine.start(skipTitle: true);
    engine.cancelTypedInput(await _prompt(engine, '我可以怎样称呼你？'));
    await _menu(engine, '要给这个聊天窗口起个名字吗？');
    engine.sendInput(1);
    await started;
    await _hub(engine);

    // Previous versions stored names as character flags and had no route flags.
    engine.state.master.setCFlag('name', '旧用户');
    engine.state.target!.setCFlag('name', '旧助手');
    engine.state.money = 317;
    await engine.runNode(
      Mutate((tx) => tx
        ..hp(-1000)
        ..sp(-500)
        ..advanceTime(41)),
    );
    await engine.saveManager.saveToSlot(
      slotId: 'slot_1',
      state: engine.state,
      locationName: engine.locationName,
    );
    await engine.loadFromSlot('slot_1');
    await _hub(engine);
    expect((engine.playerName, engine.gptName), ('旧用户', '旧助手'));
    expect(engine.money, 317);
    expect(engine.itemCount('herbal_tea'), 2);
    expect(engine.itemName('herbal_tea'), '办公室花草茶');
    expect(engine.workedTogether, isFalse);
    expect((engine.day, engine.timeSlot, engine.hp, engine.sp), (7, 5, 0, 0));
    expect(engine.registry.commands[1].isAvailable(engine), isFalse);

    engine.sendInput(2);
    await _hub(engine);
    expect(
        (engine.day, engine.timeSlot, engine.hp, engine.sp), (8, 0, 1000, 250));
    expect(engine.registry.commands[1].isAvailable(engine), isTrue);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('plays the opening and chats at $width px', (tester) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(EraGameApp(
        initialGame: chatGPTGame,
        storageBuilder: (_) => InMemorySaveStorage(),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('开始新旅程').first);
      await tester.pumpAndSettle();

      Future<void> send(String text) async {
        await tester.enterText(find.byType(EditableText), text);
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await tester.pumpAndSettle();
      }

      await send('小满');
      await tester.tap(find.textContaining('先留着 ChatGPT').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('夜晚或凌晨去坐坐'), findsWidgets);
      await send('6');
      expect(find.text('想说点什么？'), findsWidgets);
      await send('想摸鱼');
      expect(find.textContaining('放心摸鱼'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
