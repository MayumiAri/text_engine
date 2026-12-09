import '../../core/era_core.dart';

/// 极简开箱开发模板入口：
/// 创建新游戏时，直接复制整个 `starter_template/` 目录改名，再在 `lib/games/games.dart` 追加一行即可。
const GameEntry feiBaFenQianGame = GameEntry(
  id: 'feiba_fenqian',
  title: '飞爸坟前',
  subtitle: '干飞马',
  description:
      '张顺飞是由李赣建立的6324抽象工作室的成员之一。6324抽象工作室解散后，以个人斗鱼直播间“网友张顺飞”进行直播。早期主要直播《英雄联盟》，后来也有直播《绝地求生》、《反恐精英：全球攻势》和《三角洲行动》等游戏。',
  version: '1.1.4',
  author: '够顺',
  accentColor: EngineColor.sky,
  highlights: <String>['公交车上', '地铁站前', '公共厕所'],
  createModule: FeiBaFenQianModule.new,
);

/// 极简示范游戏模组（修改任意文案或逻辑后，按 Flutter 热重载键 r 即可实时看到更新）
class FeiBaFenQianModule extends EraModule {
  @override
  String get id => 'feiba_fenqian';

  @override
  String get name => '飞爸坟前';

  @override
  String get version => '1.1.4';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    // 1. 元信息与开局状态
    reg.meta = const GameMeta(
      id: 'feiba_fenqian',
      title: '飞爸坟前',
      subtitle: '嚯嚯嚯，还准备了道具哦',
      version: '1.1.4',
      author: '够顺',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['上午', '下午', '夜晚'],
      money: 200,
      startLocationId: 'camp',
      masterId: 'shunfei',
      targetId: 'feima',
      inventory: <String, int>{'herbal_tea': 2},
    );

    // 2. 地点
    reg.registerLocation(
      const LocationDefinition(
        id: 'camp',
        name: '公交车上',
        description: '公交车上。',
        connectedIds: <String>['ruin_gate'],
      ),
    );
    reg.registerLocation(
      const LocationDefinition(
        id: 'ruin_gate',
        name: '飞门遗迹',
        description: '长满青苔的古代飞门，门扉上刻着微弱发光的白粥。',
        connectedIds: <String>['camp'],
      ),
    );

    // 3. 角色
    reg.registerCharacter(
      Character(
        id: 'shunfei',
        name: '张顺飞',
        title: '初入飞门的冒险者',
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
        id: 'feima',
        name: '飞马',
        title: '菲戈的木琴',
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
        name: '迎宾酒',
        description: '驱散疲惫的冰红茶，恢复 200 体力与 150 气力。',
        type: ItemType.consumable,
        price: 40,
        onUse: (_) => Sequence([
          Mutate((tx) => tx
            ..hp(200)
            ..sp(150)),
          const Narrate('清香的迎宾酒下肚，体力 +200，气力 +150。',
              color: EngineColor.emerald),
        ]),
      ),
    );
    reg.registerItem(
      const ItemDefinition(
        id: 'rune_coin',
        name: '白粥',
        description: '在飞门遗迹附近拾获的纪念品。',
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
          Mutate((tx) => tx
            ..hp(-100)
            ..sp(-60)),
          Narrate(
              '${ctx.master.name} 与 ${ctx.target?.name ?? '同伴'} 在 ${ctx.locationName} 仔细勘察。'),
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
                  const Narrate('咦？这都有飞马干哦（资金 +\$90，好感度 +15）！',
                      color: EngineColor.emerald),
                ]),
              _ =>
                const Narrate('暂时没有特别发现，但熟悉了周围地形。', color: EngineColor.muted),
            },
          ),
          Mutate((tx) => tx.advanceTime(1)),
        ]),
      ),
    );

    reg.registerCommand(
      EraCommand(
        id: 2,
        name: '休整',
        category: '日常',
        priority: 100,
        body: (ctx) => Sequence([
          Mutate((tx) => tx
            ..hp(300)
            ..sp(250)
            ..advanceTime(1)),
          Narrate('${ctx.master.name}在公共厕所稍作歇息，与老鼠蟑螂交朋友（体力 +300，气力 +250）。',
              color: EngineColor.sky),
        ]),
      ),
    );

    reg.registerCommand(
      EraCommand(
        id: 3,
        name: '干飞马',
        category: '日常',
        priority: 100,
        available: (ctx) => ctx.base('体力') >= 100,
        body: (ctx) => Sequence([
          Mutate((tx) => tx
            ..hp(-300)
            ..sp(-250)
            ..advanceTime(1)),
          switch (ctx.master.getBase('气力').current) {
            > 250 => Narrate(
                '${ctx.master.name}在${ctx.locationName}干飞马（体力 -300，气力 -250）。',
                color: EngineColor.sky),
            _ => Say(ctx.master.name, '哎哟，我肚肚好疼哦!')
          },
        ]),
      ),
    );

    // 6. 条件事件示例：首次抵达石门遗迹触发
    reg.registerEvent(
      EraEvent(
        id: 'evt_first_ruin',
        title: '初见飞门',
        trigger: EngineLifecycleEvent.onLocationChanged,
        once: true,
        when: (ctx) => ctx.at('ruin_gate'),
        body: (_) => const Say(
          '飞马',
          '这里就是飞门遗迹了。试试执行「巡查周围」，说不定能找到白粥！',
          color: EngineColor.sky,
        ),
      ),
    );
  }
}
