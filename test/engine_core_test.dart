import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/sample_game/chronicle_module.dart';

/// 确定性随机数序列，确保属性检定测试 100% 可复现。
class _SequenceRandom implements Random {
  final List<int> _values;
  int _index = 0;

  _SequenceRandom(this._values);

  @override
  int nextInt(int max) {
    final v = _values[_index % _values.length];
    _index++;
    return v % max;
  }

  @override
  bool nextBool() => nextInt(2) == 1;

  @override
  double nextDouble() => 0.5;
}

void main() {
  group('TextBuffer', () {
    test('batching coalesces notifications and maxLines trims overflow', () {
      final buffer = TextBuffer(maxLines: 5);
      int notifyCount = 0;
      buffer.addListener(() => notifyCount++);

      buffer.batch(() {
        for (int i = 0; i < 8; i++) {
          buffer.printL('line $i');
        }
      });

      expect(notifyCount, equals(1));
      expect(buffer.lineCount, lessThanOrEqualTo(5));
      expect(buffer.toPlainText(), contains('line 7'));
    });

    test('clearLine removes trailing lines safely', () {
      final buffer = TextBuffer();
      buffer.printL('first');
      buffer.printL('second');
      final before = buffer.lineCount;
      buffer.clearLine(1);
      expect(buffer.lineCount, equals(before - 1));
    });
  });

  group('GameState save serialization', () {
    test('round-trips characters, inventory, flags, and cooldowns via JSON', () {
      final state = GameState();
      state.day = 4;
      state.timeSlot = 2;
      state.money = 920;
      state.currentLocationId = 'old_market';
      state.setFlag('met_boss', true);
      state.addItem('amber_coffee', 3);
      state.markEventTriggered('evt_intro', cooldownTurns: 2);

      final hero = Character(id: 'player', name: '林砚', title: '调查员');
      hero.getBase('体力', defaultMax: 1000).modify(-200);
      hero.setAbl('洞察', 4);
      hero.setTalent('敏锐', true);
      hero.equipment['饰品'] = 'brass_monocle';
      state.characters['player'] = hero;

      final restored = GameState()..loadFromJson(state.toJson());

      expect(restored.day, equals(4));
      expect(restored.timeSlot, equals(2));
      expect(restored.money, equals(920));
      expect(restored.currentLocationId, equals('old_market'));
      expect(restored.getFlag('met_boss'), isTrue);
      expect(restored.getItemCount('amber_coffee'), equals(3));
      expect(restored.triggeredEvents.contains('evt_intro'), isTrue);
      expect(restored.master.getBase('体力').current, equals(800));
      expect(restored.master.getAbl('洞察'), equals(4));
      expect(restored.master.hasTalent('敏锐'), isTrue);
      expect(restored.master.equipment['饰品'], equals('brass_monocle'));
    });
  });

  group('Declarative EraNode DSL, CheckNode, Differentiated Items & Shop', () {
    test('CheckSystem and CheckNode incorporate ability, equipment, and talent bonuses', () async {
      // nextInt(20) => 9 => 掷骰 10
      final engine = EraEngine(rng: _SequenceRandom(<int>[9]));
      engine.registerModule(ChronicleGameModule());
      await engine.start(skipTitle: true);

      engine.state.addItem('brass_monocle', 1);
      final equipRes = engine.inventoryService.equipItem(
        'brass_monocle',
        engine.state.master,
        engine.state,
      );
      expect(equipRes.ok, isTrue);
      expect(engine.effectiveAbl('洞察'), equals(5));

      // 掷骰 10 + (洞察3 + 装备2)*2 (=10) + 敏锐(+2) = 22 >= DC 20
      final result = engine.checks.perform(
        engine.state,
        const CheckRequest(
          label: '星图洞察',
          abilityKey: '洞察',
          difficulty: 20,
          talentBonuses: <String, int>{'敏锐': 2},
        ),
      );

      expect(result.diceTotal, equals(10));
      expect(result.equipmentBonus, equals(2));
      expect(result.talentBonus, equals(2));
      expect(result.total, equals(22));
      expect(result.isSuccess, isTrue);

      engine.dispose();
    });

    test('Item onUse switch expression reacts differently per companion & Shop buy/sell works', () async {
      final engine = EraEngine();
      engine.registerModule(ChronicleGameModule());
      await engine.start(skipTitle: true);

      // 给艾莉亚赠送书签 -> 好感 +45
      final ariaFavorBefore = engine.targetBase('好感度');
      final giftAria = await engine.useItemFromUi('velvet_bookmark');
      expect(giftAria.ok, isTrue);
      expect(engine.targetBase('好感度'), equals(ariaFavorBefore + 45));

      // 切换目标为凯尔，再赠送书签 -> 好感 +20
      engine.switchTarget('kael');
      engine.state.addItem('velvet_bookmark', 1);
      final kaelFavorBefore = engine.targetBase('好感度');
      final giftKael = await engine.useItemFromUi('velvet_bookmark');
      expect(giftKael.ok, isTrue);
      expect(engine.targetBase('好感度'), equals(kaelFavorBefore + 20));

      // 商店买卖
      final shop = engine.registry.getShop('old_market_shop')!;
      final coffeeEntry = shop.entries.firstWhere((e) => e.itemId == 'amber_coffee');
      final moneyBefore = engine.money;
      final coffeeBefore = engine.itemCount('amber_coffee');

      expect(engine.shopService.buy(shop, coffeeEntry, engine).ok, isTrue);
      expect(engine.money, equals(moneyBefore - 60));
      expect(engine.itemCount('amber_coffee'), equals(coffeeBefore + 1));

      expect(engine.shopService.sell(shop, 'amber_coffee', engine.state).ok, isTrue);
      expect(engine.money, equals(moneyBefore - 30));
      expect(engine.itemCount('amber_coffee'), equals(coffeeBefore));

      engine.dispose();
    });

    test('NodeBuilder evaluates lazily after Mutate within the same Sequence', () async {
      final engine = EraEngine();
      engine.registerModule(ChronicleGameModule());
      await engine.start(skipTitle: true);

      int observedAfterMutate = -1;
      await engine.runNode(
        Sequence([
          Mutate((tx) => tx.money(250)),
          NodeBuilder((ctx) {
            observedAfterMutate = ctx.money;
            return Narrate('最新资金：${ctx.money}');
          }),
        ]),
      );

      expect(observedAfterMutate, equals(480 + 250));
      expect(engine.buffer.toPlainText(), contains('最新资金：730'));

      engine.dispose();
    });
  });

  group('EraEngine end-to-end declarative scenes, stories, events & saves', () {
    test('routes scene ActionButtons, runs custom HarborBoardScene, events & JSON saves', () async {
      final engine = EraEngine(rng: _SequenceRandom(<int>[15]));
      engine.registerModule(ChronicleGameModule());
      await engine.start(skipTitle: true);

      expect(engine.currentScene, isA<MainHubScene>());
      expect(engine.master.name, equals('林砚'));
      expect(engine.target?.name, equals('艾莉亚'));

      // 1. 通过主场景自动路由执行指令 [002] 整理委托档案
      final moneyBefore = engine.money;
      engine.sendInput(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.money, equals(moneyBefore + 160));
      expect(engine.turnCount, equals(1));

      // 2. 执行 [006] 进入自定义声明式场景 HarborBoardScene，点击自动编号 [1] 抄录情报再 [0] 返回
      engine.sendInput(6);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.currentScene, isA<HarborBoardScene>());

      engine.sendInput(1); // 自动分配给「抄录今日航运线索」
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.exp('探索经验'), equals(10));
      expect(engine.isWaitingAnyKey, isTrue);

      engine.sendInput('__continue__');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      engine.sendInput(0); // 返回主场景
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.currentScene, isA<MainHubScene>());

      // 3. 导出当前进度为 JSON 并验证导入恢复
      final exportedJson = engine.saveManager.exportStateToJsonString(
        state: engine.state,
        locationName: engine.locationName,
      );
      final parsed = engine.saveManager.parseImportedJson(exportedJson, targetSlotId: 'slot_2');
      expect(parsed.ok, isTrue);
      expect(parsed.record, isNotNull);

      engine.state.addMoney(9999);
      await engine.loadFromRecord(parsed.record!);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.money, equals(moneyBefore + 160));

      // 4. 验证无效 JSON 导入优雅报错
      expect(engine.saveManager.parseImportedJson('{invalid').ok, isFalse);

      // 5. 移动至旧港市集触发 EraEvent + EraStory (Menu + JumpTo)
      final moveFuture = engine.onChangeLocation('old_market');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.isWaitingInput, isTrue);

      final coffeeBefore = engine.itemCount('amber_coffee');
      engine.sendInput(0); // 选择 MenuOption 0
      await moveFuture;
      expect(engine.itemCount('amber_coffee'), equals(coffeeBefore + 1));
      expect(engine.flag<bool>('market_friend'), isTrue);

      // 6. 安全重启回到 TitleScene
      await engine.start(skipTitle: false);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.currentScene, isA<TitleScene>());

      engine.dispose();
    });
  });
}
