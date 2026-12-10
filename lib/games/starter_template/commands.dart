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

  reg.registerCommand(
    EraCommand(
      id: 3,
      name: '试用营地信标',
      category: '日常',
      description: '设置电台呼号，在倒计时内选定频道。',
      locationIds: const ['camp'],
      cost: CommandCost.base('体力', 40),
      body: _buildBeaconTest,
    ),
  );
}

EraNode _buildBeaconTest(EraContext ctx) => Sequence([
  const Narrate('营地电台亮起了待机灯。先录入呼号，再调到同伴守听的频道。'),
  ReadInput(
    InputRequest.text(
      prompt: '输入三位电台呼号',
      defaultValue: '007',
      allowCancel: true,
      validate: (value) =>
          RegExp(r'^[0-9]{3}$').hasMatch(value) ? null : '呼号必须是三位数字。',
    ),
    onResult: (_, response) => response.value == null
        ? const Narrate('你关掉了信标，结束本次试机。')
        : _selectBeaconChannel(response.value!),
  ),
]);

EraNode _selectBeaconChannel(String callSign) => Sequence([
  Narrate('登记的呼号是 $callSign。同伴留言：我守在 3 号频道。'),
  ReadInput(
    InputRequest.integer(
      prompt: '输入频道（1–9）',
      defaultValue: 3,
      timeout: const Duration(seconds: 12),
      allowCancel: true,
      validate: (value) => value >= 1 && value <= 9 ? null : '频道范围是 1–9。',
    ),
    onResult: (_, response) {
      final channel = response.value;
      if (channel == null) return const Narrate('你关掉了信标，结束本次试机。');
      return Sequence([
        if (response.end == InputEnd.timedOut)
          Narrate('倒计时结束，信标自动调到 $channel 号频道。'),
        if (channel == 3) ...[
          Say('营地守听员', '$callSign，$callSign，信号清楚，收到请回营。'),
          Mutate((tx) => tx.exp('探索经验', 10)),
          const Notice('探索经验 +10', title: '信标联络成功'),
        ] else
          Narrate('$channel 号频道只有杂音，本次试机结束。'),
        Mutate((tx) => tx.advanceTime(1)),
      ]);
    },
  ),
]);
