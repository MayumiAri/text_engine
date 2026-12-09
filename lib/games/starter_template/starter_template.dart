import '../../core/era_core.dart';

/// 极简开箱开发模板入口：
/// 创建新游戏时，直接复制整个 `starter_template/` 目录改名，再在 `lib/games/games.dart` 追加一行即可。
const GameEntry starterTemplateGame = GameEntry(
  id: 'starter_template',
  title: '新游开发模板',
  subtitle: '极简纯 Dart 声明式骨架（约百行可运行）',
  description: '面向散装手写开发的开箱即用样板：包含 2 个地点、1 位同伴、2 件物品、检定分支与条件事件，适合直接复制起新坑。',
  version: '1.0.0',
  author: 'ERA Starter',
  accentColor: EngineColor.sky,
  highlights: <String>['极简骨架', '复制即用', '热重载就绪'],
  createModule: StarterTemplateModule.new,
);

/// 极简示范游戏模组（修改任意文案或逻辑后，按 Flutter 热重载键 r 即可实时看到更新）
class StarterTemplateModule extends EraModule {
  @override
  String get id => 'starter_template';

  @override
  String get name => '新游开发模板';

  @override
  String get version => '1.0.0';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    // 1. 元信息与开局状态
    reg.meta = const GameMeta(
      id: 'starter_template',
      title: '新游开发模板',
      subtitle: '纯 Dart 声明式 ERA 开发骨架',
      version: '1.0.0',
      author: 'ERA Starter',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['上午', '下午', '夜晚'],
      money: 200,
      startLocationId: 'camp',
      masterId: 'hero',
      targetId: 'guide',
      inventory: <String, int>{'herbal_tea': 2},
    );

    // 2. 地点
    reg.registerLocation(
      const LocationDefinition(
        id: 'camp',
        name: '林间营地',
        description: '温暖的篝火旁摆着简易行囊，是出发与整备的起点。',
        connectedIds: <String>['ruin_gate'],
      ),
    );
    reg.registerLocation(
      const LocationDefinition(
        id: 'ruin_gate',
        name: '石门遗迹',
        description: '长满青苔的古代拱门，门扉上刻着微弱发光的符文。',
        connectedIds: <String>['camp'],
      ),
    );

    // 3. 角色
    reg.registerCharacter(
      Character(
        id: 'hero',
        name: '旅人',
        title: '初出茅庐的冒险者',
        bases: <String, CharacterBase>{
          '体力': CharacterBase(current: 600, max: 600),
          '气力': CharacterBase(current: 500, max: 500),
        },
        abilities: <String, int>{'探索': 3, '交涉': 2},
        talents: <String, dynamic>{'直觉': true},
      ),
    );
    reg.registerCharacter(
      Character(
        id: 'guide',
        name: '诺雅',
        title: '向导',
        bases: <String, CharacterBase>{
          '体力': CharacterBase(current: 500, max: 500),
          '好感度': CharacterBase(current: 20, max: 200),
        },
      ),
    );

    // 4. 物品
    reg.registerItem(
      ItemDefinition(
        id: 'herbal_tea',
        name: '温热草药茶',
        description: '驱散疲惫的营地热茶，恢复 200 体力与 150 气力。',
        type: ItemType.consumable,
        price: 40,
        onUse: (_) => Sequence([
          Mutate((tx) => tx..hp(200)..sp(150)),
          const Narrate('清香的草药茶下肚，体力 +200，气力 +150。', color: EngineColor.emerald),
        ]),
      ),
    );
    reg.registerItem(
      const ItemDefinition(
        id: 'rune_coin',
        name: '古旧符文币',
        description: '在石门遗迹附近拾获的纪念币。',
        type: ItemType.keyItem,
        price: 0,
      ),
    );

    // 5. 声明式指令（直接用 Dart 3 switch 与 EraNode 组合）
    reg.registerCommand(
      EraCommand(
        id: 1,
        name: '巡查周围',
        category: '探索',
        priority: 110,
        available: (ctx) => ctx.base('体力') >= 100,
        body: (ctx) => Sequence([
          Mutate((tx) => tx..hp(-100)..sp(-60)),
          Narrate('${ctx.master.name} 与 ${ctx.target?.name ?? '同伴'} 在 ${ctx.locationName} 仔细勘察。'),
          CheckNode(
            request: const CheckRequest(
              label: '遗迹搜寻',
              abilityKey: '探索',
              difficulty: 13,
              talentBonuses: <String, int>{'直觉': 2},
            ),
            builder: (c, res) => switch (res.outcome) {
              CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
                Mutate((tx) {
                  tx
                    ..money(90)
                    ..favor(15);
                  if (c.at('ruin_gate') && !c.hasItem('rune_coin')) {
                    tx.give('rune_coin');
                  }
                }),
                const Narrate('发现了一些有价值的古旧器物（资金 +\$90，好感度 +15）！', color: EngineColor.emerald),
              ]),
              _ => const Narrate('暂时没有特别发现，但熟悉了周围地形。', color: EngineColor.muted),
            },
          ),
          Mutate((tx) => tx.advanceTime(1)),
        ]),
      ),
    );

    reg.registerCommand(
      EraCommand(
        id: 2,
        name: '营地休整',
        category: '日常',
        priority: 100,
        body: (_) => Sequence([
          Mutate((tx) => tx..hp(300)..sp(250)..advanceTime(1)),
          const Narrate('你在营火旁稍作歇息（体力 +300，气力 +250）。', color: EngineColor.sky),
        ]),
      ),
    );

    // 6. 条件事件示例：首次抵达石门遗迹触发
    reg.registerEvent(
      EraEvent(
        id: 'evt_first_ruin',
        title: '初见石门',
        trigger: EngineLifecycleEvent.onLocationChanged,
        once: true,
        when: (ctx) => ctx.at('ruin_gate'),
        body: (_) => const Say(
          '诺雅',
          '这里就是石门遗迹了。试试执行「巡查周围」，说不定能找到古旧符文币！',
          color: EngineColor.sky,
        ),
      ),
    );
  }
}
