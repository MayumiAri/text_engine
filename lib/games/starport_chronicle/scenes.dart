import '../../core/era_core.dart';
import 'state_extensions.dart';

/// 根据当前互动目标与时段动态生成问候语的复用组件（Dart 3 模式匹配 + switch 表达式）
class CompanionGreeting extends StatelessEraNode {
  const CompanionGreeting();

  @override
  EraNode build(EraContext ctx) => switch ((ctx.target?.id, ctx.timeSlot)) {
    ('aria', 3) => const Say(
      '艾莉亚',
      '深夜的档案室最安静，正好适合核对星轨坐标。',
      color: EngineColor.rose,
    ),
    ('aria', _) => const Say(
      '艾莉亚',
      '今天的航运卷宗已经归档完毕，你有发现新的线索吗？',
      color: EngineColor.defaultText,
    ),
    ('kael', 0) => const Say(
      '凯尔',
      '早啊！刚给飞艇换完黄铜阀门，今天去哪转转？',
      color: EngineColor.sky,
    ),
    ('kael', _) => const Say(
      '凯尔',
      '旧港的风向不错，随时可以帮你打听消息。',
      color: EngineColor.sky,
    ),
    _ => Narrate('${ctx.locationName}的海风正轻轻拂过。', color: EngineColor.muted),
  };
}

/// 统一格式的收益/变动提示组件
class DeltaSummary extends StatelessEraNode {
  final List<String> entries;
  final EngineColor color;

  const DeltaSummary(this.entries, {this.color = EngineColor.emerald});

  @override
  EraNode build(EraContext ctx) => Narrate(
    '变动：${entries.join(' · ')}',
    color: color,
  );
}

/// 「星港情报板」示范子场景：完全用 build(ctx) + 原生 Dart 集合 if / switch 表达
class HarborBoardScene extends EraScene {
  @override
  String get id => 'harbor_board';

  @override
  String get title => '星港情报板';

  @override
  EraNode build(EraContext ctx) {
    final alreadyReadToday = ctx.flag<int>('board_last_day') == ctx.day;

    return Sequence([
      Heading(
        '星港情报板',
        subtitle: '第 ${ctx.day} 天 · ${ctx.timeSlotName} · 航运与传闻汇总',
        color: EngineColor.sky,
      ),
      const CompanionGreeting(),
      const SpacerLine(),
      const RuleLine(title: '近期热点'),
      Narrate(
        switch (ctx.timeSlot) {
          0 => '· 早班飞艇准点靠岸，旧港市集的咖啡摊刚刚出炉新品。',
          1 => '· 海风事务所贴出了数张高额寻物委托，适合具备交涉或洞察专长的调查员。',
          2 => '· 夕阳沉入外海，崖顶旧观星台的雾气逐渐散去。',
          _ => '· 深夜的星港静谧无声，唯有钟楼灯火仍亮着。',
        },
      ),
      if (!ctx.hasItem('astrolabe_shard') && !ctx.astrolabeDecoded)
        const Narrate(
          '· 传闻：旧观星台坍塌石柱附近偶尔能发现镌刻星轨的古旧残片。',
          color: EngineColor.amber,
        )
      else if (ctx.astrolabeDecoded)
        const Narrate(
          '· 学院快讯：失落百年的『银潮航线』残片译本已正式收录入馆！',
          color: EngineColor.emerald,
        ),
      const SpacerLine(),
      if (!alreadyReadToday)
        ActionButton(
          label: '抄录今日航运线索（洞察经验 +10）',
          category: '情报',
          color: EngineColor.accent,
          onPressed: (c) => Sequence([
            Mutate(
              (tx) => tx
                ..exp('探索经验', 10)
                ..flag('board_last_day', c.day),
            ),
            const Notice('你记下了今日的潮汐与商船动向（探索经验 +10）。', tone: CalloutTone.success),
            const Pause(prompt: '点击或按回车返回情报板...'),
          ]),
        )
      else
        const Narrate('今日的公开情报已经整理完毕，明天再来看看吧。', color: EngineColor.muted),
      const SpacerLine(),
      ActionButton(
        commandId: 0,
        label: '[0] 返回主场景',
        category: '系统',
        color: EngineColor.muted,
        onPressed: (_) => const PopScene(),
      ),
    ]);
  }
}
