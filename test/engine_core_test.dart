import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/sample_game/chronicle_module.dart';

/// 固定输出序列的确定性随机数生成器，确保检定测试 100% 可复现。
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

  group('GameState serialization', () {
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

      final json = state.toJson();
      final restored = GameState()..loadFromJson(json);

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

  group('CheckSystem, Inventory & Shop', () {
    test('CheckSystem incorporates ability, equipment, and talent bonuses', () async {
      // nextInt(20) 返回 9 => 掷骰值为 10
      final engine = EraEngine(rng: _SequenceRandom(<int>[9]));
      engine.registerModule(ChronicleGameModule());
      await engine.start(skipTitle: true);

      // 给主角添加装备并穿戴（黄铜星图单片镜：洞察 +2）
      engine.state.addItem('brass_monocle', 1);
      final equipRes = engine.inventoryService.equipItem(
        'brass_monocle',
        engine.state.master,
        engine.state,
      );
      expect(equipRes.ok, isTrue);

      // 掷骰 10 + (洞察3 + 装备2)*2 (=10) + 特质敏锐(+2) = 22 >= DC 20 => 成功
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

    test('Shop buy/sell and consumable/gift item usage update state accurately', () async {
      final engine = EraEngine();
      engine.registerModule(ChronicleGameModule());
      await engine.start(skipTitle: true);

      final shop = engine.registry.getShop('old_market_shop')!;
      final coffeeEntry = shop.entries.firstWhere((e) => e.itemId == 'amber_coffee');
      final moneyBefore = engine.state.money;
      final coffeeBefore = engine.state.getItemCount('amber_coffee');

      final buyFb = engine.shopService.buy(shop, coffeeEntry, engine.state);
      expect(buyFb.ok, isTrue);
      expect(engine.state.money, equals(moneyBefore - 60));
      expect(engine.state.getItemCount('amber_coffee'), equals(coffeeBefore + 1));

      final sellFb = engine.shopService.sell(shop, 'amber_coffee', engine.state);
      expect(sellFb.ok, isTrue);
      expect(engine.state.money, equals(moneyBefore - 30));
      expect(engine.state.getItemCount('amber_coffee'), equals(coffeeBefore));

      // 赠礼提升目标好感度
      final favorBefore = engine.state.target!.getBase('好感度').current;
      final giftFb = await engine.useItemFromUi('velvet_bookmark');
      expect(giftFb.ok, isTrue);
      expect(engine.state.target!.getBase('好感度').current, equals(favorBefore + 35));

      engine.dispose();
    });
  });

  group('EraEngine end-to-end flows, events & saves', () {
    test('executes JSON command, triggers location event script, and supports save/load JSON', () async {
      final engine = EraEngine(rng: _SequenceRandom(<int>[15]));
      engine.registerModule(ChronicleGameModule());
      await engine.start(skipTitle: true);

      expect(engine.currentScene, isA<MainHubScene>());
      expect(engine.state.master.name, equals('林砚'));
      expect(engine.state.target?.name, equals('艾莉亚'));

      // 1. 执行 JSON 定义的指令 [002] 整理委托档案
      final moneyBefore = engine.state.money;
      engine.sendInput(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.state.money, equals(moneyBefore + 160));
      expect(engine.state.turnCount, equals(1));

      // 2. 导出当前进度为 JSON 并验证导入恢复
      final exportedJson = engine.saveManager.exportStateToJsonString(
        state: engine.state,
        locationName: engine.resolveLocationName(engine.state.currentLocationId),
      );
      final parsed = engine.saveManager.parseImportedJson(exportedJson, targetSlotId: 'slot_2');
      expect(parsed.ok, isTrue);
      expect(parsed.record, isNotNull);

      // 修改当前资金后再读档，验证状态完美回滚
      engine.state.addMoney(9999);
      await engine.loadFromRecord(parsed.record!);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.state.money, equals(moneyBefore + 160));

      // 3. 验证无效 JSON 导入会优雅报错
      final badImport = engine.saveManager.parseImportedJson('{invalid json');
      expect(badImport.ok, isFalse);

      // 4. 前往旧港市集触发首次条件事件（分支剧本）
      final changeFuture = engine.onChangeLocation('old_market');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.isWaitingInput, isTrue);
      // 选择分支 0：收下老板的冷萃咖啡
      final coffeeBefore = engine.state.getItemCount('amber_coffee');
      engine.sendInput(0);
      await changeFuture;
      expect(engine.state.getItemCount('amber_coffee'), equals(coffeeBefore + 1));
      expect(engine.state.getFlag('market_friend'), isTrue);

      // 5. 安全重启不会产生重复循环冲突
      await engine.start(skipTitle: false);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.currentScene, isA<TitleScene>());

      engine.dispose();
    });
  });
}
