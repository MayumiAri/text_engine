import '../../core/era_core.dart';
import 'state_extensions.dart';

void registerStarterCommands(EngineRegistry reg) {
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
                  '发现了一些有价值的古旧器物（资金 +\$90，好感度 +15）！',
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
      name: '营地休整',
      category: '日常',
      priority: 100,
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(300)
          ..sp(250)
          ..advanceTime(1)),
        const Narrate('你在营火旁稍作歇息（体力 +300，气力 +250）。', color: EngineColor.sky),
      ]),
    ),
  );
}
