import '../../core/era_core.dart';
import 'scenes.dart';
import 'state_extensions.dart';

void registerStarportCommands(EngineRegistry reg) {
  // [001] 深入交谈：复用 CompanionGreeting + CheckNode switch 分支
  reg.registerCommand(
    EraCommand(
      id: 1,
      name: '深入交谈',
      category: '交流',
      description: '与当前目标交流见闻，进行一次交涉检定以加深羁绊。',
      priority: 120,
      available: (ctx) => ctx.target != null && ctx.sp >= 80,
      body: (ctx) => Sequence([
        Mutate((tx) => tx.sp(-80)),
        Narrate('${ctx.master.name} 在 ${ctx.locationName} 找了个安静的角落，与 ${ctx.target!.name} 聊起星港近况。'),
        const CompanionGreeting(),
        CheckNode(
          request: const CheckRequest(
            label: '交流共鸣',
            abilityKey: '交涉',
            difficulty: 14,
            talentBonuses: <String, int>{'冷静': 2},
          ),
          builder: (c, res) => switch (res.outcome) {
            CheckOutcome.criticalSuccess => Sequence([
              Mutate((tx) => tx..favor(40)..exp('委托经验', 15)),
              Narrate('${c.target!.name} 兴致高昂地分享了许多鲜为人知的往事！', color: EngineColor.amber, bold: true),
              const DeltaSummary(['好感度 +40', '委托经验 +15'], color: EngineColor.rose),
            ]),
            CheckOutcome.success => Sequence([
              Mutate((tx) => tx..favor(28)..exp('委托经验', 10)),
              Narrate('话题恰到好处地契合了 ${c.target!.name} 的兴趣，交谈气氛十分融洽。', color: EngineColor.rose),
              const DeltaSummary(['好感度 +28', '委托经验 +10'], color: EngineColor.rose),
            ]),
            _ => Sequence([
              Mutate((tx) => tx.favor(10)),
              Narrate('虽然中途略有冷场，但 ${c.target!.name} 还是认真听完了你的讲述。', color: EngineColor.muted),
              const DeltaSummary(['好感度 +10'], color: EngineColor.muted),
            ]),
          },
        ),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // [002] 整理委托档案
  reg.registerCommand(
    EraCommand(
      id: 2,
      name: '整理委托档案',
      category: '日常',
      description: '在海风事务所或广场整理卷宗，稳定获取酬金与经验。',
      priority: 110,
      locationIds: const <String>['guild_hall', 'harbor_square'],
      available: (ctx) => ctx.hp >= 180,
      body: (ctx) => Sequence([
        Mutate((tx) => tx..hp(-180)..sp(-100)..money(160)..exp('委托经验', 15)),
        Narrate('${ctx.master.name} 有条不紊地核对了当周的航运委托清单。'),
        const DeltaSummary(['资金 +\$160', '委托经验 +15', '体力 -180', '气力 -100'], color: EngineColor.amber),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // [003] 港畔小憩
  reg.registerCommand(
    EraCommand(
      id: 3,
      name: '港畔小憩',
      category: '日常',
      description: '暂停手头工作，吹着海风恢复大量体力与气力。',
      priority: 105,
      body: (ctx) => Sequence([
        Mutate((tx) => tx..hp(420)..sp(380)),
        Narrate(
          switch (ctx.timeSlot) {
            0 => '清晨带着咸味的海风扑面而来，${ctx.master.name} 很快恢复了精力。',
            2 => '金红色的落日洒满堤岸，${ctx.master.name} 静静听着潮声舒缓疲劳。',
            3 => '星光倒映在安静的港湾里，${ctx.master.name} 小睡了片刻。',
            _ => '${ctx.master.name} 在海风中闭目养神，紧绷的神经渐渐舒缓下来。',
          },
          color: EngineColor.sky,
        ),
        const DeltaSummary(['体力 +420', '气力 +380']),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // [004] 勘察星穹遗迹
  reg.registerCommand(
    EraCommand(
      id: 4,
      name: '勘察星穹遗迹',
      category: '探索',
      description: '在旧观星台搜寻古历铭文，通过洞察检定有机会发现古代星盘碎片。',
      priority: 115,
      locationIds: const <String>['observatory'],
      available: (ctx) => ctx.hp >= 150,
      body: (_) => Sequence([
        Mutate((tx) => tx..hp(-150)..sp(-120)),
        CheckNode(
          request: const CheckRequest(
            label: '遗迹洞察',
            abilityKey: '洞察',
            difficulty: 15,
            talentBonuses: <String, int>{'敏锐': 2},
          ),
          builder: (c, res) => switch (res.outcome) {
            CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
              Mutate((tx) => tx..exp('探索经验', 25)..money(120)),
              if (!c.hasItem('astrolabe_shard') && !c.astrolabeDecoded)
                Sequence([
                  Mutate((tx) => tx.give('astrolabe_shard')),
                  const Narrate(
                    '你在坍塌的石柱缝隙中拂去灰尘，发现了一枚镌刻着星轨坐标的金属碎片！',
                    color: EngineColor.amber,
                    bold: true,
                  ),
                ])
              else
                const Narrate('你记录下了一组新的星象刻痕，将其拓本出售给了学院（+\$120）。', color: EngineColor.emerald),
            ]),
            _ => Sequence([
              Mutate((tx) => tx.exp('探索经验', 8)),
              const Narrate('海雾遮蔽了穹顶刻痕，你只勉强记录了外围结构（探索经验 +8）。', color: EngineColor.muted),
            ]),
          },
        ),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // [005] 解读星盘残片（触发分支剧情图）
  reg.registerCommand(
    EraCommand(
      id: 5,
      name: '解读星盘残片',
      category: '剧情',
      description: '带着古代星盘碎片，邀请艾莉亚共同解读。',
      priority: 130,
      available: (ctx) =>
          ctx.hasItem('astrolabe_shard') &&
          ctx.targetIs('aria') &&
          !ctx.astrolabeDecoded,
      body: (_) => const RunStory('aria_archive_talk'),
    ),
  );

  // [006] 查看星港情报板（推入自定义声明式 EraScene）
  reg.registerCommand(
    EraCommand(
      id: 6,
      name: '星港情报板',
      category: '探索',
      description: '翻看广场公告栏上的航运动态与传闻（自定义声明式场景示范）。',
      priority: 106,
      locationIds: const <String>['harbor_square', 'guild_hall'],
      body: (_) => PushScene(HarborBoardScene()),
    ),
  );

  // [101] 承接特殊委托（纯声明式 Menu + CheckNode + switch 表达式）
  reg.registerCommand(
    EraCommand(
      id: 101,
      name: '承接特殊委托',
      category: '委托',
      description: '在海风事务所与雇主面谈，根据策略选择进行检定并赢取高额报酬。',
      priority: 118,
      locationIds: const <String>['guild_hall'],
      available: (ctx) => ctx.hp >= 220 && ctx.sp >= 150,
      body: (_) => Sequence([
        const Narrate('事务所柜台前，一位身着深蓝大衣的商船船长正焦急地寻找可靠的调查员。'),
        const Say('商船船长', '我的一箱精密航海仪器在卸货时不知所踪，你打算怎么接手？', color: EngineColor.amber),
        const SpacerLine(),
        Menu(
          title: '选择调查方案：',
          options: <MenuOption>[
            MenuOption(
              label: '直接询问码头搬运工（交涉检定 DC 14，高额报酬）',
              next: _commissionPlanNode(
                abilityKey: '交涉',
                label: '码头交涉取证',
                talent: '冷静',
                expReward: 25,
              ),
            ),
            MenuOption(
              label: '仔细勘察货舱残留痕迹（洞察检定 DC 14，额外经验）',
              next: _commissionPlanNode(
                abilityKey: '洞察',
                label: '货舱痕迹追踪',
                talent: '敏锐',
                expReward: 35,
              ),
            ),
            const MenuOption(
              label: '婉拒这单紧急委托（不消耗体力与时间）',
              color: EngineColor.muted,
              next: Narrate('你礼貌地表示目前日程已满，船长点头致意后转向其他调查员。', color: EngineColor.muted),
            ),
          ],
        ),
      ]),
    ),
  );

  // [102] 协同体能特训（Menu + Eval 惰性判定经验升级）
  reg.registerCommand(
    EraCommand(
      id: 102,
      name: '协同专项特训',
      category: '成长',
      description: '消耗体力进行专项训练，累积足够经验后直接提升能力等级。',
      priority: 108,
      locationIds: const <String>['harbor_square', 'observatory'],
      available: (ctx) => ctx.hp >= 250,
      body: (_) => Menu(
        title: '选择本次特训科目：',
        options: <MenuOption>[
          MenuOption(label: '体术耐力训练（提升 体术 经验）', next: _trainingPlanNode('体术')),
          MenuOption(label: '辩论与礼仪演练（提升 交涉 经验）', next: _trainingPlanNode('交涉')),
          MenuOption(label: '星图与速记训练（提升 洞察 经验）', next: _trainingPlanNode('洞察')),
        ],
      ),
    ),
  );
}

EraNode _commissionPlanNode({
  required String abilityKey,
  required String label,
  required String talent,
  required int expReward,
}) {
  return Sequence([
    Mutate((tx) => tx..hp(-220)..sp(-150)),
    CheckNode(
      request: CheckRequest(
        label: label,
        abilityKey: abilityKey,
        difficulty: 14,
        talentBonuses: <String, int>{talent: 2},
      ),
      builder: (ctx, res) => switch (res.outcome) {
        CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
          Mutate((tx) {
            final reward = res.outcome == CheckOutcome.criticalSuccess ? 420 : 280;
            tx
              ..money(reward)
              ..exp('委托经验', expReward);
            if (ctx.target != null) tx.favor(12);
          }),
          Narrate(
            '调查大获成功！你迅速追回了遗失的仪器箱，船长当场支付了 \$${res.outcome == CheckOutcome.criticalSuccess ? 420 : 280} 酬金。',
            color: EngineColor.emerald,
            bold: true,
          ),
          if (ctx.target != null)
            Narrate('同行同伴 ${ctx.target!.name} 对你的专业表现颇为赞赏（好感度 +12）。', color: EngineColor.rose),
        ]),
        _ => Sequence([
          Mutate((tx) => tx..money(80)..exp('委托经验', 12)),
          const Narrate('线索在半途中断，最终只收回了部分线索资料，船长支付了 \$80 车马费。', color: EngineColor.muted),
        ]),
      },
    ),
    Mutate((tx) => tx.advanceTime(2)),
  ]);
}

EraNode _trainingPlanNode(String abilityKey) {
  final expKey = '$abilityKey训练';
  return Sequence([
    Mutate((tx) => tx..hp(-250)..sp(-100)..exp(expKey, 35)),
    Eval((ctx) {
      final currentExp = ctx.exp(expKey);
      final needed = (ctx.abl(abilityKey) + 1) * 30;
      final leveledUp = currentExp >= needed;
      return Sequence([
        Narrate(
          '${ctx.master.name} 完成了高强度的【$abilityKey】专项训练（$expKey +35，当前 $currentExp）。',
          color: EngineColor.sky,
        ),
        if (leveledUp) ...[
          Mutate((tx) {
            tx.abl(abilityKey, 1);
            tx.run((s) => s.master.experiences[expKey] = currentExp - needed);
          }),
          Eval(
            (after) => Notice(
              '突破瓶颈！${after.master.name} 的【$abilityKey】等级提升至 Lv.${after.abl(abilityKey)}！',
              title: '能力晋升',
              tone: CalloutTone.success,
            ),
          ),
        ],
        if (ctx.targetIs('kael') && abilityKey == '体术') ...[
          Mutate((tx) => tx.favor(20)),
          const Narrate('凯尔兴致勃勃地陪你对练了一场（凯尔好感度 +20）。', color: EngineColor.rose),
        ],
      ]);
    }),
    Mutate((tx) => tx.advanceTime(1)),
  ]);
}
