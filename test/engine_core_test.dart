import 'dart:async';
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

/// 模拟开发期代码持续变更的测试模组（用于验证全自动热同步、断点重放与动态商店）
class _HotReloadProbeModule extends EraModule {
  final int revision;
  final bool addExtraCompanion;
  final int shopPrice;
  final void Function() onAfterCommandFired;

  _HotReloadProbeModule({
    required this.revision,
    required this.onAfterCommandFired,
    this.addExtraCompanion = false,
    this.shopPrice = 50,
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
      targetId: 'ally',
      timeSlotNames: <String>['早', '中', '晚'],
    );
    reg.registerLocation(
      LocationDefinition(
        id: 'base',
        name: '测试营地_v$revision',
        description: '营地描述_v$revision',
      ),
    );
    reg.registerCharacter(
      Character(
        id: 'hero',
        name: '测试员_v$revision',
        title: '头衔_v$revision',
        bases: <String, CharacterBase>{
          '体力': CharacterBase(current: 500, max: 500 + revision * 100),
        },
        abilities: <String, int>{
          '探索': 2,
          if (revision >= 2) '洞察': 4,
        },
        talents: <String, dynamic>{
          if (revision >= 2) '热同步特质': true,
        },
      ),
    );
    reg.registerCharacter(
      Character(
        id: 'ally',
        name: '搭档_v$revision',
        bases: <String, CharacterBase>{
          '好感度': CharacterBase(current: 10, max: 200),
        },
      ),
    );
    if (addExtraCompanion) {
      reg.registerCharacter(
        Character(
          id: 'new_npc',
          name: '热重载新角色',
          bases: <String, CharacterBase>{
            '好感度': CharacterBase(current: 5, max: 100),
          },
        ),
      );
    }

    reg.registerItem(
      ItemDefinition(
        id: 'potion',
        name: '测试药水_v$revision',
        description: '恢复体力',
        type: ItemType.consumable,
        price: shopPrice,
      ),
    );
    reg.registerShop(
      ShopDefinition(
        id: 'probe_shop',
        name: '补给站_v$revision',
        locationId: 'base',
        entries: const <ShopItemEntry>[
          ShopItemEntry(itemId: 'potion'),
        ],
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
    reg.registerCommand(
      EraCommand(
        id: 2,
        name: '菜单行动_rev$revision',
        category: '测试',
        body: (_) => Menu(
          title: '请选择分支_rev$revision',
          options: <MenuOption>[
            MenuOption(
              label: '分支甲_rev$revision',
              next: Narrate('选了甲_rev$revision'),
            ),
          ],
        ),
      ),
    );
    reg.registerStory(
      EraStory(
        id: 'probe_story',
        title: '调试直达剧情',
        startNodeId: 's1',
        nodes: <String, EraNodeBuilder>{
          's1': (_) => Narrate('直达剧情内容_v$revision'),
        },
      ),
    );
    engine.eventBus.on(EngineLifecycleEvent.onAfterCommand, (ctx, meta) {
      onAfterCommandFired();
      return const EmptyNode();
    });
  }
}

/// 自定义主场景测试桩：演示完全接管主界面并组合内核基础组件
class _CustomHudMainScene extends EraScene {
  @override
  String get id => 'custom_hud_main';

  @override
  String get title => '自定义接管主界面';

  @override
  EraNode build(EraContext ctx) {
    return Sequence([
      Heading('自定义接管主界面 · ${ctx.locationName}'),
      BaseMeter(
        '护盾',
        label: '护盾值',
        color: EngineColor.sky,
        visibleWhen: (c) => c.base('护盾') < c.baseMax('护盾'),
      ),
      const BaseMeter('电量', color: EngineColor.amber),
      Narrate('余额：${ctx.formatMoney()}'),
      const CommandButtonGroup(),
      const SystemNavBar(),
    ]);
  }
}

/// 测试自定义 GameUiConfig（自定义货币、子系统开关、自定义主场景接管与热切换）
class _CustomUiConfigModule extends EraModule {
  final bool useCustomMainScene;

  _CustomUiConfigModule({required this.useCustomMainScene});

  @override
  String get id => 'custom_ui_probe';

  @override
  String get name => '自定义配置测试模组';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;
    reg.meta = const GameMeta(
      id: 'custom_ui_probe',
      title: '赛博自定义测试',
    );
    reg.uiConfig = GameUiConfig(
      currencyLabel: '信用点',
      currencySymbol: '',
      currencySuffix: ' Cr',
      enableTravel: false,
      enableShop: false,
      enableInventory: false,
      enableCharacterSheet: true,
      enableSave: false,
      baseColors: const <String, EngineColor>{
        '电量': EngineColor.amber,
      },
      mainSceneFactory: useCustomMainScene ? () => _CustomHudMainScene() : null,
    );
    reg.initialState = const InitialStateConfig(
      money: 480,
      startLocationId: 'dock',
      masterId: 'pilot',
      timeSlotNames: <String>['白班', '夜班'],
    );
    reg.registerLocation(
      const LocationDefinition(
        id: 'dock',
        name: '零号机库',
        description: '测试机库',
      ),
    );
    reg.registerCharacter(
      Character(
        id: 'pilot',
        name: '驾驶员',
        bases: <String, CharacterBase>{
          '护盾': CharacterBase(current: 100, max: 100),
          '电量': CharacterBase(current: 80, max: 100),
        },
      ),
    );
    reg.registerCommand(
      EraCommand(
        id: 1,
        name: '开机自检',
        category: '系统',
        body: (_) => Mutate((tx) => tx.base('护盾', -30)),
      ),
    );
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

    test('Eval evaluates switch branches against post-Mutate state in FeiBaFenQianModule', () async {
      final engine = EraEngine();
      engine.registerModuleFactory(feiBaFenQianGame.createModule);
      await engine.start(skipTitle: true);

      // 初始气力 500：执行 [004] 干飞马 扣除 250 气力 -> 剩余 250，不满足 > 250，应命中「哎哟，我肚肚好疼哦!」
      expect(engine.base('气力'), equals(500));
      engine.sendInput(4);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.base('气力'), equals(250));
      expect(engine.buffer.toPlainText(), contains('哎哟，我肚肚好疼哦!'));

      // 提高上限并补满气力到 600、体力到 600 后再执行 [004]：扣除后剩 350 > 250，应命中干飞马分支
      engine.state.master.getBase('气力')
        ..max = 600
        ..current = 600;
      engine.state.master.getBase('体力').current = 600;
      engine.sendInput(4);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.base('气力'), equals(350));
      expect(engine.buffer.toPlainText(), contains('精准拿捏滑落电竞椅的节奏'));

      engine.dispose();
    });

    test('EraContext and StateTx expose symmetrical generic read/write primitives', () async {
      final engine = EraEngine();
      engine.registerModuleFactory(starterTemplateGame.createModule);
      await engine.start(skipTitle: true);

      expect(engine.baseMax('体力'), equals(600));
      expect(engine.targetBaseMax('好感度'), equals(200));

      await engine.runNode(
        Sequence([
          Mutate((tx) => tx
            ..setBase('体力', 420)
            ..setAbl('探索', 7)),
          Eval(
            (ctx) => Narrate(
              'hp=${ctx.base('体力')}/${ctx.baseMax('体力')}, explore=${ctx.abl('探索')}',
            ),
          ),
        ]),
      );

      expect(engine.base('体力'), equals(420));
      expect(engine.abl('探索'), equals(7));
      expect(engine.buffer.toPlainText(), contains('hp=420/600, explore=7'));

      engine.dispose();
    });
  });

  group('EraEngine end-to-end declarative scenes, stories, events & saves', () {
    test('plays a character file’s greeting and story and restores its progress', () async {
      final storage = InMemorySaveStorage();
      final engine = EraEngine(
        rng: _SequenceRandom(<int>[15]),
        saveStorage: storage,
      );
      addTearDown(engine.dispose);
      engine.registerModuleFactory(starportChronicleGame.createModule);
      await engine.start(skipTitle: true);

      Future<void> waitUntil(bool Function() ready) async {
        final completion = Completer<void>();
        void check() {
          if (!completion.isCompleted && ready()) completion.complete();
        }

        engine.addListener(check);
        try {
          check();
          await completion.future.timeout(
            const Duration(seconds: 2),
            onTimeout: () => fail(
              'Timed out in ${engine.currentScene?.id}, '
              'turn ${engine.turnCount}, prompt ${engine.inputPrompt}:\n'
              '${engine.buffer.toPlainText()}',
            ),
          );
        } finally {
          engine.removeListener(check);
        }
      }

      expect(engine.target?.id, 'aria');
      expect(engine.getStory('aria_archive_talk'), isNotNull);
      expect(engine.getStory('aria_bond_event'), isNotNull);
      expect(engine.registry.events.map((event) => event.id),
          contains('evt_aria_bond_100'));
      expect(engine.state.characters['nora']?.name, '诺拉');

      engine.switchTarget('nora');
      engine.sendInput(6);
      await waitUntil(() =>
          engine.currentScene is HarborBoardScene && engine.isWaitingInput);
      expect(engine.buffer.toPlainText(), contains('风经过不同的楼梯'));
      engine.sendInput(0);
      await waitUntil(
          () => engine.currentScene is MainHubScene && engine.isWaitingInput);

      engine.sendInput(901);
      await waitUntil(
          () => engine.currentScene is TravelScene && engine.isWaitingInput);
      engine.sendInput('旧观星台');
      await waitUntil(() =>
          engine.isWaitingInput &&
          engine.buffer.toPlainText().contains('站到粉笔线旁，仔细听回声'));
      engine.sendInput(0);
      await waitUntil(() =>
          engine.currentScene is MainHubScene &&
          engine.isWaitingInput &&
          engine.cflag<bool>('heard_dome_echo', actor: 'nora') == true);
      expect(engine.base('好感度', actor: 'nora'), 45);
      expect(engine.state.triggeredEvents, contains('nora.first_observatory_visit'));

      final turnBeforeConversation = engine.turnCount;
      engine.sendInput(1);
      await waitUntil(() =>
          engine.turnCount > turnBeforeConversation && engine.isWaitingInput);
      expect(engine.buffer.toPlainText(), contains('下次听见两声回响'));
      final savedFavor = engine.base('好感度', actor: 'nora');

      await engine.saveManager.saveToSlot(
        slotId: 'slot_1',
        state: engine.state,
        locationName: engine.locationName,
      );
      final restored = EraEngine(saveStorage: storage);
      addTearDown(restored.dispose);
      restored.registerModuleFactory(starportChronicleGame.createModule);
      expect(await restored.loadFromSlot('slot_1'), isTrue);
      expect(restored.target?.id, 'nora');
      expect(restored.cflag<bool>('heard_dome_echo', actor: 'nora'), isTrue);
      expect(restored.base('好感度', actor: 'nora'), savedFavor);

      restored.buffer.clear();
      await restored.onChangeLocation('harbor_square');
      await restored.onChangeLocation('observatory');
      expect(restored.buffer.toPlainText(), isNot(contains('穹顶下的回声')));
    });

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

  group('Hot Reload Live Sync, Checkpoint Hot-Replay & Dev Tools', () {
    test('hotReload syncs edited character metadata, max bases, abilities, talents, and new companions while preserving progress', () async {
      int currentRevision = 1;
      bool addCompanion = false;
      int hookFiredCount = 0;

      final engine = EraEngine();
      engine.registerModuleFactory(
        () => _HotReloadProbeModule(
          revision: currentRevision,
          addExtraCompanion: addCompanion,
          onAfterCommandFired: () => hookFiredCount++,
        ),
      );
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      engine.state.addMoney(333);
      engine.state.day = 5;
      engine.state.master.getBase('体力').modify(-150); // 500 -> 350
      expect(engine.master.name, equals('测试员_v1'));
      expect(engine.master.getBase('体力').max, equals(600));
      expect(engine.buffer.toPlainText(), contains('测试行动_rev1'));

      // 模拟热重载：改角色名/头衔/体力上限/新增能力特质/新增同伴
      currentRevision = 2;
      addCompanion = true;
      final report = engine.hotReload();

      expect(report.sequence, equals(1));
      expect(report.syncedCharacters, equals(2));
      expect(report.addedCharacters, equals(1));
      expect(report.mode, equals(HotReloadMode.sceneRedrawn));

      // 玩家进度完整保留，且模板修改即时同步进运行态
      expect(engine.money, equals(433));
      expect(engine.day, equals(5));
      expect(engine.master.name, equals('测试员_v2'));
      expect(engine.master.title, equals('头衔_v2'));
      expect(engine.master.getBase('体力').current, equals(350));
      expect(engine.master.getBase('体力').max, equals(700));
      expect(engine.master.getAbl('洞察'), equals(4));
      expect(engine.master.hasTalent('热同步特质'), isTrue);
      expect(engine.state.characters['new_npc']?.name, equals('热重载新角色'));
      expect(engine.locationName, equals('测试营地_v2'));
      expect(engine.buffer.toPlainText(), contains('测试行动_rev2'));

      // 再热重载一次，验证事件总线钩子不重复叠加
      currentRevision = 3;
      engine.hotReload();
      engine.sendInput(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.money, equals(433 + 150));
      expect(hookFiredCount, equals(1));

      engine.dispose();
    });

    test('replayLastAction rolls back pre-action checkpoint and re-runs updated command code without state drift', () async {
      int currentRevision = 1;
      final engine = EraEngine();
      engine.registerModuleFactory(
        () => _HotReloadProbeModule(
          revision: currentRevision,
          onAfterCommandFired: () {},
        ),
      );
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 执行 rev1 的行动 [1]：资金 100 -> 150，turnCount 0 -> 1
      engine.sendInput(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.money, equals(150));
      expect(engine.turnCount, equals(1));
      expect(engine.canReplayLastAction, isTrue);

      // 改代码到 rev4 (+200 资金) 并开启自动重放后触发 hotReload
      currentRevision = 4;
      engine.autoReplayOnHotReload = true;
      final report = engine.hotReload();
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(report.mode, equals(HotReloadMode.replayedLastAction));
      // 应回滚到执行前的 100 再加 200 = 300（而不是 150 + 200 = 350），且回合数仍为 1
      expect(engine.money, equals(300));
      expect(engine.turnCount, equals(1));
      expect(engine.buffer.toPlainText(), contains('执行了修订版 4 的逻辑'));

      engine.dispose();
    });

    test('mid-Menu hotReload cancels stale menu wait and automatically re-renders updated menu options', () async {
      int currentRevision = 1;
      final engine = EraEngine();
      engine.registerModuleFactory(
        () => _HotReloadProbeModule(
          revision: currentRevision,
          onAfterCommandFired: () {},
        ),
      );
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 执行带 Menu 的指令 [2]，停留在菜单等待输入
      engine.sendInput(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.isWaitingInput, isTrue);
      expect(engine.buffer.toPlainText(), contains('分支甲_rev1'));

      // 即使未开启 autoReplay，停留在菜单中热重载也应自动重跑最新菜单
      currentRevision = 2;
      final report = engine.hotReload();
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(report.mode, equals(HotReloadMode.replayedLastAction));
      expect(engine.isWaitingInput, isTrue);
      expect(engine.buffer.toPlainText(), contains('分支甲_rev2'));

      // 选择新菜单选项 0 应正常完成
      engine.sendInput(0);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.buffer.toPlainText(), contains('选了甲_rev2'));

      engine.dispose();
    });

    test('ShopScene dynamically reflects hot-reloaded prices and debug helpers trigger stories/teleport cleanly', () async {
      int currentRevision = 1;
      int currentPrice = 50;
      final engine = EraEngine();
      engine.registerModuleFactory(
        () => _HotReloadProbeModule(
          revision: currentRevision,
          shopPrice: currentPrice,
          onAfterCommandFired: () {},
        ),
      );
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 进入商店场景 [902]
      engine.sendInput(902);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.currentScene, isA<ShopScene>());
      expect(engine.buffer.toPlainText(), contains('测试药水_v1 (\$50)'));

      // 修改商店物品与价格后热重载，ShopScene 应实时刷新最新商品与价格
      currentRevision = 2;
      currentPrice = 88;
      engine.hotReload();
      expect(engine.buffer.toPlainText(), contains('补给站_v2'));
      expect(engine.buffer.toPlainText(), contains('测试药水_v2 (\$88)'));

      // 测试开发者直达剧情
      final ok = await engine.debugTriggerStory('probe_story');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(ok, isTrue);
      expect(engine.buffer.toPlainText(), contains('直达剧情内容_v2'));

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

    test('installedGames dynamic getter exposes all registered modules and StarterTemplateModule runs cleanly', () async {
      expect(
        installedGames.map((g) => g.id),
        containsAll(<String>['starport_chronicle', 'starter_template', 'feiba_fenqian']),
      );
      expect(findInstalledGame('starport_chronicle')?.title, equals('星港纪事'));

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

  group('GameUiConfig, Composable HUD Nodes & Custom Scene Takeover', () {
    test('Starport Chronicle hides sanity bar during daytime when full and reveals it on damage or at night', () async {
      final engine = EraEngine();
      engine.registerModuleFactory(starportChronicleGame.createModule);
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 初始清晨（timeSlot == 0）且理智满值 100/100：应隐藏「理智」状态条
      expect(engine.registry.uiConfig.isBaseVisible(engine, engine.master, '理智'), isFalse);
      expect(engine.buffer.toPlainText(), isNot(contains('理智')));

      // 掉理智后刷新场景：应自动显现「理智」状态条
      engine.master.getBase('理智').modify(-15);
      engine.refreshCurrentScene();
      expect(engine.registry.uiConfig.isBaseVisible(engine, engine.master, '理智'), isTrue);
      expect(engine.buffer.toPlainText(), contains('理智'));

      // 恢复满值并切至深夜（timeSlot == 3）：深夜应始终显示「理智」状态条
      engine.master.getBase('理智').current = engine.master.getBase('理智').max;
      engine.state.timeSlot = 3;
      engine.refreshCurrentScene();
      expect(engine.registry.uiConfig.isBaseVisible(engine, engine.master, '理智'), isTrue);
      expect(engine.buffer.toPlainText(), contains('理智'));

      engine.dispose();
    });

    test('GameUiConfig customizes currency, subsystem toggles, BaseMeter visibility, and hot-swaps custom mainSceneFactory', () async {
      bool useCustomMain = true;
      final engine = EraEngine();
      engine.registerModuleFactory(
        () => _CustomUiConfigModule(useCustomMainScene: useCustomMain),
      );
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 1. 应完全接管主场景并使用自定义货币格式
      expect(engine.currentScene, isA<_CustomHudMainScene>());
      expect(engine.registry.uiConfig.formatMoney(480), equals('480 Cr'));
      expect(engine.registry.uiConfig.formatMoneyWithLabel(480), equals('信用点 480 Cr'));

      final initialText = engine.buffer.toPlainText();
      expect(initialText, contains('自定义接管主界面 · 零号机库'));
      expect(initialText, contains('余额：480 Cr'));
      expect(initialText, contains('电量'));
      // 满护盾时 BaseMeter.visibleWhen 返回 false，应隐藏护盾条
      expect(initialText, isNot(contains('护盾值')));
      // 关闭的子系统入口不应渲染，仅保留已开启的 [904] 角色档案
      expect(initialText, isNot(contains('[901]')));
      expect(initialText, isNot(contains('[902]')));
      expect(initialText, isNot(contains('[903]')));
      expect(initialText, isNot(contains('[905]')));
      expect(initialText, contains('[904]'));

      // 2. 执行 [001] 扣除护盾后，护盾条应自动显现
      engine.sendInput(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.base('护盾'), equals(70));
      expect(engine.buffer.toPlainText(), contains('护盾值'));

      // 3. 热重载切回默认 MainHubScene 时，应即时切换主场景类型
      useCustomMain = false;
      engine.hotReload();
      expect(engine.currentScene, isA<MainHubScene>());

      engine.dispose();
    });
  });

  group('Smart Anchor Scroll, Extensible Calendar & Persistent DialogueLog', () {
    test('TextBuffer preserves semantic top/anchor scroll directives across appended hub output and trims safely', () {
      final buffer = TextBuffer(maxLines: 6);
      buffer.clear();
      final revAfterClear = buffer.scrollDirective.revision;
      expect(buffer.scrollDirective.mode, equals(ScrollMode.top));
      expect(buffer.scrollDirective.anchorLineIndex, equals(0));

      // 追加正文与主场景内容，不应覆盖顶部锚点与版本号
      buffer.printL('行动标题');
      buffer.printL('剧情正文 1');
      expect(buffer.scrollDirective.mode, equals(ScrollMode.top));
      expect(buffer.scrollDirective.revision, equals(revAfterClear));

      // 在选项回显处打锚点，随后继续打印多行，锚点应锁定在该行
      buffer.markAnchor();
      final anchorLine = buffer.scrollDirective.anchorLineIndex;
      final revAfterAnchor = buffer.scrollDirective.revision;
      expect(buffer.scrollDirective.mode, equals(ScrollMode.anchor));
      expect(revAfterAnchor, greaterThan(revAfterClear));

      buffer.printL('▸ 选择分支甲');
      buffer.printL('回复正文 A');
      expect(buffer.scrollDirective.anchorLineIndex, equals(anchorLine));
      expect(buffer.scrollDirective.revision, equals(revAfterAnchor));

      // 超过 maxLines 裁剪后，anchorLineIndex 仍安全落在合法区间内
      for (int i = 0; i < 10; i++) {
        buffer.printL('溢出测试行 $i');
      }
      expect(buffer.scrollDirective.anchorLineIndex, inInclusiveRange(0, buffer.lineCount - 1));
    });

    test('CalendarEngine supports Gregorian leap years, fantasy calendars, minute clock, schedules, and full lifecycle cascade', () async {
      // 1. 验证公历闰年（2024 闰年 2/29 vs 2025 平年 3/1）
      final leapCal = CalendarConfig.gregorian(startYear: 2024, startMonth: 2, startDay: 28);
      final feb29 = CalendarEngine.resolveDate(leapCal, 2);
      final mar1 = CalendarEngine.resolveDate(leapCal, 3);
      expect(feb29.year, equals(2024));
      expect(feb29.month, equals(2));
      expect(feb29.dayOfMonth, equals(29));
      expect(mar1.month, equals(3));
      expect(mar1.dayOfMonth, equals(1));

      final commonCal = CalendarConfig.gregorian(startYear: 2025, startMonth: 2, startDay: 28);
      final commonNext = CalendarEngine.resolveDate(commonCal, 2);
      expect(commonNext.month, equals(3));
      expect(commonNext.dayOfMonth, equals(1));

      // 2. 验证星港纪事内置奇幻星历、时钟与潮汐节倒计时
      final starport = EraEngine();
      starport.registerModuleFactory(starportChronicleGame.createModule);
      await starport.start(skipTitle: true);
      expect(starport.calendar.year, equals(412));
      expect(starport.calendar.clockEnabled, isTrue);
      expect(starport.calendar.clockText, equals('08:00'));
      expect(starport.dateLabel, contains('星历 412年'));
      expect(starport.daysUntilSchedule('tide_festival_countdown'), equals(4));
      starport.dispose();

      // 3. 验证分钟级时钟跨午夜自动触发 跨天/跨周/跨月/换季/跨年/节日 全部钩子 + 动态日程持久化
      final firedEvents = <EngineLifecycleEvent>[];
      final engine = EraEngine();
      engine.registerModuleFactory(
        () => _CalendarProbeModule(
          onLifecycle: firedEvents.add,
        ),
      );
      await engine.start(skipTitle: true);

      // 开局：第 1 年 2 月（冬季）第 2 天（周二），时钟 22:30
      expect(engine.calendar.year, equals(1));
      expect(engine.calendar.month, equals(2));
      expect(engine.calendar.dayOfMonth, equals(2));
      expect(engine.calendar.weekdayName, equals('星二'));
      expect(engine.calendar.seasonName, equals('冬'));
      expect(engine.calendar.clockText, equals('22:30'));

      // 推进 120 分钟 -> 跨午夜进入 第 2 年 1 月（春季）第 1 天（星一，新周 + 新月 + 换季 + 新年 + 新年节）
      await engine.runNode(
        Mutate((tx) => tx
          ..advanceMinutes(120)
          ..addSchedule(
            const CalendarSchedule(
              id: 'dyn_meeting',
              title: '星际议会',
              targetTotalDay: 5,
            ),
          )),
      );

      expect(engine.day, equals(2));
      expect(engine.calendar.year, equals(2));
      expect(engine.calendar.month, equals(1));
      expect(engine.calendar.dayOfMonth, equals(1));
      expect(engine.calendar.clockText, equals('00:30'));
      expect(engine.isHoliday, isTrue);
      expect(engine.daysUntilSchedule('dyn_meeting'), equals(3));

      expect(
        firedEvents,
        containsAllInOrder(<EngineLifecycleEvent>[
          EngineLifecycleEvent.onTimeAdvanced,
          EngineLifecycleEvent.onDayChanged,
          EngineLifecycleEvent.onWeekChanged,
          EngineLifecycleEvent.onMonthChanged,
          EngineLifecycleEvent.onSeasonChanged,
          EngineLifecycleEvent.onYearChanged,
          EngineLifecycleEvent.onHoliday,
        ]),
      );

      engine.dispose();
    });

    test('DialogueLog captures story dialogue/narration/choices/checks, filters hub UI noise, persists in saves, and rolls back on hot-replay', () async {
      final engine = EraEngine(rng: _SequenceRandom(<int>[15]));
      engine.registerModuleFactory(starportChronicleGame.createModule);
      await engine.start(skipTitle: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // 主场景渲染本身不应向 DialogueLog 注入任何噪声条目
      expect(engine.state.dialogueLog.isEmpty, isTrue);

      // 执行 [002] 整理委托档案（包含旁白与状态变更）
      engine.sendInput(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.state.dialogueLog.isNotEmpty, isTrue);
      expect(
        engine.state.dialogueLog.entries.any((e) => e.kind == LogEntryKind.chapter),
        isTrue,
      );
      expect(
        engine.state.dialogueLog.entries.any((e) => e.kind == LogEntryKind.narration),
        isTrue,
      );
      expect(
        engine.state.dialogueLog.entries.any((e) => e.text.contains('[901]')),
        isFalse,
      );

      // 执行包含 Say / CheckNode / Menu 的自定义节点验证全类型收录
      final menuFuture = engine.runNode(
        Sequence([
          const Say('艾莉亚', '今晚的海风很安静。', speakerColor: EngineColor.accent),
          CheckNode(
            request: const CheckRequest(
              label: '星象观测',
              abilityKey: '洞察',
              difficulty: 12,
            ),
            builder: (_, __) => const Menu(
              title: '回应艾莉亚',
              options: <MenuOption>[
                MenuOption(
                  label: '递上热咖啡',
                  next: Narrate('她微笑着接过了纸杯。'),
                ),
              ],
            ),
          ),
        ]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      engine.sendInput(0);
      await menuFuture;

      final kinds = engine.state.dialogueLog.entries.map((e) => e.kind).toSet();
      expect(
        kinds,
        containsAll(<LogEntryKind>[
          LogEntryKind.chapter,
          LogEntryKind.dialogue,
          LogEntryKind.narration,
          LogEntryKind.check,
          LogEntryKind.choice,
        ]),
      );

      // 存档 JSON 往返持久化验证
      final savedJson = engine.state.toJson();
      final restored = GameState()..loadFromJson(savedJson);
      expect(restored.dialogueLog.length, equals(engine.state.dialogueLog.length));
      expect(
        restored.dialogueLog.entries.any(
          (e) => e.kind == LogEntryKind.dialogue && e.speaker == '艾莉亚',
        ),
        isTrue,
      );

      // 验证旧版 v2 存档 JSON（缺少 dialogueLog/schedules/minuteOfDay）无损兼容加载
      final legacyV2Json = Map<String, dynamic>.from(savedJson)
        ..['schemaVersion'] = 2
        ..remove('dialogueLog')
        ..remove('schedules')
        ..remove('minuteOfDay');
      final legacyState = GameState()..loadFromJson(legacyV2Json);
      expect(legacyState.dialogueLog.isEmpty, isTrue);
      expect(legacyState.minuteOfDay, equals(480));

      // 验证断点热重放时不会重复叠加旧日志
      final logCountBeforeReplay = engine.state.dialogueLog.length;
      await engine.replayLastAction();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(engine.state.dialogueLog.length, lessThanOrEqualTo(logCountBeforeReplay));

      engine.dispose();
    });
  });
}

/// 历法跨周期钩子探测模组（2 月制、每季 1 月、2 日周循环、用于单步跨午夜触发全套周期事件）
class _CalendarProbeModule extends EraModule {
  final void Function(EngineLifecycleEvent event) onLifecycle;

  _CalendarProbeModule({required this.onLifecycle});

  @override
  String get id => 'calendar_probe';

  @override
  String get name => '历法测试模组';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;
    reg.meta = const GameMeta(id: 'calendar_probe', title: '历法测试');
    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 3,
      timeSlotNames: <String>['早', '午', '晚', '夜'],
      startMinuteOfDay: 22 * 60 + 30, // 22:30
      startLocationId: 'base',
      masterId: 'hero',
    );
    reg.calendarConfig = CalendarConfig.fantasy(
      yearPrefix: '测试历 ',
      startYear: 1,
      startMonth: 2,
      startDay: 2,
      startWeekdayIndex: 1, // 星二（2 日周的最后一天）
      months: const <CalendarMonthDef>[
        CalendarMonthDef(name: '初月', days: 2, seasonIndex: 0),
        CalendarMonthDef(name: '末月', days: 2, seasonIndex: 1),
      ],
      weekdays: const <String>['星一', '星二'],
      weekendIndices: const <int>{1},
      seasons: const <String>['春', '冬'],
      clock: const ClockConfig(
        enabled: true,
        startMinuteOfDay: 480,
        slotStartMinutes: <int>[0, 360, 720, 1080],
      ),
      holidays: const <CalendarHoliday>[
        CalendarHoliday(id: 'new_year', name: '新年庆典', month: 1, dayOfMonth: 1),
      ],
    );
    reg.registerLocation(
      const LocationDefinition(id: 'base', name: '观测塔', description: '历法观测点'),
    );
    reg.registerCharacter(Character(id: 'hero', name: '观测员'));

    for (final evt in const <EngineLifecycleEvent>[
      EngineLifecycleEvent.onTimeAdvanced,
      EngineLifecycleEvent.onDayChanged,
      EngineLifecycleEvent.onWeekChanged,
      EngineLifecycleEvent.onMonthChanged,
      EngineLifecycleEvent.onSeasonChanged,
      EngineLifecycleEvent.onYearChanged,
      EngineLifecycleEvent.onHoliday,
    ]) {
      engine.eventBus.on(evt, (_, __) {
        onLifecycle(evt);
        return const EmptyNode();
      });
    }
  }
}
