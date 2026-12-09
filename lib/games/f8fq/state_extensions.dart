import '../../core/era_core.dart';

/// 抽象名场面图鉴条目定义（共 12 项经典名场面）
class FeibaMeme {
  final String id;
  final String title;
  final String quote;
  final String hint;
  final String lore;

  const FeibaMeme({
    required this.id,
    required this.title,
    required this.quote,
    required this.hint,
    required this.lore,
  });
}

/// 全部 12 项可收集抽象名场面图鉴
const List<FeibaMeme> feibaMemes = <FeibaMeme>[
  FeibaMeme(
    id: 'meme_eight_cents',
    title: '八分钱创业神话',
    quote: '「摆了一上午摊，赚了 8 分钱，向上取整等于 1 元！」',
    hint: '在【地铁站前】执行「地铁站摆摊」即可收录。',
    lore: '梦想从地铁站前的折叠小桌开始，哪怕收入只有八分钱，气势也不能输。',
  ),
  FeibaMeme(
    id: 'meme_toilet_friend',
    title: '公厕老友记',
    quote: '「在公共厕所中稍作歇息，与老鼠蟑螂交朋友。」',
    hint: '在【公共厕所】休整或避风头时收录。',
    lore: '当全网弹幕铺天盖地时，只有寂静的公共厕所隔间能带来片刻宁静。',
  ),
  FeibaMeme(
    id: 'meme_tummy_ache',
    title: '肚肚好疼，但是没事',
    quote: '「哎哟我肚肚好疼啊……（滑下电竞椅）……但是没事。」',
    hint: '执行「腹痛大戏」或心态骤降滑落座椅时收录。',
    lore: '极动与极静的无缝切换，被水友尊为直播界精神状态最稳定的表演艺术。',
  ),
  FeibaMeme(
    id: 'meme_rocket',
    title: '咦？这都有火箭收啊',
    quote: '「咦？这都有火箭收啊？嚯嚯嚯……谢谢大师兄的火箭！」',
    hint: '前往【武汉酒店】并在沙发上发呆开播即可触发。',
    lore: '武汉酒店沙发瘫坐半小时一言不发，却莫名喜提大火箭的世纪名场面。',
  ),
  FeibaMeme(
    id: 'meme_mouth_hard',
    title: '问号点到广安老家',
    quote: '「这把真不是我的问题，是对面太针对我了！」',
    hint: '在直播《英雄联盟》翻车后强行嘴硬复盘即可收录。',
    lore: '哪怕战绩惨不忍睹、队友问号一路点到广安，也绝不承认自己操作变形。',
  ),
  FeibaMeme(
    id: 'meme_6324_ping',
    title: '电竞李伯清',
    quote: '「嗨呀，真的抽象！来听老八给你摆一哈龙门阵！」',
    hint: '在【成都 6324 工作室】找李赣听散打评书即可收录。',
    lore: '李赣以川味散打评书和 24 小时直播起家，一手缔造了 6324 抽象江湖。',
  ),
  FeibaMeme(
    id: 'meme_phone_crisis',
    title: '6324 外放危机',
    quote: '「快挂电话！别开外放啊老八——超管来了！」',
    hint: '第 5 天起前往【成都 6324 工作室】触发关键历史事件。',
    lore: '一通突如其来的神秘外放电话，彻底改写了抽象工作室与所有成员的命运。',
  ),
  FeibaMeme(
    id: 'meme_bible',
    title: '《抽象圣经》诞生夜',
    quote: '「辣针滴牛啤！五分钟高密度川渝方言输出！」',
    hint: '提升孙笑川好感度并在【成都 6324 工作室】触发专属剧情。',
    lore: '经济窘迫与满屏弹幕夹击之下，带带大师兄在镜头前留下了传世五分钟。',
  ),
  FeibaMeme(
    id: 'meme_scapegoat',
    title: '带带大师兄背锅侠',
    quote: '「坏事全是我干的？微博找到了，凶手就是带带大师兄！」',
    hint: '与孙笑川连麦对线或共同应对舆论即可收录。',
    lore: '互联网上任何离奇新闻的评论区，总能准时出现「幕后主谋孙笑川」的身影。',
  ),
  FeibaMeme(
    id: 'meme_xinba',
    title: '哎呦，这飞哥啊',
    quote: '「哎呦，这飞哥啊！——嚯嚯嚯，大家好我是菲戈。」',
    hint: '前往【斗鱼嘉年华会场】触发线下红毯名场面。',
    lore: '斗鱼嘉年华人群中的一声随口惊叹，直接为张顺飞加冕「菲戈」传说称号。',
  ),
  FeibaMeme(
    id: 'meme_porridge',
    title: '白粥哲学家',
    quote: '「热乎白粥配咸菜，哪怕全网刷屏我自岿然不动。」',
    hint: '食用【热乎白粥】或与飞马品鉴白粥即可收录。',
    lore: '屏幕里是价值千金的虚拟火箭，屏幕外是一碗朴实无华的广安白粥。',
  ),
  FeibaMeme(
    id: 'meme_night_shift',
    title: '二台通宵传说',
    quote: '「主台下播我上场，凌晨三点还有三万水友在熬鹰！」',
    hint: '在【成都 6324 工作室】接班「二台深夜通宵班」即可收录。',
    lore: '6324 副视角深夜档群魔乱舞，却意外锤炼出了最铁打不动的直播抗压体魄。',
  ),
];

/// 多分支结局定义（共 6 大喜剧结局）
class FeibaEnding {
  final String id;
  final String title;
  final String subtitle;
  final String conditionHint;
  final EngineColor color;
  final List<String> paragraphs;

  const FeibaEnding({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.conditionHint,
    required this.color,
    required this.paragraphs,
  });
}

/// 全部 6 大多分支搞笑结局目录
const List<FeibaEnding> feibaEndings = <FeibaEnding>[
  FeibaEnding(
    id: 'godfather_6324',
    title: '结局 I · 抽象教父：新 6324 传奇',
    subtitle: '顶级热度与全员羁绊交汇的真结局',
    conditionHint: '直播热度 ≥ 700，且李赣、孙笑川好感度均 ≥ 80。',
    color: EngineColor.amber,
    paragraphs: <String>[
      '直播季落幕当晚，成都与广安两地连麦的房间热度冲破天际。你端起一杯冰红茶，对着镜头发出标志性的「嚯嚯嚯」干笑，弹幕瞬间刷满整块屏幕。',
      '李赣在镜头另一端拍案叫绝：「嗨呀，老子当年拉你进工作室，就看中你这股雷打不动的抽象圣体！」孙笑川则一边叹气一边刷出压轴超级火箭：「行了行了，以后全网背锅的活儿咱俩五五分！」',
      '飞马默默在桌角放下三碗热气腾腾的白粥。从地铁站前八分钱起家，到扛起新一代直播喜剧大旗——这把，确实是你 C 的。',
    ],
  ),
  FeibaEnding(
    id: 'wuhan_rocket_king',
    title: '结局 II · 武汉火箭王：躺赢的艺术',
    subtitle: '以静制动、无招胜有招的财富结局',
    conditionHint: '持有资金 ≥ ¥2200，或收到火箭 ≥ 2 发且热度 ≥ 450。',
    color: EngineColor.emerald,
    paragraphs: <String>[
      '别人直播拼操作、拼颜值、拼才艺，而你悟透了互联网流量最深奥的真理：只要在酒店沙发上发呆发得足够纯粹，礼物就会自己飞进直播间。',
      '你的银行卡余额一路飙升，武汉酒店甚至专门把你坐过的那张双人沙发裱上铜牌——《菲戈悟道之座》。水友们一边骂你摸鱼，一边忍不住继续刷着大火箭。',
      '面对记者采访成功秘诀，你愣了三秒，露出僵硬又真诚的笑容：「咦？这都有采访啊？嚯嚯嚯……其实也没啥，就是心态稳。」',
    ],
  ),
  FeibaEnding(
    id: 'duo_scapegoat',
    title: '结局 III · 双雄背锅记：大师兄与菲戈',
    subtitle: '与孙笑川惺惺相惜的流量搭档结局',
    conditionHint: '孙笑川好感度 ≥ 100，且已收录「带带大师兄背锅侠」或「《抽象圣经》」。',
    color: EngineColor.rose,
    paragraphs: <String>[
      '工作室风云散尽后，你和孙笑川索性组成了全网最抗压的双人脱口秀组合——一个负责用川渝口音激情输出，一个负责面不改色地兜底复盘。',
      '每当网上出现奇葩新闻，评论区除了「凶手是带带大师兄」，现在又多了一句「帮凶肯定在广安打盲僧」。你们索性把全网调侃做成联名周边，竟意外卖到断货。',
      '孙笑川拍着你的肩膀感慨：「兄弟，全网骂咱俩的时候，只有你陪我连麦到天亮，辣针滴牛啤！」',
    ],
  ),
  FeibaEnding(
    id: 'eight_cents_legend',
    title: '结局 IV · 永远的八分钱摊主',
    subtitle: '执着摆摊、不忘初心的荒诞商业结局',
    conditionHint: '累计摆摊 ≥ 5 次，且已收录「八分钱创业神话」。',
    color: EngineColor.sky,
    paragraphs: <String>[
      '经过十五天的风风雨雨，你发现直播间的节奏太浮躁，还是地铁站前那张折叠小桌最踏实。哪怕一上午依然只赚八分钱（向上取整一块钱），你依然乐此不疲。',
      '奇妙的是，越来越多全国各地的水友专程坐地铁来打卡你的小摊，只为花一块钱买你亲手递出的一杯冰红茶，再合张影喊一句「菲戈今天顺不顺」。',
      '地铁站前就此诞生了全国最离谱的网红地标，而你依旧淡定地数着硬币：「嚯嚯嚯，今天又是向上取整的好日子。」',
    ],
  ),
  FeibaEnding(
    id: 'toilet_philosopher',
    title: '结局 V · 公厕哲学家：但是没事',
    subtitle: '阅尽风波、心态归于虚无的佛系喜剧结局',
    conditionHint: '在公共厕所休整/稳心态 ≥ 4 次，或曾触发心态极限滑落座椅。',
    color: EngineColor.violet,
    paragraphs: <String>[
      '这一季直播你经历了无数大起大落：连跪十把被点问号、弹幕节奏铺天盖地、甚至好几次捂着肚子滑下电竞椅。但每一次，你都会准时爬起来说一句：「但是没事。」',
      '你在公共厕所与老鼠蟑螂结下了跨越物种的深厚友谊，并顺手写了一本《论如何在百万弹幕中保持情绪稳定》的电子小册子，意外在职场打工人圈层爆火。',
      '如今你成了公认的「反内耗大师」。无论生活给你抛出什么难题，你都只是喝口白粥，微笑回应：「哎哟我肚肚好疼啊……但是没事。」',
    ],
  ),
  FeibaEnding(
    id: 'porridge_streamer',
    title: '结局 VI · 佛系白粥小主播',
    subtitle: '平淡真实、细水长流的草根日常结局',
    conditionHint: '完成 15 天直播季的标准兜底结局。',
    color: EngineColor.accent,
    paragraphs: <String>[
      '十五天转瞬即逝。你没能一夜暴富，也没有彻底凉透，依旧在广安出租屋里守着那台老电脑、那把嘎吱响的电竞椅，和一碗热腾腾的白粥。',
      '偶尔去看看李老八的新段子，偶尔和大师兄在微信上互发两张离谱表情包，偶尔和飞马在地铁口吹吹晚风。直播间里那群嘴硬又爱凑热闹的水友，也像老邻居一样每天准时来报到。',
      '关掉摄像头前，你习惯性地复盘了一句：「今天这几把其实真不是我的问题……行了，明天继续开播，嚯嚯嚯！」',
    ],
  ),
];

/// 按优先级判定当前状态对应的结局
FeibaEnding evaluateFeibaEnding(EraContext ctx) {
  if (ctx.heat >= 700 &&
      ctx.favorOf('ligan') >= 80 &&
      ctx.favorOf('sunxiaochuan') >= 80) {
    return feibaEndings[0];
  }
  if (ctx.money >= 2200 || (ctx.rocketsReceived >= 2 && ctx.heat >= 450)) {
    return feibaEndings[1];
  }
  if (ctx.favorOf('sunxiaochuan') >= 100 &&
      (ctx.hasMeme('meme_scapegoat') || ctx.hasMeme('meme_bible'))) {
    return feibaEndings[2];
  }
  if (ctx.stallCount >= 5 && ctx.hasMeme('meme_eight_cents')) {
    return feibaEndings[3];
  }
  if (ctx.toiletVisits >= 4 || ctx.tiltCount >= 2) {
    return feibaEndings[4];
  }
  return feibaEndings[5];
}

/// 直播季总天数常量
const int feibaSeasonDays = 15;

/// 《飞爸坟前》只读状态扩展（与 `FeibaTxExt` 成对对称）
extension FeibaContextExt on EraContext {
  String get name => master.name;
  int get hp => base('体力');
  int get hpMax => baseMax('体力');
  int get sp => base('气力');
  int get spMax => baseMax('气力');
  int get heat => base('热度');
  int get heatMax => baseMax('热度');
  int get mind => base('心态');
  int get mindMax => baseMax('心态');

  int get favor => targetBase('好感度');
  int favorOf(String charId) => base('好感度', actor: charId);

  bool get studioClosed => flag<bool>('studio_closed') ?? false;
  bool get endingResolved => flag<bool>('ending_resolved') ?? false;
  String? get endingId => flag<String>('ending_id');

  int get broadcastCount => flag<int>('broadcast_count') ?? 0;
  int get rocketsReceived => flag<int>('rockets_received') ?? 0;
  int get stallCount => flag<int>('stall_count') ?? 0;
  int get toiletVisits => flag<int>('toilet_visits') ?? 0;
  int get tiltCount => flag<int>('tilt_count') ?? 0;

  int get daysRemaining => (feibaSeasonDays - day + 1).clamp(0, feibaSeasonDays);

  bool hasMeme(String memeId) => flag<bool>(memeId) ?? false;

  int get unlockedMemeCount =>
      feibaMemes.where((m) => hasMeme(m.id)).length;

  /// 根据当前热度计算直播间段位称号
  String get streamRankTitle => switch (heat) {
        >= 850 => '全网抽象顶流',
        >= 600 => '斗鱼热门整活区柱石',
        >= 350 => '鬼畜区常客·菲戈',
        >= 150 => '6324 人气熟面孔',
        > 0 => '广安深夜小主播',
        _ => '地铁站摆摊萌新',
      };

  /// 根据热度与心态动态生成当前弹幕风向播报
  String get danmakuTrend {
    if (mind <= 25) return '满屏「哎哟肚肚疼」与问号刷屏，弹幕节奏拉满！';
    if (heat >= 700) return '「嚯嚯嚯」「排面拉满」火箭横幅不断飘过！';
    if (studioClosed) return '「网友张顺飞单飞加油」「6324爷青结」热议中';
    if (heat >= 250) return '「这把真不是我问题」「问号点到广安」弹幕活跃';
    return '零星水友路过：「主播今天去不去6324串门？」';
  }
}

/// 《飞爸坟前》写入事务扩展（配合 `Mutate((tx) => ...)` 使用）
extension FeibaTxExt on StateTx {
  int hp(int delta, {String? actor}) => base('体力', delta, actor: actor);
  int sp(int delta, {String? actor}) => base('气力', delta, actor: actor);
  int heat(int delta) => base('热度', delta);
  int mind(int delta) => base('心态', delta);
  int favor(int delta, {String actor = 'target'}) =>
      base('好感度', delta, actor: actor);

  void unlockMeme(String memeId) => flag(memeId, true);

  int incFlag(String key, [int delta = 1]) {
    final current = (state.getFlag(key) as int?) ?? 0;
    final next = current + delta;
    flag(key, next);
    return next;
  }
}

/// 按 ID 查找抽象名场面图鉴定义（纯 dart:core，零外部依赖）
FeibaMeme? findFeibaMeme(String memeId) {
  for (final m in feibaMemes) {
    if (m.id == memeId) return m;
  }
  return null;
}

/// 收录抽象名场面图鉴节点：若尚未解锁则写入标记并弹出醒目收录通知
class UnlockMemeNode extends StatelessEraNode {
  final String memeId;

  const UnlockMemeNode(this.memeId);

  @override
  EraNode build(EraContext ctx) {
    if (ctx.hasMeme(memeId)) return const EmptyNode();
    final meme = findFeibaMeme(memeId);
    if (meme == null) return const EmptyNode();

    return Sequence([
      Mutate((tx) => tx.unlockMeme(memeId)),
      Eval(
        (c) => Notice(
          '已收录抽象名场面【${meme.title}】（${c.unlockedMemeCount}/${feibaMemes.length}）\n${meme.quote}',
          title: '图鉴解锁',
          tone: CalloutTone.story,
        ),
      ),
    ]);
  }
}

/// 统一格式的数值变动摘要条
class FeibaDeltaSummary extends StatelessEraNode {
  final List<String> entries;
  final EngineColor color;

  const FeibaDeltaSummary(this.entries, {this.color = EngineColor.emerald});

  @override
  EraNode build(EraContext ctx) => Narrate(
        '变动：${entries.join(' · ')}',
        color: color,
      );
}
