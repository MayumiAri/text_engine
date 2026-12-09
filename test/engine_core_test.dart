import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/games/games.dart';
import 'package:text_engine/storage/prefs_save_storage.dart';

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

/// 模拟开发期代码变更的测试模组（用于验证无损热重载）
class _HotReloadProbeModule extends EraModule {
  final int revision;
  final void Function() onAfterCommandFired;

  _HotReloadProbeModule({
    required this.revision,
    required this.onAfterCommandFired,
  });

  @override
  String get id => 'hot_reload_probe';

  @override
  String get name => '热重载测试模组';

  @override
  String get version => '1.$revision.0';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;
    reg.meta = GameMeta(
      id: id,
      title: '热重载测试 v$revision',
      subtitle: '修订版本 $revision',
    );
    reg.initialState = const InitialStateConfig(
      money: 100,
      startLocationId: 'base',
      masterId: 'hero',
    );
    reg.registerLocation(
      const LocationDefinition(id: 'base', name: '测试营地'),
    );
    reg.registerCharacter(
      Character(
        id: 'hero',
        name: '测试员',
        bases: <String, CharacterBase>{
          '体力': CharacterBase(current: 500, max: 500),
        },
      ),
    );
    reg.registerCommand(
      EraCommand(
        id: 1,
        name: '测试行动_rev$revision',
        category: '测试',
        body: (_) => Sequence([
          Mutate((tx) => tx.money(revision * 50)),
          Narrate('执行了修订版 $revision 的逻辑'),
        ]),
      ),
    );
    engine.eventBus.on(EngineLifecycleEvent.onAfterCommand, (ctx, meta) {
      onAfterCommandFired();
      return const EmptyNode();
    });
  }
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
      engine.registerModuleFactory(starportChronicleGame.createModule);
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
      engine.registerModuleFactory(starportChronicleGame.createModule);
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
      engine.registerModuleFactory(starportChronicleGame.createModule);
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
      engine.registerModuleFactory(starportChronicleGame.createModule);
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

  group('Hot Reload, SharedPreferences Persistence & Modular Game Catalog', () {
    test('hotReload preserves live state and scene, updates definitions, and avoids duplicate hooks', () async {
      int currentRevision = 1;
      int hookFiredCount = 0;

      final engine = EraEngine();
      engine.registerModuleFactory(
        () => _HotReloadProbeModule(
          revision: currentRevision,
          onAfterCommandFired: () => hookFiredCount++,
        ),
      );
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      engine.state.addMoney(333);
      engine.state.day = 5;
      expect(engine.buffer.toPlainText(), contains('测试行动_rev1'));

      // 模拟两次热重载，更新模组修订版本到 v2、v3
      currentRevision = 2;
      engine.hotReload();
      currentRevision = 3;
      engine.hotReload();

      // 当前进度与场景必须 100% 无损保留
      expect(engine.money, equals(433));
      expect(engine.day, equals(5));
      expect(engine.currentScene, isA<MainHubScene>());
      // 场景重绘后应立即呈现最新指令名称
      expect(engine.buffer.toPlainText(), contains('测试行动_rev3'));
      expect(engine.registry.getCommand(1)?.name, equals('测试行动_rev3'));

      // 执行热重载后的指令，应走 rev3 新逻辑（+150），且钩子仅触发 1 次（未重复叠加）
      engine.sendInput(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.money, equals(433 + 150));
      expect(hookFiredCount, equals(1));

      engine.dispose();
    });

    test('SharedPreferencesSaveStorage isolates saves per gameId and LauncherPreferences persists last game', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final storageA = SharedPreferencesSaveStorage(gameId: 'game_a');
      final storageB = SharedPreferencesSaveStorage(gameId: 'game_b');
      final managerA = SaveManager(storage: storageA);
      final managerB = SaveManager(storage: storageB);

      final stateA = GameState()
        ..day = 3
        ..money = 777
        ..currentLocationId = 'harbor_square';
      final stateB = GameState()
        ..day = 1
        ..money = 200
        ..currentLocationId = 'camp';

      await managerA.autoSave(state: stateA, locationName: '星港广场');
      await managerA.saveToSlot(
        slotId: 'slot_1',
        state: stateA,
        locationName: '星港广场',
        customTitle: '星港手动档',
      );
      await managerB.autoSave(state: stateB, locationName: '林间营地');

      final overviewA = await GameSaveOverview.loadForGame(storageA);
      final overviewB = await GameSaveOverview.loadForGame(storageB);

      expect(overviewA.totalSaves, equals(2));
      expect(overviewA.autoSave?.meta.money, equals(777));
      expect(overviewB.totalSaves, equals(1));
      expect(overviewB.autoSave?.meta.money, equals(200));

      await managerA.deleteSlot('slot_1');
      expect((await storageA.listAll()).length, equals(1));
      expect((await storageB.listAll()).length, equals(1));

      const prefs = LauncherPreferences();
      expect(await prefs.getLastPlayedGameId(), isNull);
      await prefs.setLastPlayedGameId('starport_chronicle');
      expect(await prefs.getLastPlayedGameId(), equals('starport_chronicle'));
      await prefs.clearLastPlayedGameId();
      expect(await prefs.getLastPlayedGameId(), isNull);
    });

    test('installedGames manifest registers both showcase games and StarterTemplateModule runs cleanly', () async {
      expect(installedGames.map((g) => g.id), containsAll(<String>['starport_chronicle', 'starter_template']));

      final engine = EraEngine(rng: _SequenceRandom(<int>[16]));
      engine.registerModuleFactory(starterTemplateGame.createModule);
      await engine.start(skipTitle: true);

      expect(engine.master.name, equals('旅人'));
      expect(engine.target?.name, equals('诺雅'));

      final moneyBefore = engine.money;
      engine.sendInput(1); // 执行「巡查周围」
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.money, equals(moneyBefore + 90));
      expect(engine.turnCount, equals(1));

      engine.dispose();
    });
  });
}
