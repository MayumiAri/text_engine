import '../../core/era_core.dart';
import 'ligan.dart';
import 'state_extensions.dart';

/// 主场景顶部动态横幅：展示直播季倒计时、直播间段位、图鉴进度与当前同伴一句经典吐槽
class FeibaHubHeader extends StatelessEraNode {
  const FeibaHubHeader();

  @override
  EraNode build(EraContext ctx) {
    final liganHere = ctx.isCharacterHere(liganId);
    final companionLine = switch ((ctx.target?.id, ctx.locationId)) {
      ('ligan', 'studio_6324') => const Say(
          '李赣',
          '嗨呀，电脑都开好了，今天谁上主台谁值二台？',
          speakerColor: EngineColor.amber,
          color: EngineColor.defaultText,
        ),
      ('ligan', _) => const Say(
          '李赣',
          '顺飞啊，在外面转悠别忘了给水友整点节目效果！',
          speakerColor: EngineColor.amber,
          color: EngineColor.defaultText,
        ),
      ('sunxiaochuan', 'studio_6324') => const Say(
          '孙笑川',
          '我手机又炸了，网上有人说昨晚广场舞音响坏了也是我干的……',
          speakerColor: EngineColor.rose,
          color: EngineColor.defaultText,
        ),
      ('sunxiaochuan', 'wuhan_hotel') => const Say(
          '孙笑川',
          '你真就在武汉酒店沙发上瘫着发呆啊？算了，等会儿大师兄给你刷个大的！',
          speakerColor: EngineColor.rose,
          color: EngineColor.defaultText,
        ),
      ('sunxiaochuan', _) => const Say(
          '孙笑川',
          '辣针滴牛啤，走走走，看今天谁又想找咱俩对线。',
          speakerColor: EngineColor.rose,
          color: EngineColor.defaultText,
        ),
      ('feima', 'restroom') => const Say(
          '飞马',
          '这里虽然味儿大点，但起码没人给你刷问号，先歇口气吧。',
          speakerColor: EngineColor.violet,
          color: EngineColor.defaultText,
        ),
      ('feima', _) => const Say(
          '飞马',
          '带好白粥和迎宾酒，不管赚八分钱还是收大火箭，稳住就行！',
          speakerColor: EngineColor.violet,
          color: EngineColor.defaultText,
        ),
      _ => Narrate(
          '弹幕风向：${ctx.danmakuTrend}',
          color: EngineColor.muted,
        ),
    };

    final dayLabel = ctx.endingResolved
        ? '自由整活模式（第 ${ctx.day} 天）'
        : '直播季第 ${ctx.day}/$feibaSeasonDays 天（余 ${ctx.daysRemaining} 天）';

    return Sequence([
      InlineRow([
        Narrate(dayLabel, color: EngineColor.sky, bold: true, newLine: false),
        const Narrate('  ·  ', color: EngineColor.muted, newLine: false),
        Narrate(
          ctx.streamRankTitle,
          color: EngineColor.amber,
          bold: true,
          newLine: false,
        ),
        const Narrate('  ·  ', color: EngineColor.muted, newLine: false),
        Narrate(
          '图鉴 ${ctx.unlockedMemeCount}/${feibaMemes.length}',
          color: EngineColor.violet,
          bold: true,
          newLine: false,
        ),
      ]),
      if (liganHere) const Narrate('你在这里碰见了李赣，他招手问你要不要试播三轮。'),
      companionLine,
    ]);
  }
}

/// 专属自定义子场景：「斗鱼直播间 & 抽象梗图鉴」面板
/// 支持在「直播间情报」「抽象名场面图鉴 (12 项)」「多结局线索 (6 项)」三页间自由切换
class FeibaLiveDashboardScene extends EraScene {
  int _tabIndex = 0;

  @override
  String get id => 'feiba_live_dashboard';

  @override
  String get title => '直播间情报与抽象图鉴';

  @override
  EraNode build(EraContext ctx) {
    final tabTitle = switch (_tabIndex) {
      0 => '直播间总览与贴吧风向',
      1 => '抽象名场面图鉴（${ctx.unlockedMemeCount}/${feibaMemes.length}）',
      _ => '多分支喜剧结局线索（共 ${feibaEndings.length} 项）',
    };

    return Sequence([
      Heading(
        '网友张顺飞 · 直播间情报板',
        subtitle: '$tabTitle · ${ctx.streamRankTitle}',
        color: EngineColor.sky,
      ),
      InlineRow([
        ActionButton(
          commandId: 1,
          label: _tabIndex == 0 ? '[1] ● 直播间总览' : '[1] 直播间总览',
          category: '面板',
          color: _tabIndex == 0 ? EngineColor.accent : EngineColor.muted,
          bold: _tabIndex == 0,
          onPressed: (_) {
            _tabIndex = 0;
            return const EmptyNode();
          },
        ),
        ActionButton(
          commandId: 2,
          label: _tabIndex == 1
              ? '[2] ● 抽象图鉴(${ctx.unlockedMemeCount}/${feibaMemes.length})'
              : '[2] 抽象图鉴(${ctx.unlockedMemeCount}/${feibaMemes.length})',
          category: '面板',
          color: _tabIndex == 1 ? EngineColor.amber : EngineColor.muted,
          bold: _tabIndex == 1,
          onPressed: (_) {
            _tabIndex = 1;
            return const EmptyNode();
          },
        ),
        ActionButton(
          commandId: 3,
          label: _tabIndex == 2 ? '[3] ● 结局线索' : '[3] 结局线索',
          category: '面板',
          color: _tabIndex == 2 ? EngineColor.violet : EngineColor.muted,
          bold: _tabIndex == 2,
          onPressed: (_) {
            _tabIndex = 2;
            return const EmptyNode();
          },
        ),
      ]),
      const RuleLine(),
      switch (_tabIndex) {
        0 => _buildOverviewTab(ctx),
        1 => _buildMemeCatalogTab(ctx),
        _ => _buildEndingsTab(ctx),
      },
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

  EraNode _buildOverviewTab(EraContext ctx) {
    final alreadyCheckedToday = ctx.flag<int>('tieba_last_day') == ctx.day;
    final studioStatus = ctx.studioClosed
        ? '已因外放电话风波解散（单飞独立直播间加成生效中！）'
        : '24 小时运转中（主台 + 深夜二台开放）';

    return Sequence([
      Narrate(
        '房间称号：${ctx.streamRankTitle}    ·    直播季进度：第 ${ctx.day} / $feibaSeasonDays 天',
        color: EngineColor.brightText,
        bold: true,
      ),
      Narrate('弹幕热评：${ctx.danmakuTrend}', color: EngineColor.amber),
      Narrate('6324 态势：$studioStatus', color: EngineColor.sky),
      const SpacerLine(),
      const RuleLine(title: '本季生涯统计'),
      Narrate(
        '· 累计开播：${ctx.broadcastCount} 场   · 收到大火箭：${ctx.rocketsReceived} 发   · 地铁摆摊：${ctx.stallCount} 次',
      ),
      Narrate(
        '· 公厕避风：${ctx.toiletVisits} 次   · 滑下电竞椅：${ctx.tiltCount} 次   · 图鉴收集：${ctx.unlockedMemeCount}/${feibaMemes.length}',
      ),
      Narrate(
        '· 同伴羁绊：李赣 ${ctx.favorOf('ligan')}/200 · 孙笑川 ${ctx.favorOf('sunxiaochuan')}/200 · 飞马 ${ctx.favorOf('feima')}/200',
        color: EngineColor.rose,
      ),
      const SpacerLine(),
      const RuleLine(title: '近期贴吧小道消息'),
      if (!ctx.studioClosed && ctx.day >= 4)
        const Narrate(
          '· 预警：听说成都 6324 工作室最近老接到神秘来电，第 5 天后去串门记得留个心眼！',
          color: EngineColor.crimson,
        )
      else
        const Narrate(
          '· 6324 贴吧：去成都 6324 工作室找李赣听散打评书、跟孙笑川连麦或顶二台通宵班，热度涨得飞快。',
          color: EngineColor.muted,
        ),
      if (!ctx.hasMeme('meme_rocket'))
        const Narrate(
          '· 武汉传闻：乘公交前往【武汉酒店】并在沙发发呆开播，说不定会有神秘大老板刷火箭。',
          color: EngineColor.amber,
        ),
      if (!ctx.hasMeme('meme_xinba'))
        const Narrate(
          '· 嘉年华快讯：【斗鱼嘉年华会场】红毯即将热闹起来，去逛逛也许能收获全新江湖外号！',
          color: EngineColor.emerald,
        ),
      const SpacerLine(),
      if (!alreadyCheckedToday)
        ActionButton(
          commandId: 5,
          label: '[5] 刷抗压/抽象贴吧看今日节奏（整活经验 +15，随机小道）',
          category: '情报',
          color: EngineColor.accent,
          onPressed: (c) => Sequence([
            Mutate(
              (tx) => tx
                ..exp('整活经验', 15)
                ..heat(12)
                ..flag('tieba_last_day', c.day),
            ),
            Notice(
              switch (c.day % 3) {
                0 => '贴吧高楼正在热议你的《英雄联盟》盲僧回旋踢，你默默记下几句高赞段子（整活经验 +15，热度 +12）。',
                1 => '水友把你的「嚯嚯嚯」剪成了鬼畜洗脑神曲，直播间莫名涌进一批吃瓜群众（整活经验 +15，热度 +12）。',
                _ => '你在评论区看到全网又把离奇新闻怪到孙笑川头上，忍不住偷笑出声（整活经验 +15，热度 +12）。',
              },
              title: '贴吧巡逻完毕',
              tone: CalloutTone.success,
            ),
            const Pause(prompt: '点击或按回车返回情报板...'),
          ]),
        )
      else
        const Narrate('今天的贴吧节奏已经刷完了，保护心态，明天再看！', color: EngineColor.muted),
    ]);
  }

  EraNode _buildMemeCatalogTab(EraContext ctx) {
    return Sequence([
      Narrate(
        '已收录 ${ctx.unlockedMemeCount} / ${feibaMemes.length} 个经典名场面：',
        color: EngineColor.amber,
        bold: true,
      ),
      const SpacerLine(),
      for (int i = 0; i < feibaMemes.length; i++) ...[
        if (ctx.hasMeme(feibaMemes[i].id)) ...[
          Narrate(
            '★ [${(i + 1).toString().padLeft(2, '0')}] ${feibaMemes[i].title}',
            color: EngineColor.emerald,
            bold: true,
          ),
          Narrate('    ${feibaMemes[i].quote}', color: EngineColor.brightText),
          Narrate('    ${feibaMemes[i].lore}', color: EngineColor.muted),
        ] else ...[
          Narrate(
            '○ [${(i + 1).toString().padLeft(2, '0')}] ???（尚未收录）',
            color: EngineColor.muted,
            bold: true,
          ),
          Narrate('    线索：${feibaMemes[i].hint}', color: EngineColor.muted),
        ],
      ],
    ]);
  }

  EraNode _buildEndingsTab(EraContext ctx) {
    final preview = evaluateFeibaEnding(ctx);
    return Sequence([
      Notice(
        '按当前数据推算，本季结束时预计达成：【${preview.title}】',
        title: '当前走向预测',
        tone: CalloutTone.info,
      ),
      const SpacerLine(),
      for (final ending in feibaEndings) ...[
        Narrate(
          '${ctx.endingId == ending.id ? '★ ' : '· '}${ending.title}',
          color: ending.color,
          bold: true,
        ),
        Narrate(
          '    ${ending.subtitle} · 达成线索：${ending.conditionHint}',
          color: EngineColor.muted,
        ),
      ],
    ]);
  }
}

/// 直播季多分支结局结算大舞台
class FeibaEndingScene extends EraScene {
  final FeibaEnding ending;

  FeibaEndingScene(this.ending);

  @override
  String get id => 'feiba_ending_${ending.id}';

  @override
  String get title => ending.title;

  @override
  EraNode build(EraContext ctx) {
    return Sequence([
      Heading(
        ending.title,
        subtitle: ending.subtitle,
        color: ending.color,
      ),
      for (final p in ending.paragraphs) ...[
        Narrate(p, color: EngineColor.brightText),
        const SpacerLine(),
      ],
      const RuleLine(title: '本季直播生涯成绩单'),
      Narrate(
        '· 最终称号：${ctx.streamRankTitle}    · 最终资金：${ctx.formatMoney()}',
        color: EngineColor.amber,
        bold: true,
      ),
      Narrate(
        '· 直播热度：${ctx.heat}/${ctx.heatMax}   · 累计开播：${ctx.broadcastCount} 场   · 收获火箭：${ctx.rocketsReceived} 发',
      ),
      Narrate(
        '· 抽象名场面图鉴：${ctx.unlockedMemeCount} / ${feibaMemes.length}',
        color: EngineColor.emerald,
      ),
      Narrate(
        '· 同伴羁绊：李赣 ${ctx.favorOf('ligan')} · 孙笑川 ${ctx.favorOf('sunxiaochuan')} · 飞马 ${ctx.favorOf('feima')}',
        color: EngineColor.rose,
      ),
      const SpacerLine(),
      InlineRow([
        ActionButton(
          commandId: 1,
          label: '[1] 开启全新一季直播',
          category: '结局',
          color: EngineColor.accent,
          bold: true,
          isPrimary: true,
          onPressed: (_) => const StartNewGameNode(),
        ),
        ActionButton(
          commandId: 0,
          label: '[0] 留在当前存档继续自由整活',
          category: '结局',
          color: EngineColor.sky,
          onPressed: (_) => const PopScene(),
        ),
      ]),
    ]);
  }
}
