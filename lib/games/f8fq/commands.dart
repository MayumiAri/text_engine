import '../../core/era_core.dart';
import 'state_extensions.dart';

void registerFeibaCommands(EngineRegistry reg) {
  reg.registerCommand(
    EraCommand(
      id: 1,
      name: '巡查周围',
      category: '探索',
      priority: 110,
      available: (ctx) => ctx.hp >= 100,
      body: (ctx) => Sequence([
        Mutate((tx) => tx
          ..hp(-100)
          ..sp(-60)),
        Narrate(
          '${ctx.master.name} 与 ${ctx.target?.name ?? '同伴'} 在 ${ctx.locationName} 仔细勘察。',
        ),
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
                const Narrate(
                  '咦？这都有飞马干哦（资金 +\$90，好感度 +15）！',
                  color: EngineColor.emerald,
                ),
              ]),
            _ => const Narrate(
                '暂时没有特别发现，但熟悉了周围地形。',
                color: EngineColor.muted,
              ),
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
        Narrate(
          '${ctx.master.name}在${ctx.locationName}的公共厕所中稍作歇息，与老鼠蟑螂交朋友。\n（体力 +300，气力 +250）',
          color: EngineColor.sky,
        ),
      ]),
    ),
  );

  reg.registerCommand(EraCommand(
      id: 3,
      category: '日常',
      name: '摆摊',
      priority: 100,
      available: (ctx) => ctx.hp >= 100,
      body: (_) => Sequence([
            Mutate((tx) => tx
              ..hp(-100)
              ..sp(-100)
              ..money(1)
              ..advanceTime(1)),
            Eval((ctx) => Narrate(
                '${ctx.name}在${ctx.locationName}摆了一${ctx.timeSlotName}摊，赚了8分钱。\n（体力-100，气力-100，资金+0.08 向上取整=1元）'))
          ])));

  reg.registerCommand(
    EraCommand(
      id: 4,
      name: '干飞马',
      category: '日常',
      priority: 100,
      available: (ctx) => ctx.hp >= 100,
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(-300)
          ..sp(-250)
          ..advanceTime(1)),
        Eval(
          (c) => switch (c.sp) {
            > 250 => Narrate(
                '${c.master.name}在${c.locationName}干飞马（体力 -300，气力 -250）。',
                color: EngineColor.sky,
              ),
            _ => Say(c.master.name, '哎哟，我肚肚好疼哦!'),
          },
        ),
      ]),
    ),
  );
}
