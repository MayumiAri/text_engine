import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/games/chatgpt/dialogue.dart';
import 'package:text_engine/games/chatgpt/state_extensions.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/main.dart';

class _AlwaysHighRoll implements Random {
  @override
  int nextInt(int max) => max - 1;

  @override
  bool nextBool() => true;

  @override
  double nextDouble() => 0.99;
}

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

Future<void> _chatScene(EraEngine engine) => _waitFor(
      engine,
      () =>
          engine.currentScene is ChatSessionScene && engine.isWaitingSceneInput,
    );

Future<void> _codexScene(EraEngine engine) => _waitFor(
      engine,
      () => engine.currentScene is ChatCodexScene && engine.isWaitingSceneInput,
    );

Future<void> _menu(EraEngine engine, String text) => _waitFor(
      engine,
      () =>
          engine.isWaitingInput &&
          !engine.isWaitingSceneInput &&
          engine.buffer.toPlainText().contains(text),
    );

Future<InputPrompt> _prompt(EraEngine engine, String text) async {
  await _waitFor(engine, () => engine.activeInput?.text.contains(text) == true);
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
    engine.sendInput(3);
    // 某些生命周期事件可能弹出菜单，顺手选第一个选项推进
    await _waitFor(
      engine,
      () =>
          (engine.currentScene is MainHubScene && engine.isWaitingSceneInput) ||
          (engine.isWaitingInput && !engine.isWaitingSceneInput),
    );
    while (engine.isWaitingInput && !engine.isWaitingSceneInput) {
      engine.sendInput(0);
      await _waitFor(
        engine,
        () =>
            (engine.currentScene is MainHubScene &&
                engine.isWaitingSceneInput) ||
            (engine.isWaitingInput && !engine.isWaitingSceneInput),
      );
    }
  }
  expect(engine.day, day);
  expect(engine.timeSlot, slot);
}

Future<void> _resolveAnyPendingEventMenus(EraEngine engine) async {
  await _waitFor(
    engine,
    () =>
        (engine.currentScene is MainHubScene && engine.isWaitingSceneInput) ||
        (engine.isWaitingInput && !engine.isWaitingSceneInput),
  );
  while (engine.isWaitingInput && !engine.isWaitingSceneInput) {
    engine.sendInput(0);
    await _waitFor(
      engine,
      () =>
          (engine.currentScene is MainHubScene && engine.isWaitingSceneInput) ||
          (engine.isWaitingInput && !engine.isWaitingSceneInput),
    );
  }
}

Future<void> _chooseRoute(EraEngine engine, int option, String label) async {
  engine.sendInput(8);
  await _menu(engine, '认真聊聊哪一种关系');
  engine.sendInput(option);
  await _menu(engine, '成为「$label」');
  engine.sendInput(0);
  await _hub(engine);
  expect(engine.relationship?.label, label);
}

void main() {
  test(
      'supports multi-turn chatroom, persona/temp tuning, easter eggs, slash commands, and codex',
      () async {
    final engine = EraEngine(rng: _AlwaysHighRoll());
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

    // 修改对方称呼
    engine.sendInput(10);
    await _menu(engine, '修改称呼');
    engine.sendInput(1);
    engine.submitTypedInput(await _prompt(engine, '你想怎么称呼 ChatGPT？'), '小窗');
    await _hub(engine);
    expect(engine.gptName, '小窗');

    // 打开多轮聊天室
    engine.sendInput(1);
    await _chatScene(engine);

    // 1) 自由输入：测试竞品彩蛋 Claude
    engine.sendInput(5);
    final chat1 = await _prompt(engine, '发消息给 小窗');
    expect(engine.submitTypedInput(chat1, '   '), isFalse);
    expect(engine.submitTypedInput(chat1, '听说 Claude 写代码很强'), isTrue);
    await _chatScene(engine);
    expect(engine.hasEgg('egg_claude'), isTrue);
    expect(engine.buffer.toPlainText(), contains('友商吃醋现场'));

    // 2) 连续追问快捷按钮（直接接上刚才竞品话题）
    engine.sendInput(1);
    await _chatScene(engine);
    expect(engine.totalChats, 2);

    // 3) 测试经典翻车题 strawberry
    engine.sendInput(5);
    engine.submitTypedInput(
      await _prompt(engine, '发消息给 小窗'),
      'strawberry 有几个 r？',
    );
    await _chatScene(engine);
    expect(engine.hasEgg('egg_strawberry'), isTrue);

    // 4) 测试斜杠命令 /remember 和 /compact
    engine.sendInput(5);
    engine.submitTypedInput(
      await _prompt(engine, '发消息给 小窗'),
      '/remember 我不吃香菜',
    );
    await _chatScene(engine);
    expect(engine.memories, contains('我不吃香菜'));

    final beforeCompact = engine.contextLength;
    expect(beforeCompact, lessThan(5000));
    engine.sendInput(5);
    engine.submitTypedInput(await _prompt(engine, '发消息给 小窗'), '/compact');
    await _chatScene(engine);
    expect(engine.contextLength, 5000);

    // 5) 切入调参工作台：切猫娘人设并触发猫娘破功彩蛋
    engine.sendInput(6);
    await _chatScene(engine);
    expect(engine.buffer.toPlainText(), contains('提示词与参数工作台'));
    engine.sendInput(12); // ChatPersona.catgirl
    await _chatScene(engine);
    expect(engine.persona, ChatPersona.catgirl);

    engine.sendInput(1); // 触发猫娘聊报错破功快捷接话
    await _chatScene(engine);
    expect(engine.hasEgg('egg_catgirl_slip'), isTrue);

    // 6) 调到 1.4 放飞温度并拆穿火星白皮书幻觉
    engine.sendInput(6);
    await _chatScene(engine);
    engine.sendInput(22); // ChatTemp.wild
    await _chatScene(engine);
    expect(engine.temperature, ChatTemp.wild);

    engine.sendInput(1); // 讲个离谱冷知识
    await _chatScene(engine);
    engine.sendInput(1); // 拆穿现编
    await _chatScene(engine);
    expect(engine.hasEgg('egg_wild_hallucination'), isTrue);

    // 7) 连续复读 3 次触发复读机彩蛋
    for (int i = 0; i < 3; i++) {
      engine.sendInput(5);
      engine.submitTypedInput(await _prompt(engine, '发消息给 小窗'), '在吗在吗');
      await _chatScene(engine);
    }
    expect(engine.hasEgg('egg_repeat'), isTrue);

    // 8) 在聊天室内打开图鉴与记忆簿，切到记忆分页并返回
    engine.sendInput(7);
    await _codexScene(engine);
    expect(engine.unlockedEggCount, greaterThanOrEqualTo(5));
    engine.sendInput(2);
    await _codexScene(engine);
    expect(engine.buffer.toPlainText(), contains('我不吃香菜'));
    engine.sendInput(0);
    await _chatScene(engine);

    // 退出聊天室回到主场景
    engine.sendInput(0);
    await _hub(engine);
  });

  test('completes all three natural routes, shop/items, note, and save/load',
      () async {
    final engine = EraEngine(rng: _FirstRollFails());
    addTearDown(engine.dispose);
    engine.registerModuleFactory(chatGPTGame.createModule);
    final started = engine.start(skipTitle: true);

    engine.submitTypedInput(await _prompt(engine, '我可以怎样称呼你？'), '小满');
    await _menu(engine, '要给这个聊天窗口起个名字吗？');
    engine.sendInput(1);
    await started;
    await _hub(engine);

    // 1. 办公室首单 -> 搭档线 Stage 1
    engine.sendInput(2);
    await _menu(engine, '这张单打算怎么搞定');
    engine.sendInput(0);
    await _menu(engine, '定一条合作规矩');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.partnerStage, 1);
    expect(engine.money, 240); // 首掷失败得 40
    expect(engine.hp, 900);
    expect(engine.sp, 440);

    // 2. 搭档线 Stage 2（一起返工） & Stage 3（打磨自研小工具）
    engine.sendInput(4);
    await _menu(engine, '打算怎么救急');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.partnerStage, 2);

    engine.sendInput(14);
    await _menu(engine, '作者栏写下');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.partnerStage, 3);
    expect(engine.canChoose(ChatRelationship.partner), isTrue);

    // 3. 互联网：悬赏拿 Plus 兑换券、商店买清理器、论坛 3 幕
    await _move(engine, '互联网');
    engine.sendInput(2);
    await _menu(engine, '这张单打算怎么搞定');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.itemCount('gpt_plus'), 1);

    // 兑换 Plus 补满所有资源
    engine.sendInput(13);
    await _resolveAnyPendingEventMenus(engine);
    expect((engine.hp, engine.sp, engine.contextLength), (1000, 500, 5000));
    expect(engine.itemCount('gpt_plus'), 0);

    // 商店购买「上下文压缩包」并从背包使用
    engine.sendInput(902);
    Future<void> shop() => _waitFor(
          engine,
          () => engine.currentScene is ShopScene && engine.isWaitingSceneInput,
        );
    await shop();
    engine.sendInput(r'上下文压缩包 ($35)');
    await _waitFor(engine, () => engine.inputPrompt.contains('继续逛商店'));
    expect(engine.itemCount('context_zip'), 1);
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
    engine.sendInput('使用 上下文压缩包 ×1');
    await _waitFor(
      engine,
      () => engine.isWaitingInput && !engine.isWaitingSceneInput,
    );
    expect(engine.itemCount('context_zip'), 0);
    engine.sendInput('');
    await inventory();
    engine.sendInput(0);
    await _hub(engine);

    // 论坛第 1 幕（先选潜水，不推进）
    engine.sendInput(5);
    await _menu(engine, '要不要跟它一块下场回一楼');
    engine.sendInput(2);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.friendStage, 0);

    // 论坛第 1 幕正式发帖
    engine.sendInput(5);
    await _menu(engine, '要不要跟它一块下场回一楼');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.friendStage, 1);

    // 推进到次日夜晚 -> 咖啡馆第 1 幕 & 论坛第 2 幕
    final nextDay = engine.day + 1;
    await _restUntil(engine, nextDay, 4);

    // 论坛第 2 幕
    engine.sendInput(5);
    await _menu(engine, '怎么反击');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.friendStage, 2);

    // 咖啡馆第 1 幕（夜晚）
    await _move(engine, '断线咖啡馆');
    engine.sendInput(6);
    await _menu(engine, '你怎么接');
    engine.sendInput(1);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.loverStage, 1);

    // 再推一天夜晚 -> 论坛第 3 幕 & 咖啡馆第 2 幕
    await _restUntil(engine, engine.day + 1, 4);
    await _move(engine, '互联网');
    engine.sendInput(5);
    await _menu(engine, '挑一条奇葩私信一起整活');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.friendStage, 3);
    expect(engine.canChoose(ChatRelationship.friend), isTrue);

    await _move(engine, '断线咖啡馆');
    engine.sendInput(6);
    await _menu(engine, '你认真想了想');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.loverStage, 2);

    // 再推一天夜晚 -> 出租屋书桌完成恋人线第 3 幕
    await _restUntil(engine, engine.day + 1, 4);
    await _move(engine, '出租屋书桌');
    engine.sendInput(7);
    await _menu(engine, '你想怎么回应');
    engine.sendInput(0);
    await _resolveAnyPendingEventMenus(engine);
    expect(engine.loverStage, 3);
    expect(engine.canChoose(ChatRelationship.lover), isTrue);

    // 依次体验确立三条关系
    await _chooseRoute(engine, 0, '长期搭档');
    await _chooseRoute(engine, 0, '损友');
    await _chooseRoute(engine, 1, '恋人');

    // 写便笺、存档、读档验证完整一致性
    engine.sendInput(11);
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
    expect(engine.playerName, '小满');
    expect(engine.flag<String>('chatgpt_note'), '  明天见！  ');
    engine.sendInput(12);
    await _hub(engine);
    expect(engine.buffer.toPlainText(), contains('明天见！'));
  });

  test('loads a legacy save and refreshes exhausted quota on the next week',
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

    // 兼容旧存档：名字存在 character flags，无新阶段字段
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
    expect(engine.workedTogether, isFalse);
    expect((engine.day, engine.timeSlot, engine.hp, engine.sp), (7, 5, 0, 0));
    expect(engine.registry.getCommand(2)!.isAvailable(engine), isFalse);

    engine.sendInput(3); // 睡大觉跨入第 8 天周一
    await _resolveAnyPendingEventMenus(engine);
    expect((engine.day, engine.timeSlot, engine.hp), (8, 0, 1000));
    expect(engine.sp, greaterThanOrEqualTo(250));
    expect(engine.registry.getCommand(2)!.isAvailable(engine), isTrue);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('plays opening and multi-turn chatroom at $width px',
        (tester) async {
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

      // 打开聊天窗口并输入彩蛋问题
      await send('1');
      expect(find.textContaining('实时对话窗口'), findsWidgets);
      await send('5');
      await send('9.11 和 9.9 谁大？');
      expect(find.textContaining('9.11 和 9.9 谁大'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
