import '../../core/era_core.dart';
import 'ligan.dart';
import 'scenes.dart';
import 'state_extensions.dart';

/// 注册《飞爸坟前》全部 13 条核心互动、直播整活、摆摊、休整与情报指令
void registerFeibaCommands(EngineRegistry reg) {
  // ===========================================================================
  // [001] 巡查周围（全地点可用，按地点呈现差异化发现与检定）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 1,
      name: '巡查周围',
      category: '探索',
      description: '在当前地点四处转转找乐子、捡漏或搜集直播素材。',
      priority: 95,
      available: (ctx) => ctx.hp >= 80,
      disabledReason: (_) => '需要 80 体力',
      body: (ctx) => Sequence([
        Mutate((tx) => tx
          ..hp(-80)
          ..sp(-50)),
        Narrate(
          '${ctx.master.name} 与 ${ctx.target?.name ?? '同伴'} 在【${ctx.locationName}】四处溜达，寻找节目素材。',
        ),
        CheckNode(
          request: const CheckRequest(
            label: '素材嗅觉',
            abilityKey: '整活',
            difficulty: 13,
            talentBonuses: <String, int>{'抽象圣体': 2},
          ),
          builder: (c, res) => switch (res.outcome) {
            CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
                Mutate((tx) {
                  tx
                    ..money(90)
                    ..heat(25)
                    ..favor(12);
                  if (c.at('restroom') && !c.hasItem('rune_coin')) {
                    tx.give('rune_coin');
                  }
                }),
                Narrate(
                  switch (c.locationId) {
                    'subway' =>
                      '你在地铁口偶遇一位老水友，对方塞给你一杯迎宾酒还转了笔赞助费！（资金 +¥90，热度 +25，好感 +12）',
                    'studio_6324' =>
                      '你在工作室沙发缝里翻出一盘陈年录像带和几张百元大钞！（资金 +¥90，热度 +25，好感 +12）',
                    'wuhan_hotel' =>
                      '你在酒店走廊拍了段抽象短视频，刚发出去就收获一波转发！（资金 +¥90，热度 +25，好感 +12）',
                    'carnival' =>
                      '你在嘉年华展台顺手帮水友签名合影，意外涨了一波线下人气！（资金 +¥90，热度 +25，好感 +12）',
                    'restroom' =>
                      '你在公厕角落居然发现一只闪闪发光的纪念白瓷碗，顺手捡到水友遗落的红包！（资金 +¥90，热度 +25）',
                    _ => '咦？这都有顺手素材收哦！（资金 +¥90，热度 +25，好感度 +12）',
                  },
                  color: EngineColor.emerald,
                ),
              ]),
            _ => const Narrate(
                '转了一圈暂时没发现什么大新闻，权当饭后消食了。',
                color: EngineColor.muted,
              ),
          },
        ),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // ===========================================================================
  // [002] 休整（公厕中回复拉满并收录「公厕老友记」）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 2,
      name: '休整歇息',
      category: '日常',
      description: '找个安静角落歇口气，在公共厕所中效果翻倍。',
      priority: 90,
      body: (ctx) => ctx.at('restroom')
          ? Sequence([
              Mutate((tx) => tx
                ..hp(360)
                ..sp(300)
                ..mind(25)
                ..incFlag('toilet_visits')
                ..advanceTime(1)),
              const Narrate(
                '张顺飞在公共厕所中安心歇息，与老鼠蟑螂亲切交流人生，烦恼一扫而空。',
                color: EngineColor.sky,
              ),
              const FeibaDeltaSummary(['体力 +360', '气力 +300', '心态 +25'],
                  color: EngineColor.sky),
              const UnlockMemeNode('meme_toilet_friend'),
            ])
          : Sequence([
              Mutate((tx) => tx
                ..hp(260)
                ..sp(220)
                ..mind(10)
                ..advanceTime(1)),
              Narrate(
                '${ctx.master.name}在【${ctx.locationName}】找了个角落靠墙打盹，顺便喝了口温水。',
                color: EngineColor.sky,
              ),
              const FeibaDeltaSummary(['体力 +260', '气力 +220', '心态 +10'],
                  color: EngineColor.sky),
            ]),
    ),
  );

  // ===========================================================================
  // [003] 地铁站摆摊（保留原版「赚了8分钱向上取整=1元」经典梗）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 3,
      name: '地铁站摆摊',
      category: '日常',
      description: '支起折叠小桌卖小玩意，体验八分钱向上取整一元创业路。',
      priority: 105,
      locationIds: const <String>['subway', 'camp'],
      available: (ctx) => ctx.hp >= 100,
      disabledReason: (_) => '需要 100 体力',
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(-100)
          ..sp(-100)
          ..money(1)
          ..heat(15)
          ..incFlag('stall_count')
          ..advanceTime(1)),
        Eval(
          (ctx) => Narrate(
            '${ctx.name}在【${ctx.locationName}】摆了一${ctx.timeSlotName}摊，赚了 8 分钱。\n（体力 -100，气力 -100，资金 +0.08 向上取整 = ¥1，热度 +15）',
            color: EngineColor.amber,
          ),
        ),
        Eval(
          (ctx) => ctx.stallCount >= 3
              ? Sequence([
                  Mutate((tx) => tx
                    ..money(60)
                    ..heat(20)),
                  const Narrate(
                    '有路过的水友认出了你的寸头：「卧槽这不是菲戈吗？来十杯冰红茶！」意外多收了一笔打赏（资金 +¥60，热度 +20）！',
                    color: EngineColor.emerald,
                  ),
                ])
              : const EmptyNode(),
        ),
        const UnlockMemeNode('meme_eight_cents'),
      ]),
    ),
  );

  // ===========================================================================
  // [004] 腹痛大戏·极动极静（保留原版 Eval 气力判断并升级为经典「肚肚疼但是没事」）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 4,
      name: '腹痛大戏·但是没事',
      category: '整活',
      description: '上演直播界极动极静的「哎哟我肚肚好疼啊……但是没事」经典整活。',
      priority: 100,
      available: (ctx) => ctx.hp >= 100,
      disabledReason: (_) => '需要 100 体力',
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(-200)
          ..sp(-250)
          ..heat(45)
          ..advanceTime(1)),
        Eval(
          (c) => switch (c.sp) {
            > 250 => Sequence([
                Mutate((tx) => tx
                  ..money(80)
                  ..mind(8)),
                Narrate(
                  '${c.master.name}在【${c.locationName}】精准拿捏滑落电竞椅的节奏，三秒后淡定坐直：「但是没事。」弹幕笑翻并刷出一波办卡！（资金 +¥80，热度 +45，心态 +8）',
                  color: EngineColor.sky,
                ),
              ]),
            _ => Sequence([
                Mutate((tx) => tx
                  ..mind(-10)
                  ..incFlag('tilt_count')),
                Say(
                  c.master.name,
                  '哎哟，我肚肚好疼哦!……（缓缓滑下座椅三秒后重新坐直）……但是没事。',
                  speakerColor: EngineColor.sky,
                ),
                const Narrate(
                  '弹幕瞬间炸锅：「真摔还是演的？」「快叫120！」「精神状态过于稳定！」（热度 +45，心态 -10）',
                  color: EngineColor.amber,
                ),
              ]),
          },
        ),
        const UnlockMemeNode('meme_tummy_ache'),
      ]),
    ),
  );

  // ===========================================================================
  // [010] 开播打游戏（核心直播玩法：LOL 嘴硬复盘 / CSGO&PUBG / 三角洲 / 武汉沙发发呆）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 10,
      name: '开启游戏直播',
      category: '直播',
      description: '打开直播间打 LOL、PUBG/CSGO、三角洲行动，或在武汉酒店发呆收火箭。',
      priority: 140,
      locationIds: const <String>['guangan_room', 'studio_6324', 'wuhan_hotel'],
      available: (ctx) => ctx.hp >= 120 && ctx.sp >= 80,
      disabledReason: (_) => '需要 120 体力和 80 气力',
      body: (ctx) => Menu(
        title: '今晚直播间准备播点什么？',
        options: <MenuOption>[
          MenuOption(
            label: '《英雄联盟》绝活盲僧/大乱斗（操作检定 · 翻车可强行嘴硬复盘）',
            color: EngineColor.sky,
            next: _buildLolStreamNode(),
          ),
          MenuOption(
            label: '《绝地求生 / CSGO》硬核枪法局（抗压检定 · 高弹幕互动）',
            color: EngineColor.amber,
            next: _buildFpsStreamNode(),
          ),
          MenuOption(
            label: '《三角洲行动》摸金整活局（整活检定 · 稳健赚热度与收益）',
            color: EngineColor.emerald,
            next: _buildDeltaStreamNode(),
          ),
          MenuOption(
            label: '【武汉限定】在酒店沙发瘫坐发呆半小时',
            when: ctx.at('wuhan_hotel'),
            color: EngineColor.rose,
            next: _buildWuhanSofaStreamNode(),
          ),
        ],
      ),
    ),
  );

  // ===========================================================================
  // [011] 6324 二台深夜通宵班（成都 6324 工作室未解散前专属）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 11,
      name: '顶班 6324 深夜二台',
      category: '直播',
      description: '接手抽象工作室最狂野的副视角深夜档，高风险高热度高底薪。',
      priority: 130,
      locationIds: const <String>['studio_6324'],
      visibleWhen: (ctx) => !ctx.studioClosed,
      available: (ctx) => ctx.hp >= 150 && ctx.sp >= 120,
      disabledReason: (_) => '需要 150 体力和 120 气力',
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(-150)
          ..sp(-120)
          ..incFlag('broadcast_count')),
        const Narrate(
          '凌晨两点，主台灯光暗下，你顶着标志性寸头坐进 6324 二台镜头前。弹幕瞬间涌入三万熬鹰水友。',
        ),
        CheckNode(
          request: const CheckRequest(
            label: '二台通宵抗压',
            abilityKey: '抗压',
            difficulty: 15,
            talentBonuses: <String, int>{'抽象圣体': 3},
          ),
          builder: (_, res) => res.isSuccess
              ? Sequence([
                  Mutate((tx) => tx
                    ..money(260)
                    ..heat(95)
                    ..mind(-8)
                    ..favor(18, actor: 'ligan')
                    ..exp('抗压经验', 25)),
                  const Say(
                    '李赣',
                    '嗨呀！昨晚二台全靠顺飞稳住场子，三千块底薪给你加个鸡腿！',
                    speakerColor: EngineColor.amber,
                  ),
                  const FeibaDeltaSummary(
                      ['资金 +¥260', '热度 +95', '李赣好感 +18', '心态 -8']),
                ])
              : Sequence([
                  Mutate((tx) => tx
                    ..money(130)
                    ..heat(65)
                    ..mind(-22)),
                  const Narrate(
                    '凌晨四点弹幕疯狂刷屏整活，你困得睁不开眼，差点在镜头前直接睡着……好在扛到了天亮。',
                    color: EngineColor.amber,
                  ),
                  const FeibaDeltaSummary(
                    ['资金 +¥130', '热度 +65', '心态 -22'],
                    color: EngineColor.amber,
                  ),
                ]),
        ),
        const UnlockMemeNode('meme_night_shift'),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // ===========================================================================
  // [012] 找李赣听散打评书
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 12,
      name: '找李赣听散打评书',
      category: '互动',
      description: '和「电竞李伯清」李老八摆龙门阵，切磋直播整活技巧并提升好感。',
      priority: 120,
      visibleWhen: (ctx) => ctx.isCharacterHere(liganId),
      available: (ctx) => ctx.sp >= 60,
      disabledReason: (_) => '需要 60 气力',
      body: (ctx) => Sequence([
        Mutate((tx) => tx
          ..sp(-60)
          ..setTarget('ligan')),
        Narrate(
          ctx.studioClosed
              ? '你找到单飞后依旧嘴不停的李赣，他泡好一杯盖碗茶，又开始给你复盘当年 6324 的风云往事。'
              : '李赣把椅子往后一仰，手摇折扇，用标志性新津川话给你讲起「电竞李伯清」的起家秘诀。',
        ),
        const Say(
          '李赣',
          '嗨呀，直播这行讲究的是真实！观众看腻了端着架子的，就要看咱这种接地气的——真抽象！',
          speakerColor: EngineColor.amber,
        ),
        Menu(
          title: '如何接李老八的话茬？',
          options: <MenuOption>[
            MenuOption(
              label: '认真记笔记请教查房与控场技巧（整活 Lv 成长，好感 +24）',
              color: EngineColor.emerald,
              next: Sequence([
                Mutate((tx) => tx
                  ..favor(24, actor: 'ligan')
                  ..heat(35)
                  ..exp('整活经验', 30)),
                Eval(
                  (c) => c.exp('整活经验') >= 60 && c.abl('整活') < 6
                      ? Sequence([
                          Mutate((tx) => tx
                            ..abl('整活', 1)
                            ..exp('整活经验', -60)),
                          const Notice('听了老八几堂实战评书，你的【整活】能力提升至下一级！',
                              tone: CalloutTone.success),
                        ])
                      : const EmptyNode(),
                ),
                const FeibaDeltaSummary(['李赣好感 +24', '热度 +35', '整活经验 +30']),
              ]),
            ),
            MenuOption(
              label: '顺口提醒他：「老八，接陌生电话千万别开外放！」',
              color: EngineColor.sky,
              next: Sequence([
                Mutate((tx) => tx
                  ..favor(18, actor: 'ligan')
                  ..mind(10)),
                const Say(
                  '李赣',
                  '哎哟说啥子嘛！我老八身经百战，接个电话还能出什么大事？嚯嚯嚯……',
                  speakerColor: EngineColor.amber,
                ),
                const FeibaDeltaSummary(['李赣好感 +18', '心态 +10'],
                    color: EngineColor.sky),
              ]),
            ),
            MenuOption(
              label: '跟李赣试播三轮',
              when: ctx.isCharacterHere(liganId),
              next: NodeBuilder((_) => inviteLiganToTrial()),
            ),
          ],
        ),
        const UnlockMemeNode('meme_6324_ping'),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // ===========================================================================
  // [013] 与孙笑川连麦对线
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 13,
      name: '与孙笑川连麦对线',
      category: '互动',
      description: '找「带带大师兄」高强度口才切磋，修炼嘴硬功力或一起应对背锅热搜。',
      priority: 120,
      visibleWhen: (ctx) =>
          ctx.at('studio_6324') ||
          ctx.at('carnival') ||
          ctx.targetIs('sunxiaochuan'),
      available: (ctx) => ctx.sp >= 60,
      disabledReason: (_) => '需要 60 气力',
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..sp(-60)
          ..setTarget('sunxiaochuan')),
        const Narrate(
          '你拨通了孙笑川的连麦语音。屏幕那头的大师兄正对着满屏「微博找到了，就是他干的」哭笑不得。',
        ),
        const Say(
          '孙笑川',
          '顺飞你评评理！我人在成都吃冒菜，网上非说昨晚激光笔闪到人是我干的，辣针滴离谱！',
          speakerColor: EngineColor.rose,
        ),
        Menu(
          title: '你怎么配合大师兄整这一出？',
          options: <MenuOption>[
            MenuOption(
              label: '一本正经帮腔复盘，把锅完美甩给对面打野（嘴硬检定）',
              color: EngineColor.rose,
              next: CheckNode(
                request: const CheckRequest(
                  label: '双雄嘴硬辩论',
                  abilityKey: '嘴硬',
                  difficulty: 14,
                  talentBonuses: <String, int>{'绝不认输': 2},
                ),
                builder: (_, res) => res.isSuccess
                    ? Sequence([
                        Mutate((tx) => tx
                          ..favor(28, actor: 'sunxiaochuan')
                          ..heat(60)
                          ..money(110)
                          ..exp('嘴硬经验', 30)),
                        const Say(
                          '孙笑川',
                          '哈哈哈哈行！还是你嘴硬起来有节目效果，直播间礼物都刷起来了！',
                          speakerColor: EngineColor.rose,
                        ),
                        const FeibaDeltaSummary(
                            ['孙笑川好感 +28', '热度 +60', '资金 +¥110']),
                      ])
                    : Sequence([
                        Mutate((tx) => tx
                          ..favor(15, actor: 'sunxiaochuan')
                          ..heat(30)
                          ..mind(-8)),
                        const Narrate(
                          '结果你俩越描越黑，弹幕直接刷满「原来顺飞也是同伙」！',
                          color: EngineColor.amber,
                        ),
                        const FeibaDeltaSummary(
                          ['孙笑川好感 +15', '热度 +30', '心态 -8'],
                          color: EngineColor.amber,
                        ),
                      ]),
              ),
            ),
            MenuOption(
              label: '递上一瓶冰红茶安慰他，顺便聊聊工地往事（稳定加好感 +22，心态 +12）',
              color: EngineColor.emerald,
              next: Sequence([
                Mutate((tx) => tx
                  ..favor(22, actor: 'sunxiaochuan')
                  ..mind(12)
                  ..exp('嘴硬经验', 20)),
                const Say(
                  '孙笑川',
                  '唉，当年在工地搬砖哪想到以后要背全网的锅……算了，兄弟之间不整虚的，干了这瓶冰红茶！',
                  speakerColor: EngineColor.rose,
                ),
                const FeibaDeltaSummary(['孙笑川好感 +22', '心态 +12']),
              ]),
            ),
          ],
        ),
        Eval(
          (c) => c.exp('嘴硬经验') >= 60 && c.abl('嘴硬') < 7
              ? Sequence([
                  Mutate((tx) => tx
                    ..abl('嘴硬', 1)
                    ..exp('嘴硬经验', -60)),
                  const Notice('在大师兄的高强度耳濡目染下，你的【嘴硬】能力提升了 1 级！',
                      tone: CalloutTone.success),
                ])
              : const EmptyNode(),
        ),
        const UnlockMemeNode('meme_scapegoat'),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // ===========================================================================
  // [014] 与飞马品鉴白粥
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 14,
      name: '与飞马品鉴白粥',
      category: '互动',
      description: '和初代老友飞马聊聊白粥哲学、蹭口热粥稳心态并增进羁绊。',
      priority: 110,
      visibleWhen: (ctx) =>
          ctx.isCharacterHere('feima') &&
          (ctx.at('subway') || ctx.at('restroom') || ctx.targetIs('feima')),
      available: (ctx) => ctx.sp >= 40,
      disabledReason: (_) => '需要 40 气力',
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..sp(-40)
          ..hp(90)
          ..mind(16)
          ..favor(22, actor: 'feima')
          ..setTarget('feima')
          ..advanceTime(1)),
        const Say(
          '飞马',
          '来，趁热喝！外面天天吹什么千万签约、顶流大主播，我看都不如这碗白粥实在。',
          speakerColor: EngineColor.violet,
        ),
        const Narrate(
          '你和飞马蹲在路边一人捧着一只白瓷碗，聊起当年刚在地铁站支摊的日子，心情舒畅了不少。',
          color: EngineColor.emerald,
        ),
        const FeibaDeltaSummary(['飞马好感 +22', '体力 +90', '心态 +16']),
        const UnlockMemeNode('meme_porridge'),
      ]),
    ),
  );

  // ===========================================================================
  // [015] 嘉年华红毯整活（斗鱼嘉年华专属高光行动）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 15,
      name: '嘉年华红毯整活',
      category: '整活',
      description: '踏上斗鱼嘉年华线下红毯，与粉丝大主播互动赚取高额热度与商单。',
      priority: 135,
      locationIds: const <String>['carnival'],
      available: (ctx) => ctx.hp >= 120 && ctx.sp >= 100,
      disabledReason: (_) => '需要 120 体力和 100 气力',
      body: (ctx) => Sequence([
        Mutate((tx) => tx
          ..hp(-120)
          ..sp(-100)),
        Narrate(
          ctx.hasItem('carnival_pass')
              ? '你亮出金色【嘉年华红毯通行证】，聚光灯瞬间打在你标志性的寸头上，全场水友齐声大喊「菲戈」！'
              : '你混在嘉年华热闹的人潮中举起手机开启户外直播，寻找镜头前的绝佳整活机会。',
        ),
        CheckNode(
          request: CheckRequest(
            label: '嘉年华线下控场',
            abilityKey: '整活',
            difficulty: ctx.hasItem('carnival_pass') ? 13 : 16,
            talentBonuses: const <String, int>{'抽象圣体': 2, '绝不认输': 1},
          ),
          builder: (_, res) => res.isSuccess
              ? Sequence([
                  Mutate((tx) => tx
                    ..money(ctx.hasItem('carnival_pass') ? 380 : 220)
                    ..heat(ctx.hasItem('carnival_pass') ? 140 : 90)
                    ..mind(10)),
                  Narrate(
                    ctx.hasItem('carnival_pass')
                        ? '你在主舞台一口气复刻了「嚯嚯嚯」与「但是没事」两套绝活，热搜直接冲上前十！（资金 +¥380，热度 +140，心态 +10）'
                        : '你的户外整活引来一大群水友围观打卡，弹幕满屏「排面」！（资金 +¥220，热度 +90，心态 +10）',
                    color: EngineColor.emerald,
                  ),
                ])
              : Sequence([
                  Mutate((tx) => tx
                    ..money(80)
                    ..heat(55)
                    ..mind(-12)),
                  const Narrate(
                    '现场信号断断续续，你在红毯边尴尬站了十分钟，反而被剪成了「社恐菲戈名场面」小火了一把。（资金 +¥80，热度 +55，心态 -12）',
                    color: EngineColor.amber,
                  ),
                ]),
        ),
        Mutate((tx) => tx.advanceTime(1)),
      ]),
    ),
  );

  // ===========================================================================
  // [016] 公厕极限稳心态（公共厕所专属零消费降压）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 16,
      name: '关弹幕极限稳心态',
      category: '日常',
      description: '躲进公共厕所隔间深呼吸，把一切弹幕节奏关在门外，大幅恢复心态。',
      priority: 115,
      locationIds: const <String>['restroom'],
      body: (_) => Sequence([
        Mutate((tx) => tx
          ..mind(40)
          ..sp(120)
          ..incFlag('toilet_visits')
          ..advanceTime(1)),
        const Narrate(
          '你把手机扣在洗手台上，对着镜子搓了把冷水，认真练习了三遍招牌笑容：「嚯嚯嚯……其实真不是我的问题，但是没事。」',
          color: EngineColor.violet,
        ),
        const FeibaDeltaSummary(['心态 +40', '气力 +120'],
            color: EngineColor.violet),
        const UnlockMemeNode('meme_toilet_friend'),
      ]),
    ),
  );

  // ===========================================================================
  // [017] 打开斗鱼直播间 & 抽象梗图鉴面板（全地点可用）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 17,
      name: '直播间与抽象图鉴',
      category: '情报',
      description: '查看直播间段位、弹幕风向、12 项抽象名场面图鉴与 6 大结局线索。',
      priority: 65,
      body: (_) => PushScene(FeibaLiveDashboardScene()),
    ),
  );

  // ===========================================================================
  // [018] 直播季收官结算（满 12 天或高成就后可选提前结算结局）
  // ===========================================================================
  reg.registerCommand(
    EraCommand(
      id: 18,
      name: '召开直播季收官庆典',
      category: '情报',
      description: '条件已成熟！随时开启本季直播生涯的终局结算与多结局评定。',
      priority: 60,
      available: (ctx) =>
          !ctx.endingResolved &&
          (ctx.day >= 12 || ctx.heat >= 800 || ctx.money >= 2500),
      body: (_) => const RunStory('story_season_finale'),
    ),
  );
}

// =============================================================================
// 直播子流程声明式节点树（LOL / FPS / 三角洲 / 武汉沙发）
// =============================================================================

EraNode _buildLolStreamNode() {
  return Sequence([
    Mutate((tx) => tx
      ..hp(-120)
      ..sp(-90)
      ..incFlag('broadcast_count')),
    const Narrate('你点开《英雄联盟》，自信秒锁招牌打野盲僧：「兄弟们看好了，这把英雄海带你们起飞！」'),
    CheckNode(
      request: const CheckRequest(
        label: '峡谷盲僧操作',
        abilityKey: '操作',
        difficulty: 15,
      ),
      builder: (ctx, res) => switch (res.outcome) {
        CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
            Mutate((tx) {
              final bonus = ctx.studioClosed ? 80 : 0;
              tx
                ..money(190 + bonus)
                ..heat(75)
                ..mind(8)
                ..exp('操作经验', 30);
            }),
            const Narrate(
              '一脚惊天回旋踢踢回对面 C 位！弹幕从满屏问号瞬间刷成「？？真让你踢出来了」「菲戈今天够顺」！',
              color: EngineColor.emerald,
            ),
            Eval(
              (c) => c.exp('操作经验') >= 60 && c.abl('操作') < 6
                  ? Sequence([
                      Mutate((tx) => tx
                        ..abl('操作', 1)
                        ..exp('操作经验', -60)),
                      const Notice('手感火热！你的【操作】能力提升至下一级！',
                          tone: CalloutTone.success),
                    ])
                  : const EmptyNode(),
            ),
            FeibaDeltaSummary([
              '资金 +¥${ctx.studioClosed ? 270 : 190}',
              '热度 +75',
              '心态 +8',
            ]),
          ]),
        _ => Sequence([
            const Narrate(
              '团战里你一脚把残血敌方救死扶伤踢回自家泉水！队友疯狂狂点问号，问号一路点回四川广安老家！',
              color: EngineColor.crimson,
            ),
            Menu(
              title: '战绩 0-9-2，队友公屏疯狂发问号，你打算怎么办？',
              options: <MenuOption>[
                MenuOption(
                  label: '绝不认输！开启硬核「嘴硬复盘」（嘴硬检定）',
                  color: EngineColor.amber,
                  next: Sequence([
                    CheckNode(
                      request: const CheckRequest(
                        label: '赛后嘴硬复盘',
                        abilityKey: '嘴硬',
                        difficulty: 14,
                        talentBonuses: <String, int>{'绝不认输': 2},
                      ),
                      builder: (c, mRes) => mRes.isSuccess
                          ? Sequence([
                              Mutate((tx) => tx
                                ..money(140)
                                ..heat(85)
                                ..mind(5)),
                              const Say(
                                '张顺飞',
                                '这把真不是我的问题！你看中单那波兵线没清，对面打野还开了透视似的天天蹲我，换谁来都一样！',
                                speakerColor: EngineColor.sky,
                              ),
                              const Narrate(
                                '水友被你理直气壮的嘴硬彻底笑崩，直播间热度不降反升，办卡刷个不停！（资金 +¥140，热度 +85，心态 +5）',
                                color: EngineColor.emerald,
                              ),
                            ])
                          : Sequence([
                              Mutate((tx) => tx
                                ..money(50)
                                ..heat(55)
                                ..mind(-20)),
                              const Say(
                                '张顺飞',
                                '呃……刚才鼠标突然没电了……真的！嚯嚯嚯……',
                                speakerColor: EngineColor.sky,
                              ),
                              const Narrate(
                                '弹幕拆穿你用的是有线鼠标，满屏「哈哈哈哈哈」把你淹没。（资金 +¥50，热度 +55，心态 -20）',
                                color: EngineColor.amber,
                              ),
                            ]),
                    ),
                    const UnlockMemeNode('meme_mouth_hard'),
                  ]),
                ),
                MenuOption(
                  label: '默默关掉战绩页面喝口水，当无事发生（心态 -12，热度 +35）',
                  color: EngineColor.muted,
                  next: Sequence([
                    Mutate((tx) => tx
                      ..money(60)
                      ..heat(35)
                      ..mind(-12)),
                    const Narrate(
                      '你面无表情地光速点了「再来一局」，弹幕刷起一片「抽象圣体名不虚传」。',
                      color: EngineColor.muted,
                    ),
                    const FeibaDeltaSummary(['资金 +¥60', '热度 +35', '心态 -12'],
                        color: EngineColor.amber),
                  ]),
                ),
              ],
            ),
          ]),
      },
    ),
    Mutate((tx) => tx.advanceTime(1)),
  ]);
}

EraNode _buildFpsStreamNode() {
  return Sequence([
    Mutate((tx) => tx
      ..hp(-120)
      ..sp(-100)
      ..incFlag('broadcast_count')),
    const Narrate('你切到《绝地求生》与《CSGO》连播，戴上耳机全神贯注准备展现枪男实力。'),
    CheckNode(
      request: const CheckRequest(
        label: '枪法与弹幕抗压',
        abilityKey: '抗压',
        difficulty: 14,
        talentBonuses: <String, int>{'抽象圣体': 2},
      ),
      builder: (ctx, res) => res.isSuccess
          ? Sequence([
              Mutate((tx) => tx
                ..money(ctx.studioClosed ? 240 : 170)
                ..heat(70)
                ..mind(5)),
              const Narrate(
                '虽然前半场疯狂描边，但决赛圈你灵性伏地吃鸡！弹幕惊呼：「原来菲戈玩的是心理博弈！」',
                color: EngineColor.emerald,
              ),
              FeibaDeltaSummary([
                '资金 +¥${ctx.studioClosed ? 240 : 170}',
                '热度 +70',
                '心态 +5',
              ]),
            ])
          : Sequence([
              Mutate((tx) => tx
                ..money(80)
                ..heat(60)
                ..mind(-16)),
              const Narrate(
                '刚落地搜满三级套就惨遭快递截胡，你盯着黑白屏幕愣了十秒：「刚才这人肯定有问题！」',
                color: EngineColor.amber,
              ),
              const FeibaDeltaSummary(
                ['资金 +¥80', '热度 +60', '心态 -16'],
                color: EngineColor.amber,
              ),
            ]),
    ),
    Mutate((tx) => tx.advanceTime(1)),
  ]);
}

EraNode _buildDeltaStreamNode() {
  return Sequence([
    Mutate((tx) => tx
      ..hp(-110)
      ..sp(-80)
      ..incFlag('broadcast_count')),
    const Narrate('你打开《三角洲行动》开启摸金撤离局，嘴里碎碎念着「这把发财了兄弟们」。'),
    CheckNode(
      request: const CheckRequest(
        label: '三角洲整活摸金',
        abilityKey: '整活',
        difficulty: 13,
        talentBonuses: <String, int>{'抽象圣体': 1},
      ),
      builder: (ctx, res) => res.isSuccess
          ? Sequence([
              Mutate((tx) => tx
                ..money(ctx.studioClosed ? 230 : 165)
                ..heat(65)
                ..mind(6)),
              const Narrate(
                '你一路极限偷包成功撤离，喜笑颜开发出招牌「嚯嚯嚯」，水友纷纷刷出小礼物助兴！',
                color: EngineColor.emerald,
              ),
              FeibaDeltaSummary([
                '资金 +¥${ctx.studioClosed ? 230 : 165}',
                '热度 +65',
                '心态 +6',
              ]),
            ])
          : Sequence([
              Mutate((tx) => tx
                ..money(90)
                ..heat(45)
                ..mind(-8)),
              const Narrate(
                '撤离倒计时最后一秒被老六阴了一手，节目效果直接拉满，虽然破产但水友看得很开心。',
                color: EngineColor.amber,
              ),
              const FeibaDeltaSummary(['资金 +¥90', '热度 +45', '心态 -8'],
                  color: EngineColor.amber),
            ]),
    ),
    Mutate((tx) => tx.advanceTime(1)),
  ]);
}

EraNode _buildWuhanSofaStreamNode() {
  return Sequence([
    Mutate((tx) => tx
      ..hp(-40)
      ..sp(-40)
      ..incFlag('broadcast_count')),
    const Narrate('你架好手机摄像头，往武汉酒店柔软的双人沙发里一瘫，盯着天花板整整发呆了半小时……'),
    Eval(
      (ctx) => !ctx.hasMeme('meme_rocket')
          ? const RunStory('story_wuhan_rocket')
          : CheckNode(
              request: const CheckRequest(
                label: '武汉沙发玄学吸金',
                abilityKey: '整活',
                difficulty: 15,
                talentBonuses: <String, int>{'抽象圣体': 3},
              ),
              builder: (_, res) => res.isSuccess
                  ? Sequence([
                      Mutate((tx) => tx
                        ..money(420)
                        ..heat(120)
                        ..mind(15)
                        ..incFlag('rockets_received')),
                      const Say(
                        '张顺飞',
                        '咦？这又都有火箭收啊？嚯嚯嚯……谢谢老板的火箭，真的好兄弟呀我的妈呀！',
                        speakerColor: EngineColor.sky,
                      ),
                      const FeibaDeltaSummary(
                          ['资金 +¥420', '热度 +120', '火箭 +1', '心态 +15']),
                    ])
                  : Sequence([
                      Mutate((tx) => tx
                        ..money(60)
                        ..heat(35)
                        ..mind(10)),
                      const Narrate(
                        '这次发呆半小时没等来大火箭，但水友们陪你一起发呆居然也凑了波打卡人气。（资金 +¥60，热度 +35，心态 +10）',
                        color: EngineColor.sky,
                      ),
                    ]),
            ),
    ),
    Mutate((tx) => tx.advanceTime(1)),
  ]);
}
