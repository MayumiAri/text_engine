import '../core/era_core.dart';
import 'chronicle_pack_json.dart';

/// Dart 代码插件指令示例 1：多步交互的「承接特殊委托」
/// 演示创作者如何在 JSON 配置之外，用纯 Dart 编写动态选项、多段分支与属性检定逻辑。
class NegotiateCommissionCommand extends GameCommand {
  const NegotiateCommissionCommand()
      : super(
          id: 101,
          name: '承接特殊委托',
          category: '委托',
          description: '在海风事务所与雇主面谈，根据策略选择进行检定并赢取高额报酬。',
          priority: 118,
          locationIds: const <String>['guild_hall'],
        );

  @override
  bool isAvailable(GameState state) {
    if (!super.isAvailable(state)) return false;
    return state.master.getBase('体力').current >= 220 &&
        state.master.getBase('气力').current >= 150;
  }

  @override
  Future<void> execute(CommandContext ctx) async {
    final master = ctx.state.master;
    ctx.buffer.printL('事务所柜台前，一位身着深蓝大衣的商船船长正焦急地寻找可靠的调查员。');
    ctx.buffer.printL('「我的一箱精密航海仪器在卸货时不知所踪，你打算怎么接手？」', EngineColor.amber);
    ctx.buffer.lineBreak();

    final choice = await ctx.choose(
      const <String>[
        '直接询问码头搬运工（交涉检定 DC 14，高额报酬）',
        '仔细勘察货舱残留痕迹（洞察检定 DC 14，额外经验）',
        '婉拒这单紧急委托（不消耗体力与时间）',
      ],
      title: '选择调查方案：',
    );

    if (choice == 2) {
      ctx.buffer.printL('你礼貌地表示目前日程已满，船长点头致意后转向其他调查员。', EngineColor.muted);
      return;
    }

    master.getBase('体力').modify(-220);
    master.getBase('气力').modify(-150);

    final isNegotiate = choice == 0;
    final result = ctx.performCheck(
      CheckRequest(
        label: isNegotiate ? '码头交涉取证' : '货舱痕迹追踪',
        abilityKey: isNegotiate ? '交涉' : '洞察',
        difficulty: 14,
        talentBonuses: isNegotiate
            ? const <String, int>{'冷静': 2}
            : const <String, int>{'敏锐': 2},
      ),
    );

    if (result.isSuccess) {
      final reward = result.outcome == CheckOutcome.criticalSuccess ? 420 : 280;
      ctx.state.addMoney(reward);
      master.addExp('委托经验', isNegotiate ? 25 : 35);
      ctx.buffer.printL(
        '调查大获成功！你迅速追回了遗失的仪器箱，船长当场支付了 \$$reward 酬金。',
        EngineColor.emerald,
        true,
      );
      if (ctx.state.target != null) {
        ctx.state.target!.getBase('好感度').modify(12);
        ctx.buffer.printL(
          '同行同伴 ${ctx.state.target!.name} 对你的专业表现颇为赞赏（好感度 +12）。',
          EngineColor.rose,
        );
      }
    } else {
      ctx.state.addMoney(80);
      master.addExp('委托经验', 12);
      ctx.buffer.printL(
        '线索在半途中断，最终只收回了部分线索资料，船长支付了 \$80 车马费。',
        EngineColor.muted,
      );
    }

    await ctx.advanceTime(2);
  }
}

/// Dart 代码插件指令示例 2：「体能与战术特训」
/// 演示经验值累积自动触发 ABL 能力升级的纯代码扩展逻辑。
class SparTrainingCommand extends GameCommand {
  const SparTrainingCommand()
      : super(
          id: 102,
          name: '协同体能特训',
          category: '成长',
          description: '消耗体力进行专项训练，累积足够经验后直接提升能力等级。',
          priority: 108,
          locationIds: const <String>['harbor_square', 'observatory'],
        );

  @override
  bool isAvailable(GameState state) {
    if (!super.isAvailable(state)) return false;
    return state.master.getBase('体力').current >= 250;
  }

  @override
  Future<void> execute(CommandContext ctx) async {
    final master = ctx.state.master;
    final choice = await ctx.choose(
      const <String>[
        '体术耐力训练（提升 体术 经验）',
        '辩论与礼仪演练（提升 交涉 经验）',
        '星图与速记训练（提升 洞察 经验）',
      ],
      title: '选择本次特训科目：',
    );

    final abilityKey = switch (choice) {
      0 => '体术',
      1 => '交涉',
      _ => '洞察',
    };
    final expKey = '$abilityKey训练';

    master.getBase('体力').modify(-250);
    master.getBase('气力').modify(-100);
    master.addExp(expKey, 35);

    ctx.buffer.printL(
      '${master.name} 完成了高强度的【$abilityKey】专项训练（$expKey +35，当前 ${master.getExp(expKey)}）。',
      EngineColor.sky,
    );

    final neededForNext = (master.getAbl(abilityKey) + 1) * 30;
    if (master.getExp(expKey) >= neededForNext) {
      master.addAbl(abilityKey, 1);
      master.experiences[expKey] = master.getExp(expKey) - neededForNext;
      ctx.buffer.printCallout(
        '突破瓶径！${master.name} 的【$abilityKey】等级提升至 Lv.${master.getAbl(abilityKey)}！',
        title: '能力晋升',
        tone: CalloutTone.success,
      );
    }

    if (ctx.state.target != null && ctx.state.target!.id == 'kael' && choice == 0) {
      ctx.state.target!.getBase('好感度').modify(20);
      ctx.buffer.printL('凯尔兴致勃勃地陪你对练了一场（凯尔好感度 +20）。', EngineColor.rose);
    }

    await ctx.advanceTime(1);
  }
}

/// 混合扩展示范模组：先加载 JSON 数据包，再挂载自定义 Dart 插件指令与生命周期钩子。
class ChronicleGameModule extends GameModule {
  @override
  String get id => 'starport_chronicle_module';

  @override
  String get name => '星港纪事 · 混合示范模组';

  @override
  String get version => '2.0.0';

  @override
  String get description => '演示 JSON 声明式剧本包与 Dart 代码插件协同扩展。';

  @override
  void onRegister(EraEngine engine) {
    // 1. 加载声明式 JSON 游戏数据包（地点、角色、物品、商店、指令、事件、剧本）
    engine.loadJsonPack(starportChroniclePackJson);

    // 2. 注册 Dart 自定义交互指令
    engine.registerCommand(const NegotiateCommissionCommand());
    engine.registerCommand(const SparTrainingCommand());

    // 3. 挂载生命周期事件钩子：跨天晨间播报与疲劳提醒
    engine.eventBus.on(EngineLifecycleEvent.onDayChanged, (payload) async {
      final state = payload.host.state;
      state.master.getBase('体力').modify(150);
      state.master.getBase('气力').modify(150);
      payload.host.buffer.printCallout(
        '新的一天开始了（第 ${state.day} 天）。经过整夜休整，体力与气力各自然恢复了 150 点。',
        title: '星港晨报',
        tone: CalloutTone.info,
      );
    });

    engine.eventBus.on(EngineLifecycleEvent.onAfterCommand, (payload) async {
      final hp = payload.host.state.master.getBase('体力');
      if (hp.current <= 200) {
        payload.host.buffer.printL(
          '提示：当前体力偏低（${hp.current}/${hp.max}），建议执行「港畔小憩」或使用背包补给品。',
          EngineColor.amber,
        );
      }
    });
  }
}
