import '../../core/era_core.dart';
import 'characters/characters.dart';
import 'state_extensions.dart';

export 'delta_summary.dart';

/// 渲染当前同伴的问候，无专属问候时显示环境旁白。
class CompanionGreeting extends StatelessEraNode {
  const CompanionGreeting();

  @override
  EraNode build(EraContext ctx) =>
      buildCompanionGreeting(ctx) ??
      Narrate('${ctx.locationName}的海风正轻轻拂过。', color: EngineColor.muted);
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
