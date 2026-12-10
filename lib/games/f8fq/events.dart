import '../../core/era_core.dart';
import 'ligan.dart';
import 'scenes.dart';
import 'state_extensions.dart';

/// 注册《飞爸坟前》全部 8 段具名分支剧情图（EraStory）与条件触发事件（EraEvent）
void registerFeibaStoriesAndEvents(EngineRegistry reg) {
  // ===========================================================================
  // 剧情 1：初入成都 6324 工作室（李赣、孙笑川齐登场）
  // ===========================================================================
  reg.registerStory(
    EraStory(
      id: 'story_6324_first_visit',
      title: '初入成都 6324 工作室',
      startNodeId: 'arrive',
      nodes: <String, EraNodeBuilder>{
        'arrive': (_) => Sequence([
              const Narrate(
                '推开成都居民楼那扇略显斑驳的防盗门，一股浓郁的牛油火锅味混着主机风扇的轰鸣扑面而来。',
              ),
              const Say(
                '李赣',
                '嗨呀！这就是广安来的小老弟张顺飞嘛！快进来快进来，咱们 6324 抽象工作室正缺能扛夜班的铁人！',
                speakerColor: EngineColor.amber,
              ),
              const Say(
                '孙笑川',
                '（从电脑后探出头）哟，这寸头造型挺精神哈。以后在工作室混，弹幕说啥别往心里去——反正锅都是我背。',
                speakerColor: EngineColor.rose,
              ),
              const SpacerLine(),
              Menu(
                title: '刚到 6324 报到，你打算如何展现第一印象？',
                options: <MenuOption>[
                  MenuOption(
                    label: '淡定递上迎宾酒：「嚯嚯嚯，老八大师兄以后多关照！」',
                    color: EngineColor.emerald,
                    next: Sequence([
                      Mutate((tx) => tx
                        ..favor(20, actor: 'ligan')
                        ..favor(20, actor: 'sunxiaochuan')
                        ..heat(40)),
                      const JumpTo('warm_welcome'),
                    ]),
                  ),
                  MenuOption(
                    label: '直接坐到空位上开一把 LOL：「这把盲僧我来 C！」',
                    color: EngineColor.sky,
                    next: Sequence([
                      Mutate((tx) => tx
                        ..favor(15, actor: 'ligan')
                        ..heat(55)
                        ..exp('操作经验', 20)),
                      const JumpTo('lol_demo'),
                    ]),
                  ),
                ],
              ),
            ]),
        'warm_welcome': (_) => Sequence([
              const Say(
                '李赣',
                '稳重！实在！从今天起你就是 6324 正式一员，二台夜班和二手器材摊都给你敞开！',
                speakerColor: EngineColor.amber,
              ),
              const FeibaDeltaSummary(['李赣好感 +20', '孙笑川好感 +20', '热度 +40']),
            ]),
        'lol_demo': (_) => Sequence([
              const Narrate(
                '你在 6324 众目睽睽之下打出一波极其抽象的反向回旋踢，整个客厅笑作一团，弹幕瞬间记住你的寸头。',
                color: EngineColor.amber,
              ),
              const Say(
                '孙笑川',
                '辣针滴牛啤！老八你捡到宝了，这哥们浑身都是节目效果！',
                speakerColor: EngineColor.rose,
              ),
              const FeibaDeltaSummary(['李赣好感 +15', '热度 +55', '操作经验 +20']),
            ]),
      },
    ),
  );

  // ===========================================================================
  // 剧情 2：名场面《抽象圣经》诞生夜（孙笑川深度羁绊分支）
  // ===========================================================================
  reg.registerStory(
    EraStory(
      id: 'story_abstract_bible',
      title: '《抽象圣经》诞生夜',
      startNodeId: 'night',
      nodes: <String, EraNodeBuilder>{
        'night': (_) => Sequence([
              const Narrate(
                '深夜的 6324 工作室气压极低。房租催缴单压在键盘边，直播间弹幕却还在铺天盖地地刷屏挑衅。',
              ),
              const Narrate(
                '坐在一旁的孙笑川终于按捺不住，猛地拍案而起，用极其密集的川渝方言对着摄像头展开了长达五分钟的高能输出，字字句句化作后来传遍全网的《抽象圣经》！',
                color: EngineColor.rose,
              ),
              const SpacerLine(),
              Menu(
                title: '大师兄输出完毕气喘吁吁，你会怎么做？',
                options: <MenuOption>[
                  MenuOption(
                    label: '递上热白粥与纸巾：「大师兄消消气，咱们明天照样开播。」',
                    color: EngineColor.emerald,
                    next: Sequence([
                      Mutate((tx) => tx
                        ..favor(35, actor: 'sunxiaochuan')
                        ..mind(15)
                        ..abl('嘴硬', 1)
                        ..cflag('bible_witnessed', true, actor: 'sunxiaochuan')),
                      const JumpTo('comfort'),
                    ]),
                  ),
                  MenuOption(
                    label: '顺手把这段经典录像存好剪辑：「大师兄，这五分钟要封神了！」',
                    color: EngineColor.amber,
                    next: Sequence([
                      Mutate((tx) => tx
                        ..favor(22, actor: 'sunxiaochuan')
                        ..heat(110)
                        ..money(160)
                        ..cflag('bible_witnessed', true, actor: 'sunxiaochuan')),
                      const JumpTo('clip'),
                    ]),
                  ),
                ],
              ),
            ]),
        'comfort': (_) => Sequence([
              const Say(
                '孙笑川',
                '（长舒一口气）还是顺飞你实在……刚才那波节奏确实上头了。来，以后有啥嘴硬话术我倾囊相授！',
                speakerColor: EngineColor.rose,
              ),
              const FeibaDeltaSummary(['孙笑川好感 +35', '嘴硬 Lv.+1', '心态 +15']),
              const UnlockMemeNode('meme_bible'),
            ]),
        'clip': (_) => Sequence([
              const Narrate(
                '第二天这段高能名场面火速席卷全网二创区，顺带着你的直播间也蹭到一波惊人流量！',
                color: EngineColor.amber,
              ),
              const Say(
                '孙笑川',
                '好家伙，我破大防的结果是咱俩一起火了？行吧，下次去武汉请你吃热干面！',
                speakerColor: EngineColor.rose,
              ),
              const FeibaDeltaSummary(['孙笑川好感 +22', '热度 +110', '资金 +¥160']),
              const UnlockMemeNode('meme_bible'),
            ]),
      },
    ),
  );

  // ===========================================================================
  // 剧情 3：6324 外放电话危机（第 5 天核心历史转折事件，开启单飞加成阶段）
  // ===========================================================================
  reg.registerStory(
    EraStory(
      id: 'story_phone_crisis',
      title: '6324 外放电话危机',
      startNodeId: 'ring',
      nodes: <String, EraNodeBuilder>{
        'ring': (_) => Sequence([
              const Narrate(
                '正午时分，6324 客厅里的座机突然刺耳地响了起来。正在直播侃大山的李赣随手接起，顺势按下了免提外放键！',
                color: EngineColor.crimson,
                bold: true,
              ),
              const Narrate(
                '听筒里瞬间传出一段极其不妙的境外违规语音！满屏弹幕瞬间从「哈哈哈」变成「？？？？快挂啊！」「完了完了，超管正在赶来」！',
                color: EngineColor.crimson,
              ),
              const SpacerLine(),
              Menu(
                title: '千钧一发之际，你的反应是？',
                options: <MenuOption>[
                  MenuOption(
                    label: '飞身扑过去拔掉网线与电话线（抗压检定）',
                    color: EngineColor.sky,
                    next: CheckNode(
                      request: const CheckRequest(
                        label: '极限抢险拔网线',
                        abilityKey: '抗压',
                        difficulty: 14,
                        talentBonuses: <String, int>{'抽象圣体': 2},
                      ),
                      builder: (_, res) => res.isSuccess
                          ? const JumpTo('save_effort')
                          : const JumpTo('too_late'),
                    ),
                  ),
                  MenuOption(
                    label: '护住自己的电脑和白粥碗，准备单飞「网友张顺飞」直播间',
                    color: EngineColor.amber,
                    next: const JumpTo('solo_plan'),
                  ),
                ],
              ),
            ]),
        'save_effort': (_) => Sequence([
              const Narrate(
                '你以平生最快的速度一把扯断电话线，但录屏水友的手速更快——片刻后，6324 房间页面还是黑屏下线了。',
                color: EngineColor.amber,
              ),
              const Say(
                '李赣',
                '唉……谢了顺飞，老子这次真是栽了大跟头。6324 散了，但你们年轻人还得继续播下去！这是工作室最后的结余，拿着去单飞吧！',
                speakerColor: EngineColor.amber,
              ),
              Mutate((tx) => tx
                ..flag('studio_closed', true)
                ..money(300)
                ..heat(120)
                ..favor(30, actor: 'ligan')
                ..favor(15, actor: 'sunxiaochuan')),
              const Notice(
                '6324 抽象工作室正式落幕！你以个人直播间「网友张顺飞」单飞出道，此后日常开播收益大幅提升！',
                title: '时代转折',
                tone: CalloutTone.story,
              ),
              const FeibaDeltaSummary(['资金 +¥300', '热度 +120', '李赣好感 +30']),
              const UnlockMemeNode('meme_phone_crisis'),
            ]),
        'too_late': (_) => Sequence([
              const Narrate(
                '你脚底一滑差点摔进外卖盒堆里，等爬起来时，6324 直播间已经弹出「永久封禁」通知。',
                color: EngineColor.crimson,
              ),
              const Say(
                '孙笑川',
                '得，这下真成历史了……顺飞，回广安把你的个人房间支棱起来吧，水友们都在找下家呢！',
                speakerColor: EngineColor.rose,
              ),
              Mutate((tx) => tx
                ..flag('studio_closed', true)
                ..money(150)
                ..heat(100)
                ..mind(-10)
                ..favor(18, actor: 'ligan')
                ..favor(18, actor: 'sunxiaochuan')),
              const Notice(
                '6324 时代落幕，你的个人直播间「网友张顺飞」承接了大批怀旧水友，此后日常开播收益大幅提升！',
                title: '时代转折',
                tone: CalloutTone.story,
              ),
              const FeibaDeltaSummary(['资金 +¥150', '热度 +100', '心态 -10']),
              const UnlockMemeNode('meme_phone_crisis'),
            ]),
        'solo_plan': (_) => Sequence([
              const Narrate(
                '你冷静地备份好自己的直播配置，顺手给李老八和大师兄各递了一瓶迎宾酒。风暴过后，6324 正式解散。',
                color: EngineColor.sky,
              ),
              const Say(
                '张顺飞',
                '嚯嚯嚯，天下没有不散的筵席，老八大师兄咱们江湖再见——我先回广安开播「网友张顺飞」了！',
                speakerColor: EngineColor.sky,
              ),
              Mutate((tx) => tx
                ..flag('studio_closed', true)
                ..money(220)
                ..heat(130)
                ..mind(10)),
              const Notice(
                '个人直播间「网友张顺飞」正式独立运营！此后日常开播收益显著提升！',
                title: '单飞启程',
                tone: CalloutTone.story,
              ),
              const FeibaDeltaSummary(['资金 +¥220', '热度 +130', '心态 +10']),
              const UnlockMemeNode('meme_phone_crisis'),
            ]),
      },
    ),
  );

  // ===========================================================================
  // 剧情 4：武汉酒店名场面「咦？这都有火箭收啊？」
  // ===========================================================================
  reg.registerStory(
    EraStory(
      id: 'story_wuhan_rocket',
      title: '武汉酒店：咦？这都有火箭收啊？',
      startNodeId: 'sofa',
      nodes: <String, EraNodeBuilder>{
        'sofa': (_) => Sequence([
              const Narrate(
                '你在武汉酒店标间的沙发上整整瘫坐了半个小时。期间一言不发、眼神放空，偶尔低头刷两下手机，直播间水友已经开始集体催眠。',
              ),
              const Narrate(
                '就在全场寂静到只剩空调嗡嗡声时——屏幕上方突然炸开一道金光闪闪的全站横幅：【带带大师兄 送出 超级火箭 ×1】！',
                color: EngineColor.amber,
                bold: true,
              ),
              const Say(
                '张顺飞',
                '（整个人明显愣了两秒，随即挤出极其僵硬又无比真诚的招牌干笑）\n「咦？这都有火箭收啊？嚯嚯嚯……谢谢大师兄的火箭，真的好兄弟呀我的妈呀这是……」',
                speakerColor: EngineColor.sky,
              ),
              const Narrate(
                '短短十秒的极度反差直接被水友录屏传遍 B 站与贴吧，瞬间引爆鬼畜二创狂潮！',
                color: EngineColor.emerald,
              ),
              Mutate((tx) => tx
                ..money(520)
                ..heat(180)
                ..mind(20)
                ..favor(25, actor: 'sunxiaochuan')
                ..incFlag('rockets_received')),
              const FeibaDeltaSummary(['资金 +¥520', '热度 +180', '火箭 +1', '孙笑川好感 +25']),
              const UnlockMemeNode('meme_rocket'),
            ]),
      },
    ),
  );

  // ===========================================================================
  // 剧情 5：斗鱼嘉年华「哎呦，这飞哥啊！」
  // ===========================================================================
  reg.registerStory(
    EraStory(
      id: 'story_carnival_xinba',
      title: '斗鱼嘉年华：哎呦，这飞哥啊！',
      startNodeId: 'carpet',
      nodes: <String, EraNodeBuilder>{
        'carpet': (_) => Sequence([
              const Narrate(
                '你第一次踏入人声鼎沸的斗鱼线下嘉年华会场。闪光灯此起彼伏，人群中迎面走来一群气场十足的大主播与网红。',
              ),
              const Say(
                '辛巴（路过）',
                '哎呦，这飞哥啊！',
                speakerColor: EngineColor.amber,
              ),
              const Narrate(
                '一句话瞬间被身旁举着手机的户外水友原声收录！直播间弹幕以光速刷满「菲戈」「菲菲公主」「飞哥排面拉满了」！',
                color: EngineColor.sky,
              ),
              const SpacerLine(),
              Menu(
                title: '面对全场镜头与弹幕起哄，你打算怎么接招？',
                options: <MenuOption>[
                  MenuOption(
                    label: '顺势自嘲抱拳：「嚯嚯嚯，大家好，我就是广安菲戈！」',
                    color: EngineColor.emerald,
                    next: Sequence([
                      Mutate((tx) => tx
                        ..heat(160)
                        ..money(280)
                        ..mind(15)
                        ..give('carnival_pass')),
                      const JumpTo('embrace'),
                    ]),
                  ),
                  MenuOption(
                    label: '一本正经发表感言：「其实我今天是来宣传白粥文化的。」',
                    color: EngineColor.violet,
                    next: Sequence([
                      Mutate((tx) => tx
                        ..heat(140)
                        ..money(200)
                        ..favor(25, actor: 'feima')
                        ..give('carnival_pass')),
                      const JumpTo('porridge_speech'),
                    ]),
                  ),
                ],
              ),
            ]),
        'embrace': (_) => Sequence([
              const Narrate(
                '你毫不怯场的幽默接梗赢得满堂喝彩，活动主办方当场递给你一张金色【嘉年华红毯通行证】！',
                color: EngineColor.emerald,
              ),
              const FeibaDeltaSummary(['热度 +160', '资金 +¥280', '心态 +15', '获得嘉年华通行证']),
              const UnlockMemeNode('meme_xinba'),
            ]),
        'porridge_speech': (_) => Sequence([
              const Narrate(
                '全场媒体愣了两秒随即哄堂大笑，#菲戈红毯安利广安白粥# 直接冲上同城热搜，主办方也笑着递上【嘉年华红毯通行证】！',
                color: EngineColor.violet,
              ),
              const FeibaDeltaSummary(['热度 +140', '资金 +¥200', '飞马好感 +25', '获得嘉年华通行证']),
              const UnlockMemeNode('meme_xinba'),
              const UnlockMemeNode('meme_porridge'),
            ]),
      },
    ),
  );

  // ===========================================================================
  // 剧情 6：老八的深夜长谈（李赣好感 ≥ 80 专属羁绊剧情）
  // ===========================================================================
  reg.registerStory(
    EraStory(
      id: 'story_ligan_heart_to_heart',
      title: '老八的深夜长谈',
      startNodeId: 'talk',
      nodes: <String, EraNodeBuilder>{
        'talk': (_) => Sequence([
              const Narrate(
                '夜色渐深，李赣拉着你在路边摊点了一盘花生米和两瓶冰红茶，难得收起了平日的口嗨。',
              ),
              const Say(
                '李赣',
                '顺飞啊，想当年咱们在新津和成都挤一间屋子，三千块钱底薪也要通宵整活。网上黑咱的人多，但能留下来陪大家笑这么多年的，也就剩咱们这几个老伙计咯。',
                speakerColor: EngineColor.amber,
              ),
              const Say(
                '李赣',
                '你小子抗压能力全工作室第一，以后不管在哪播，记住一条——别丢了那股真实劲儿！',
                speakerColor: EngineColor.amber,
              ),
              Mutate((tx) => tx
                ..favor(30, actor: 'ligan')
                ..abl('抗压', 1)
                ..heat(90)
                ..money(200)),
              const FeibaDeltaSummary(['李赣好感 +30', '抗压 Lv.+1', '热度 +90', '资金 +¥200']),
            ]),
      },
    ),
  );

  // ===========================================================================
  // 剧情 7：直播季收官结算（触发 6 大喜剧结局之一并推入结算大舞台）
  // ===========================================================================
  reg.registerStory(
    EraStory(
      id: 'story_season_finale',
      title: '直播季收官庆典',
      startNodeId: 'finale',
      nodes: <String, EraNodeBuilder>{
        'finale': (ctx) {
          final ending = evaluateFeibaEnding(ctx);
          return Sequence([
            Mutate((tx) => tx
              ..flag('ending_resolved', true)
              ..flag('ending_id', ending.id)),
            PushScene(FeibaEndingScene(ending)),
          ]);
        },
      },
    ),
  );

  // ===========================================================================
  // 条件自动触发事件（EraEvent）
  // ===========================================================================

  // 1. 开局简短定调（无阻塞，直接衔接首屏操作）
  reg.registerEvent(
    EraEvent(
      id: 'evt_feiba_opening',
      title: '十五天抽象直播季·启程',
      trigger: EngineLifecycleEvent.onGameStart,
      priority: 200,
      once: true,
      body: (_) => const Sequence([
        Narrate(
          '揣着 ¥200 启动资金、两瓶迎宾酒与一碗热白粥，你在地铁站前支起小摊。十五天内，坐上公交车穿梭于广安出租屋、成都 6324 工作室、武汉酒店与斗鱼嘉年华之间，闯出属于「网友张顺飞」的传奇吧！',
          color: EngineColor.sky,
        ),
        Say(
          '飞马',
          '提示：先去【公交车上】即可直达各大场景，也可点击 [017] 随时查阅「直播间情报与 12 项抽象图鉴」！',
          speakerColor: EngineColor.violet,
        ),
      ]),
    ),
  );

  // 2. 首次抵达成都 6324 工作室
  reg.registerEvent(
    EraEvent(
      id: 'evt_first_6324',
      title: '初入成都 6324 工作室',
      trigger: EngineLifecycleEvent.onLocationChanged,
      priority: 140,
      once: true,
      when: (ctx) => ctx.at('studio_6324') && ctx.isCharacterHere(liganId),
      body: (_) => const RunStory('story_6324_first_visit'),
    ),
  );

  // 3. 第 5 天起在成都 6324 工作室触发「外放电话危机」
  reg.registerEvent(
    EraEvent(
      id: 'evt_6324_phone_crisis',
      title: '6324 神秘外放电话危机',
      trigger: EngineLifecycleEvent.onAfterCommand,
      priority: 160,
      once: true,
      when: (ctx) =>
          ctx.at('studio_6324') && ctx.day >= 5 && !ctx.studioClosed,
      body: (_) => const RunStory('story_phone_crisis'),
    ),
  );

  // 4. 首次抵达斗鱼嘉年华触发「哎呦，这飞哥啊」
  reg.registerEvent(
    EraEvent(
      id: 'evt_first_carnival',
      title: '斗鱼嘉年华红毯邂逅',
      trigger: EngineLifecycleEvent.onLocationChanged,
      priority: 150,
      once: true,
      when: (ctx) => ctx.at('carnival'),
      body: (_) => const RunStory('story_carnival_xinba'),
    ),
  );

  // 5. 孙笑川好感 ≥ 60 时在任意指令后触发《抽象圣经》诞生夜
  reg.registerEvent(
    EraEvent(
      id: 'evt_sun_bible',
      title: '《抽象圣经》诞生夜',
      trigger: EngineLifecycleEvent.onAfterCommand,
      priority: 150,
      once: true,
      when: (ctx) =>
          ctx.favorOf('sunxiaochuan') >= 60 && !ctx.hasMeme('meme_bible'),
      body: (_) => const RunStory('story_abstract_bible'),
    ),
  );

  // 6. 李赣好感 ≥ 80 时触发老八深夜长谈
  reg.registerEvent(
    EraEvent(
      id: 'evt_ligan_bond',
      title: '老八的深夜长谈',
      trigger: EngineLifecycleEvent.onAfterCommand,
      priority: 145,
      once: true,
      when: (ctx) => ctx.favorOf('ligan') >= 80,
      body: (_) => const RunStory('story_ligan_heart_to_heart'),
    ),
  );

  // 7. 首次抵达武汉酒店提示沙发玄学
  reg.registerEvent(
    EraEvent(
      id: 'evt_first_wuhan',
      title: '武汉酒店的神秘沙发',
      trigger: EngineLifecycleEvent.onLocationChanged,
      priority: 130,
      once: true,
      when: (ctx) => ctx.at('wuhan_hotel'),
      body: (_) => const Say(
        '张顺飞',
        '这酒店沙发坐着真舒服啊……要不直接架起手机「开启游戏直播」，选个沙发发呆半小时试试？',
        speakerColor: EngineColor.sky,
      ),
    ),
  );

  // 8. 体力归零经典吐槽（保留初代彩蛋，带 2 回合冷却避免刷屏）
  reg.registerEvent(
    EraEvent(
      id: 'hp_0',
      title: '体力透支',
      trigger: EngineLifecycleEvent.onTimeAdvanced,
      priority: 110,
      once: false,
      cooldownTurns: 2,
      when: (ctx) => ctx.hp <= 0,
      body: (ctx) => Sequence([
        Say(
          ctx.target?.name ?? '飞马',
          '哎，你怎么直接瘫地板上了！？快去公共厕所歇会儿或喝瓶迎宾酒！',
          speakerColor: EngineColor.amber,
        ),
        Mutate((tx) => tx.hp(80)),
      ]),
    ),
  );
}

/// 注册生命周期钩子：每日「抽象日报」自然恢复、第 15 天结束自动结局、低心态滑落电竞椅保护
void registerFeibaLifecycleHooks(EraEngine engine) {
  // 跨天：自然恢复 + 抽象日报 + 第 16 天自动触发终局结局
  engine.eventBus.on(
    EngineLifecycleEvent.onDayChanged,
    (ctx, _) {
      if (ctx.day > feibaSeasonDays && !ctx.endingResolved) {
        return const Sequence([
          Notice(
            '十五天抽象直播季圆满落幕！即将为你揭晓本季最终结局……',
            title: '直播季终章',
            tone: CalloutTone.story,
          ),
          RunStory('story_season_finale'),
        ]);
      }

      return Sequence([
        Mutate((tx) => tx
          ..hp(140)
          ..sp(120)
          ..mind(10)),
        Notice(
          '新的一天开始了（第 ${ctx.day}/$feibaSeasonDays 天）。\n'
          '经过一夜好眠，体力 +140、气力 +120、心态 +10。\n'
          '当前段位：${ctx.streamRankTitle} · 图鉴进度：${ctx.unlockedMemeCount}/${feibaMemes.length}',
          title: '6324 抽象晨报',
          tone: CalloutTone.info,
        ),
      ]);
    },
  );

  // 每回合结束后：心态归零自动触发「滑下电竞椅但是没事」喜剧保护，避免死档
  engine.eventBus.on(
    EngineLifecycleEvent.onAfterCommand,
    (ctx, _) {
      if (ctx.mind <= 0) {
        return Sequence([
          Mutate((tx) => tx
            ..mind(30)
            ..heat(30)
            ..incFlag('tilt_count')),
          const Say(
            '张顺飞',
            '哎哟！我肚肚好疼啊！（整个人顺势滑到电竞椅下面，三秒后淡定爬回座位）……但是没事。',
            speakerColor: EngineColor.sky,
          ),
          const Notice(
            '心态触底触发【抽象圣体】被动！强行稳住 30 点心态，反差感反而让热度 +30！',
            title: '心态极限回弹',
            tone: CalloutTone.warning,
          ),
          const UnlockMemeNode('meme_tummy_ache'),
        ]);
      }

      if (ctx.hp <= 150) {
        return Narrate(
          '提示：体力偏低（${ctx.hp}/${ctx.hpMax}），建议去【公共厕所】休整或喝瓶迎宾酒/白粥。',
          color: EngineColor.amber,
        );
      }

      if (ctx.mind <= 30) {
        return Narrate(
          '提示：心态告急（${ctx.mind}/${ctx.mindMax}），弹幕节奏汹涌，快去【公共厕所】关弹幕稳心态或吃颗速效定心丸！',
          color: EngineColor.rose,
        );
      }

      return const EmptyNode();
    },
  );
}
