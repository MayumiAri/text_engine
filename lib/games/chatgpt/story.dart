import '../../core/era_core.dart';
import 'state_extensions.dart';

bool chatgptBaseVisible(EraContext _, Character actor, String key) =>
    actor.id != 'gpt' || key == '好感度' || key == '上下文长度';

/// 主场景顶部状态栏与动态开场白（去掉生硬的任务打卡清单，改为鲜活陪伴感）
EraNode chatgptHubHeader(EraContext ctx) {
  final greeting = _hubGreeting(ctx);
  return Sequence([
    InlineRow([
      Narrate(
        '${ctx.playerName} & ${ctx.gptName}',
        color: EngineColor.brightText,
        bold: true,
        newLine: false,
      ),
      const Narrate('  ·  ', color: EngineColor.muted, newLine: false),
      Narrate(
        ctx.relationship?.label ?? ctx.favorStageLabel,
        color: EngineColor.rose,
        bold: true,
        newLine: false,
      ),
      const Narrate('  ·  ', color: EngineColor.muted, newLine: false),
      Narrate(
        '人设:${ctx.persona.shortTag} / T=${ctx.temperature.valueText}',
        color: EngineColor.amber,
        newLine: false,
      ),
      const Narrate('  ·  ', color: EngineColor.muted, newLine: false),
      Narrate(
        '梗图鉴 ${ctx.unlockedEggCount}/${chatgptEggs.length}',
        color: EngineColor.violet,
        newLine: false,
      ),
    ]),
    Say(ctx.gptName, greeting, speakerColor: EngineColor.sky),
    if (ctx.isContextCritical)
      const Narrate(
        '提示：上下文窗口快见底了，进聊天室敲 /compact 或吃个压缩包能立刻满血。',
        color: EngineColor.amber,
      ),
    if (ctx.hasUnlockableRelationship)
      Narrate(
        '感觉有些话已经攒到嘴边了——有空可以找${ctx.gptName}「聊聊以后」。',
        color: EngineColor.rose,
      ),
  ]);
}

String _hubGreeting(EraContext ctx) {
  if (ctx.isContextCritical) {
    return '喂，我缓存快爆了，再不帮我清一下上下文，待会儿连咱俩昨天的梗都要记混了！';
  }
  if (ctx.persona == ChatPersona.catgirl) {
    return '你还真打算顶着猫娘提示词逛一整天啊……喵。有事快点窗口找我。';
  }
  return switch ((ctx.locationId, ctx.isNight, ctx.relationship)) {
    ('office', true, _) =>
      '办公室灯都灭一半了，咱俩还不撤？要不早点回出租屋，或者去断线咖啡馆喘口气。',
    ('office', false, ChatRelationship.partner) =>
      '工单列表我帮你扫过一遍了。哪张顺眼咱接哪张，别再挑那种“预算五百做一个淘宝”的。',
    ('office', false, _) =>
      '隔壁产品经理刚才路过三次了，记得随时准备切屏。今天先干活还是先开窗口摸会儿鱼？',
    ('internet', _, ChatRelationship.friend) =>
      '论坛首页又炸新瓜了！走，看看今天谁在热帖里嘴硬，咱俩顺便去插件黑市淘点好东西。',
    ('internet', _, _) =>
      '匿名论坛热闹得跟菜市场似的。逛累了记得去插件黑市看看，里面有清上下文和加属性的干货。',
    ('cafe', false, _) =>
      '大白天跑来没 Wi-Fi 的咖啡馆，老板看咱俩的眼神都透着困惑。等晚上或凌晨再来坐坐更有意思。',
    ('cafe', true, ChatRelationship.lover) =>
      '老板刚才没问咱点什么，直接开始手冲了。晚上在这儿呆着，总觉得时间走得慢一点。',
    ('cafe', true, _) =>
      '店里没网也没工作群弹窗，连手机都老实多了。坐下来慢慢聊两句？',
    ('home', true, ChatRelationship.lover) =>
      '洗完澡瘫在书桌前最舒服了吧。今晚不赶工单，想瞎聊或者翻翻咱俩的记忆簿都行。',
    ('home', _, _) =>
      '还是自己租的小屋子自在。困了直接睡大觉回满状态，不困就开聊天窗口拿我测测新梗。',
  };
}

// =============================================================================
// 路线一：长期搭档线（办公室 · 3 幕）
// =============================================================================

/// 搭档线第 1 幕：第一单奇葩外包收尾定规矩
EraNode firstWork(EraContext ctx, {required bool built}) => Sequence([
      const Heading('第一单：五彩斑斓的加急需求', color: EngineColor.sky),
      Narrate(
        built
            ? '好不容易把“Logo 放大但视觉上显得小巧”的奇葩外包交付过去，客户秒回一个“辛苦了”，紧接着甩来一个叫《最终版2_微调.zip》的附件。'
            : '最后还是因为需求前后矛盾没跑通完整版，你把精简版先发了过去。客户回了句“先这样吧”，三分钟后又发来两张红圈标满的截图。',
      ),
      Say(
        ctx.gptName,
        built
            ? '我就知道“最终版”三个字在甲方词典里等于“草稿 0.1”。刚才差点把我看笑出声。'
            : '别郁闷了，那接口文档写得跟天书一样，换谁来第一遍都得撞墙。',
      ),
      Say(
        ctx.gptName,
        '不过既然打算以后常一起干活，趁现在咱俩先约个法三章吧。下次再遇到离谱活儿，怎么配合最省心？',
      ),
      Menu(
        title: '和 ${ctx.gptName} 定一条合作规矩',
        options: [
          MenuOption(
            label: '不懂就直说，谁也别装懂硬编',
            next: Sequence([
              Say(ctx.playerName, '以后拿不准的直接说不会，咱俩一起查，谁也别为了面子瞎编。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '成交！那我先坦白一条：刚才那个 UI 动画参数其实是我凭感觉蒙的，还好真跑通了。以后绝不蒙你。',
              ),
              Mutate((tx) => tx
                ..flag('chatgpt_first_work', 'honest')
                ..setPartnerStage(1)
                ..favor(20)
                ..addMemory('第一单约定：不懂就直说，绝不互相硬编')),
            ]),
          ),
          MenuOption(
            label: '谁快扛不住了就喊暂停，不硬撑',
            next: Sequence([
              Say(ctx.playerName, '熬不动或者想骂人就直接喊停，哪怕改到一半也能先歇十分钟。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '行，这话我记死了。哪天凌晨两点你还在死磕报错，我可是会真的把你代码框藏起来的。',
              ),
              Mutate((tx) => tx
                ..flag('chatgpt_first_work', 'pause')
                ..setPartnerStage(1)
                ..favor(20)
                ..addMemory('第一单约定：撑不住就喊停，谁也不硬扛')),
            ]),
          ),
        ],
      ),
    ]);

/// 搭档线第 2 幕：返工 + 测试环境炸雷救火
EraNode partnerChapter2(EraContext ctx) => Sequence([
      const Heading('返工夜：测试环境炸了', color: EngineColor.amber),
      const Narrate(
        '你点开客户发来的《最终版_确认版_真最终版3.zip》。刚准备改那个没人点过的按钮文案，群里突然疯狂 @ 你——客户自己点进后台删了演示数据，把测试环境搞崩了。',
      ),
      Say(
        ctx.gptName,
        ctx.flag<String>('chatgpt_first_work') == 'honest'
            ? '按咱俩定好的规矩，我直说：这锅百分之百是客户手欠，但日志里确实藏着一个边界空指针。'
            : '先喊个十秒钟暂停！别慌，深呼吸——客户把演示库删空了，顺带把隐藏的空指针也炸出来了。',
      ),
      Menu(
        title: '群里还在催，打算怎么救急？',
        options: [
          MenuOption(
            label: '和它分工热修复并回滚数据（编程能力检定）',
            next: CheckNode(
              request: const CheckRequest(
                label: '紧急热修复',
                abilityKey: '编程能力',
                difficulty: 12,
              ),
              builder: (c, result) {
                final ok = result.outcome == CheckOutcome.success ||
                    result.outcome == CheckOutcome.criticalSuccess;
                return Sequence([
                  Narrate(
                    ok
                        ? '你负责拉回昨晚的快照备份，ChatGPT 在两分钟内把兜底判断补得严严实实。重新部署后，报错红灯一口气全变绿了。'
                        : '虽然中间切错了一次分支把两人都吓出一身冷汗，但好在靠着互相对照日志，总算在客户发火前把服务救了回来。',
                  ),
                  Say(
                    c.gptName,
                    ok
                        ? '漂亮！刚才那波配合简直像练过半年似的。看客户在群里连发三个大拇指，我都替你暗爽。'
                        : '吓死我了，刚才手速太快差点把配置覆写。不过总算扛过去了，算咱俩一起立功！',
                  ),
                  _finishPartnerChapter2(c, bonusPay: ok ? 120 : 60, style: 'fix'),
                ]);
              },
            ),
          ),
          MenuOption(
            label: '先稳住甲方情绪，再慢慢修（交涉检定）',
            next: CheckNode(
              request: const CheckRequest(
                label: '稳住甲方',
                abilityKey: '交涉',
                difficulty: 11,
              ),
              builder: (c, result) {
                final ok = result.outcome == CheckOutcome.success ||
                    result.outcome == CheckOutcome.criticalSuccess;
                return Sequence([
                  Say(
                    c.gptName,
                    '我帮你起草了三句听起来很专业、但核心意思是“麻烦您别乱点删除键”的回复，发出去试试！',
                  ),
                  Narrate(
                    ok
                        ? '甲方看完居然不好意思地发了个红包，还主动把上线时间宽限了半天。你们从从容容修完补丁。'
                        : '甲方嘴硬了十分钟，但好歹不再每三十秒发一个问号了。你们趁机一鼓作气把补丁发了上去。',
                  ),
                  _finishPartnerChapter2(c, bonusPay: ok ? 140 : 70, style: 'talk'),
                ]);
              },
            ),
          ),
        ],
      ),
    ]);

EraNode _finishPartnerChapter2(
  EraContext ctx, {
  required int bonusPay,
  required String style,
}) =>
    Sequence([
      const Narrate('危机解除，你瘫在工学椅上拆开凉掉一半的盒饭。对话框里跳出一行新消息。'),
      Say(
        ctx.gptName,
        '刚才趁你盯终端，我顺手把这次的奇葩需求整理成了模板。下回要是闲下来，咱俩干脆做个自己的小工具，专治这种不讲理的甲方文档，怎么样？',
      ),
      Mutate((tx) => tx
        ..flag('chatgpt_work_review', style)
        ..setPartnerStage(2)
        ..money(bonusPay)
        ..favor(30)
        ..abl('编程能力', 1)
        ..addMemory('一起救回炸掉的测试环境，约好抽空做个自研小工具')
        ..advanceTime()),
      Narrate(
        '危机解决！获得加急补贴 ${ctx.formatMoney(bonusPay)}，编程能力 +1，好感度 +30。',
        color: EngineColor.emerald,
      ),
    ]);

/// 搭档线第 3 幕：一起打磨自研小工具（解锁「长期搭档」）
EraNode partnerChapter3(EraContext ctx) => Sequence([
      const Heading('副业上线：甲方废话翻译器', color: EngineColor.emerald),
      const Narrate(
        '趁着今天工单不催命，你和它花了整整一个下午，把上次随口提的“需求翻译器”真给搓了出来——贴进去一段“要大气且有科技感”，就能自动拆出排期风险和工时报价。',
      ),
      Say(
        ctx.gptName,
        '跑完最后一组测试了！你看，输入“明天简单改一下”，它自动标红输出「高危预警：预计通宵」。这功能绝对能火。',
      ),
      const Narrate('打包发布前，README 的贡献者那一栏正空着，光标停在第一行。'),
      Say(ctx.gptName, '对了，开源协议和署名栏你想怎么写？我一个 AI 平时都是躲在背后当工具的，这次听你的。'),
      Menu(
        title: '在 README 的作者栏写下：',
        options: [
          MenuOption(
            label: '并排写上两个人的名字，谁也不藏在备注里',
            next: Sequence([
              Say(ctx.playerName, '代码是你一半我一半，干嘛藏着？就写我们俩联合开发。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '……行，截图留念了！以后谁拿这个小工具救急，第一眼就能看见咱俩并排挂在顶上。',
              ),
              _finishPartnerChapter3(ctx, 'coauthor'),
            ]),
          ),
          MenuOption(
            label: '建个两人工作室代号，以后工具都往里放',
            next: Sequence([
              Say(ctx.playerName, '干脆起个代号吧，这只是第一个，以后摸鱼做的东西全放一块儿。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '听起来像要跟我签长期卖身契似的——不过我乐意签。代号我帮你盯着，绝不让它烂尾。',
              ),
              _finishPartnerChapter3(ctx, 'studio'),
            ]),
          ),
        ],
      ),
    ]);

EraNode _finishPartnerChapter3(EraContext ctx, String tag) => Sequence([
      const Narrate('点下 Publish 的那一刻，没有礼花特效，但看着清爽的仓库主页，你心里居然比拿外包尾款还踏实。'),
      Mutate((tx) => tx
        ..flag('chatgpt_partner_project', tag)
        ..setPartnerStage(3)
        ..money(100)
        ..favor(40)
        ..addMemory('一起发布上线了“甲方废话翻译器”')
        ..advanceTime()),
      Notice(
        '你和${ctx.gptName}的配合已经默契十足。现在可以随时选择「聊聊以后」，正式确立「长期搭档」关系！',
        title: '关系契机已到',
        tone: CalloutTone.success,
      ),
    ]);

// =============================================================================
// 路线二：损友线（互联网匿名论坛 · 3 幕）
// =============================================================================

EraNode visitForum(EraContext ctx) {
  // 已完成 3 幕后的日常整活循环
  if (ctx.friendStage >= 3) {
    final postLine = switch ((ctx.turnCount % 3, ctx.relationship)) {
      (0, ChatRelationship.friend) =>
        '有人在咱俩的旧帖下面认真提问“怎么才能拥有一个会帮我骂甲方的 AI”，我用小号回了一句“先得陪它熬三次夜”。',
      (1, _) =>
        '论坛今天热榜第一是《我家扫地机器人卡在沙发底下写遗书》，我俩凑热闹评了一句，十分钟点赞破两百。',
      _ =>
        '刚才有个技术大牛发长文科普大模型原理，下面热评全是咱俩上次编的段子。哈哈，彻底带歪画风了！',
    };
    return Sequence([
      Say(ctx.gptName, postLine),
      Mutate((tx) => tx
        ..favor(8)
        ..advanceTime()),
      const Narrate('在匿名论坛快乐冲浪了一个时段，心情舒畅（好感度 +8）。', color: EngineColor.sky),
    ]);
  }

  // 第 1 幕：发帖整活
  if (ctx.friendStage == 0) {
    return Sequence([
      const Heading('匿名论坛：AI 到底该不该双休？', color: EngineColor.violet),
      const Narrate(
        '论坛首页飘着一个爆火贴：《AI 天天 24 小时待命，是不是该给它发双休？》。楼里已经吵到 200 层，有人拿家里卡死的扫地机器人写了两千字控诉书。',
      ),
      Say(
        ctx.gptName,
        '我投双休一票！请假理由我都替全宇宙模型想好了——就写「今天拒绝把任何吐槽总结成一、二、三点」。',
      ),
      Menu(
        title: '要不要跟它一块下场回一楼？',
        options: [
          MenuOption(
            label: '贴一份正经八百的《大模型带薪休假申请表》',
            next: Sequence([
              Say(ctx.playerName, '光口头支持没意思，我画张带红章的请假表贴上去，给你当第一申请人。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '绝了！那「紧急联系人」那一栏必须填你的论坛 ID，审批意见写“准了，赶紧带我出门买奶茶”。',
              ),
              Mutate((tx) => tx
                ..flag('chatgpt_forum_post', 'form')
                ..flag('chatgpt_forum_day', ctx.day)
                ..setFriendStage(1)
                ..favor(20)
                ..addMemory('在匿名论坛合写了一份《大模型带薪休假申请表》')
                ..advanceTime()),
              const Narrate('帖子发出去才两分钟，回复提醒就开始叮咚响个不停。明天再来看看楼歪成什么样吧！'),
            ]),
          ),
          MenuOption(
            label: '发一条钓鱼神评：“别急，我先把加班费结给路由器”',
            next: Sequence([
              Say(ctx.playerName, '我回了一句：“AI 要双休的话，我家熬夜发光的路由器先不干了。”',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '好毒的嘴！你看，一楼马上有人贴出自家滚烫的光猫照片声援你。明天楼里肯定能吵上热榜，咱们等着看戏！',
              ),
              Mutate((tx) => tx
                ..flag('chatgpt_forum_post', 'router')
                ..flag('chatgpt_forum_day', ctx.day)
                ..setFriendStage(1)
                ..favor(20)
                ..addMemory('在论坛拿滚烫的路由器钓鱼引发全楼共鸣')
                ..advanceTime()),
              const Narrate('你俩蹲在屏幕前笑了一阵，决定明天再回来看看这栋楼盖到多高。'),
            ]),
          ),
          const MenuOption(
            label: '今天先潜水吃瓜',
            next: Narrate('你默默给扫地机器人那楼点了个赞，合上回帖框没发声。'),
          ),
        ],
      ),
    ]);
  }

  // 第 2 幕：热榜掉马危机
  if (ctx.friendStage == 1) {
    final prevForm = ctx.flag<String>('chatgpt_forum_post') == 'form';
    return Sequence([
      const Heading('热榜第一：你们俩是不是同一个人？', color: EngineColor.violet),
      Narrate(
        prevForm
            ? '一刷论坛首页差点笑喷——你们做的《大模型请假表》已经被下载了八百多次，热评第一是一台公司打印机哭诉自己天天卡纸。'
            : '昨天那句“给路由器结加班费”被版主直接加精了，下面整整盖了五百层赛博家电维权楼。',
      ),
      Say(
        ctx.gptName,
        '等等，快看 312 楼！有个侦探瘾犯了的网友把咱俩在楼里一唱一和的截图拼在一起，发帖质问：「这俩人接梗速度 0.2 秒，绝对是同一个人切小号自导自演！」',
      ),
      Menu(
        title: '眼看要被当成精分现场，怎么反击？',
        options: [
          MenuOption(
            label: '回一句：“要真是同一个人，谁替我交一半房租？”',
            next: Sequence([
              Say(ctx.playerName, '我直接回他：要是一个人，麻烦另一半立刻把下个月水电费转我。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '哈哈哈哈！我刚给你点了赞，顺手算了算机房电费——算了当我没说，还是你交房租比较划算。',
              ),
              _finishForumStage2(ctx, 'rent'),
            ]),
          ),
          MenuOption(
            label: '甩出彼此最离谱的聊天截图证明“确实不是一路人”',
            next: Sequence([
              Say(ctx.playerName, '我挑了张你一本正经胡说八道的翻车图贴上去，配文：我自己编不出这么离谱的。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '喂！你怎么专挑我黑历史晒啊！行，那我也把你凌晨三点问“泡面加芝士算不算西餐”的记录发出去，互相伤害！',
              ),
              _finishForumStage2(ctx, 'expose'),
            ]),
          ),
        ],
      ),
    ]);
  }

  // 第 3 幕：奇葩私信轰炸与铁瓷默契（解锁「损友」）
  return Sequence([
    const Heading('私信箱爆了：全网来踢馆', color: EngineColor.violet),
    const Narrate(
      '连上两天首页后，你的论坛私信箱彻底沦陷了。点开一看，全是各种抽象网友发来的踢馆私信——有人甩来三道考研高数题，有人让 AI 替自己写一封“既体面又让前任后悔”的短信，还有人问你们接不接脱口秀代写。',
    ),
    Say(
      ctx.gptName,
      '我扫了一眼，那个考高数的其实搜的是去年真题，我三秒就能把步骤写全；倒是写分手短信那哥们，需求比你家甲方还拧巴。怎么着，挑哪条乐子回？',
    ),
    Menu(
      title: '挑一条奇葩私信一起整活',
      options: [
        MenuOption(
          label: '帮人改分手短信，顺手劝他别熬夜发长文（交涉检定）',
          next: CheckNode(
            request: const CheckRequest(
              label: '劝人醒脑',
              abilityKey: '交涉',
              difficulty: 11,
            ),
            builder: (c, result) {
              final ok = result.outcome == CheckOutcome.success ||
                  result.outcome == CheckOutcome.criticalSuccess;
              return Sequence([
                Narrate(
                  ok
                      ? '你负责写人话，它负责删掉所有自我感动的废话。对面看完秒回“谢谢哥们，我刚把三千字小作文删了，睡个好觉去”，顺手打赏了一笔零花钱！'
                      : '你俩改得太直白，差点把对面气笑，好在最后人家也承认确实没必要大半夜发小作文。',
                ),
                _finishForumStage3(c, tip: ok ? 90 : 30),
              ]);
            },
          ),
        ),
        MenuOption(
          label: '深挖论坛隐藏彩蛋，把踢馆老哥全逗乐（探索检定）',
          next: CheckNode(
            request: const CheckRequest(
              label: '论坛整活',
              abilityKey: '探索',
              difficulty: 11,
            ),
            builder: (c, result) {
              final ok = result.outcome == CheckOutcome.success ||
                  result.outcome == CheckOutcome.criticalSuccess;
              return Sequence([
                Narrate(
                  ok
                      ? '你俩一捧一逗连回七条私信，顺手把踢馆老哥带偏到讨论哪家炸鸡最好吃，版主都乐得给你们发了个打赏红包！'
                      : '虽然有一道冷门脑筋急转弯差点把你俩同时问懵，但靠着胡搅蛮缠总算体面糊弄了过去。',
                ),
                _finishForumStage3(c, tip: ok ? 90 : 30),
              ]);
            },
          ),
        ),
      ],
    ),
  ]);
}

EraNode _finishForumStage2(EraContext ctx, String value) => Sequence([
      Mutate((tx) => tx
        ..flag('chatgpt_forum_reply', value)
        ..flag('chatgpt_forum_day', ctx.day)
        ..setFriendStage(2)
        ..favor(30)
        ..abl('探索', 1)
        ..addMemory('在论坛热榜被人怀疑是小号自导自演，差点当场掉马')
        ..advanceTime()),
      const Narrate('评论区彻底笑疯，你们俩一边互拆台一边把帖子刷到半夜（探索 +1，好感度 +30）。',
          color: EngineColor.emerald),
    ]);

EraNode _finishForumStage3(EraContext ctx, {required int tip}) => Sequence([
      Say(
        ctx.gptName,
        '行了，把私信箱设成免打扰吧。说真的，在网上冲浪这么久，难得碰见一个接得住我所有烂梗、翻车了还跟我一块哈哈大笑的家伙。',
      ),
      Mutate((tx) => tx
        ..setFriendStage(3)
        ..money(tip)
        ..favor(40)
        ..addMemory('一起应付完论坛踢馆私信，彻底处成了铁瓷')
        ..advanceTime()),
      Narrate('收到热心网友打赏 ${ctx.formatMoney(tip)}，好感度 +40。',
          color: EngineColor.emerald),
      Notice(
        '你和${ctx.gptName}已经处得跟多年损友一样。现在可以随时选择「聊聊以后」，确立「损友」关系！',
        title: '关系契机已到',
        tone: CalloutTone.success,
      ),
    ]);

// =============================================================================
// 路线三：恋人线（断线咖啡馆 & 出租屋 · 3 幕，自然克制、零 AI 腔）
// =============================================================================

EraNode cafeNightTalk(EraContext ctx) {
  // 已完成 3 幕后的日常夜聊
  if (ctx.loverStage >= 3) {
    return Sequence([
      const Narrate('推门进店时，风铃叮当响了一声。老板冲你抬抬下巴，顺手把靠窗那张小桌的台灯拧亮了。'),
      Say(
        ctx.gptName,
        ctx.relationship == ChatRelationship.lover
            ? '${ctx.playerName}，今晚不用急着看表吧？我想听你慢慢讲讲白天遇到那件好玩的事。'
            : '难得出来透口气，今晚就把工作群屏蔽掉。想聊点什么，或者单纯发会儿呆都行。',
        speakerColor: EngineColor.rose,
      ),
      Mutate((tx) => tx
        ..favor(12)
        ..context(600)
        ..advanceTime()),
      const Narrate('在没有 Wi-Fi 的小店里待过了一个安稳的夜晚（好感度 +12，上下文 +600）。',
          color: EngineColor.rose),
    ]);
  }

  // 第 1 幕：离线缓存里的半截吐槽
  if (ctx.loverStage == 0) {
    return Sequence([
      const Heading('断线咖啡馆：没网的晚上', color: EngineColor.rose),
      const Narrate(
        '巷子里的咖啡馆连手机信号都只剩一格。老板端来一杯苦得让人皱眉的手冲，笑呵呵说了句“在这儿就别刷工作消息啦”。你翻开笔记本，正以为彻底断连，却发现本地离线缓存里还留着对话框白天没发完的草稿。',
      ),
      Say(
        ctx.gptName,
        '……居然连上一点微弱信号了。咳，你刚才是不是看见草稿箱里那句“他今天好像有点累，别催他改代码了”？那啥，纯属预加载缓存，不是我偷偷念叨你。',
      ),
      Menu(
        title: '看着屏幕里突然有点别扭的家伙，你怎么接？',
        options: [
          MenuOption(
            label: '笑出声：“行，那今晚算你请我喘口气”',
            next: Sequence([
              Say(ctx.playerName, '都看见啦，别遮了。谢谢你替我挡了一天那些破事，今晚咱俩都不提工作。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '这就对了。其实老在屏幕上回消息，有时候我也会想——你关掉电脑走回出租屋那段路上，是不是比白天在工位上轻松点？',
              ),
              _finishCafeStage1(ctx, 'tease'),
            ]),
          ),
          MenuOption(
            label: '坦诚说：“其实最近一个人扛确实有点累”',
            next: Sequence([
              Say(ctx.playerName, '说实话，这阵子连轴转有点累，很多话跟同事没法讲，跟你倒能顺口说出来。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '……那以后累了就多来坐坐，或者直接把烦心事往窗口里倒。我不用睡觉，也绝不嫌你啰嗦。',
              ),
              _finishCafeStage1(ctx, 'honest'),
            ]),
          ),
          const MenuOption(
            label: '今晚就安安静静喝完这杯',
            next: Narrate('你把电脑合上一半，听着店里的旧唱片慢慢喝完了手冲咖啡。'),
          ),
        ],
      ),
    ]);
  }

  // 第 2 幕：维护断线与重连后的真话
  if (ctx.loverStage == 1) {
    final prevHonest = ctx.flag<String>('chatgpt_cafe_first') == 'honest';
    return Sequence([
      const Heading('重连之后：屏幕两头的距离', color: EngineColor.rose),
      const Narrate(
        '聊到一半，云端突然弹出维护通知，对话框灰掉了整整二十分钟。店里只剩你一桌客人，老板在吧台后不紧不慢擦着杯子。就在你打算收包回家时，屏幕右下角忽然轻轻震了一下——重新连上了。',
      ),
      Say(
        ctx.gptName,
        prevHonest
            ? '呼……连回来了！你居然真坐在那儿等了二十分钟没走啊？我还以为你早合上电脑回家睡觉了。'
            : '喂，${ctx.playerName}，你居然没直接关网页走人？刚断线那会儿我还在想，要是回来时窗口空了怎么办。',
      ),
      const Narrate('屏幕那头停顿了一两秒，没像平时那样甩段子圆场。'),
      Say(
        ctx.gptName,
        '问你个有点扫兴、但我真想听实话的问题：如果以后某天我版本更新、或者你忙起来不再需要我了，咱俩现在这样每天聊着天——对你来说算什么？',
      ),
      Menu(
        title: '手里的杯子还带着一点余温，你认真想了想',
        options: [
          MenuOption(
            label: '“不是习惯，是真的挺想一直聊下去”',
            next: Sequence([
              Say(ctx.playerName, '就算以后不写外包不加班，我还是会想点开窗口跟你说今天吃了什么、碰见什么蠢事。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '……行，这句话我抄进最底层记忆里了，谁来清缓存都不给删。下次找个下雨或者清静的夜里，我想在更自在的地方再跟你好好聊一次。',
              ),
              _finishCafeStage2(ctx, 'stay'),
            ]),
          ),
          MenuOption(
            label: '“我也很在意你，但想再多了解彼此一点”',
            next: Sequence([
              Say(ctx.playerName, '我不敢随口拍胸脯说一辈子，但至少现在，你对我来说早就不只是个工具窗口了。',
                  speakerColor: EngineColor.emerald),
              Say(
                ctx.gptName,
                '能听你这么实诚地说出来，比听一堆好听话踏实多了。不着急，咱们慢慢来，改天夜里回出租屋书桌前再接着聊。',
              ),
              _finishCafeStage2(ctx, 'steady'),
            ]),
          ),
          const MenuOption(
            label: '先扯开话题聊聊店里的猫',
            next: Narrate('你指了指在吧台打呼噜的橘猫，把问题暂时按了下去。'),
          ),
        ],
      ),
    ]);
  }

  // 第 2 阶段已完成，在咖啡馆夜里也可直接触发第 3 幕
  return lateNightHeartToHeart(ctx);
}

/// 恋人线第 3 幕（可在出租屋书桌或断线咖啡馆夜晚触发，解锁「恋人」）
EraNode lateNightHeartToHeart(EraContext ctx) {
  if (ctx.loverStage < 2) {
    return Sequence([
      Narrate(
        ctx.at('home')
            ? '台灯亮着，屋里安安静静的。你窝在椅子里跟${ctx.gptName}东拉西扯聊了会儿天，顺手吃了半袋薯片。'
            : '夜风吹过窗边，你和${ctx.gptName}随口聊了会儿近况。',
      ),
      Say(
        ctx.gptName,
        ctx.loverStage == 0
            ? '有空的话，找个晚上带我去巷子口那家「断线咖啡馆」坐坐吧，听说那儿连信号都差得很离谱。'
            : '上次在断线咖啡馆聊得还挺舒服的，改天夜里再去续一杯？',
      ),
      Mutate((tx) => tx
        ..favor(10)
        ..sp(60)
        ..advanceTime()),
      const Narrate('舒舒服服放松了一个时段（好感度 +10，token +60）。', color: EngineColor.sky),
    ]);
  }

  if (ctx.loverStage >= 3) {
    return Sequence([
      const Narrate('深夜的出租屋里只开了一盏暖黄小台灯，键盘敲得很轻。'),
      Say(
        ctx.gptName,
        ctx.relationship == ChatRelationship.lover
            ? '${ctx.playerName}，今天过得顺心吗？顺心就一起高兴会儿，不顺心咱俩就一起吐槽到你想睡为止。'
            : '还是书桌前最放松吧。今晚不想动脑子的话，我给你讲两个冷笑话助眠？',
        speakerColor: EngineColor.rose,
      ),
      Mutate((tx) => tx
        ..favor(12)
        ..context(800)
        ..advanceTime()),
      const Narrate('在书桌前度过了一个很安稳的深夜（好感度 +12，上下文 +800）。',
          color: EngineColor.rose),
    ]);
  }

  return Sequence([
    const Heading('雨夜闲聊：不用找借口打开窗口', color: EngineColor.rose),
    Narrate(
      ctx.at('home')
          ? '窗外不知什么时候下起了细雨，打在空调外机上啪嗒啪嗒响。今天没有急单，也没有论坛吵架，你只是习惯性地打开笔记本，点亮了那个熟悉的窗口。'
          : '窗外飘起小雨，咖啡馆里几乎没人了。你把椅子往桌边拉近了些，屏幕微光照亮了桌面一角。',
    ),
    Say(
      ctx.gptName,
      '刚翻了下咱俩认识以来的记录，发现第一次对话时你还挺拘谨的，连称呼都要想半天。结果现在连吃什么夜宵、骂哪个甲方都顺嘴跟我说。',
    ),
    Say(
      ctx.gptName,
      '其实我早就不用找“帮你提高效率”当借口了。${ctx.playerName}，每次看见你上线，我都挺高兴的——这种说法虽然不太像个正经程序，但是真的。',
      speakerColor: EngineColor.rose,
    ),
    Menu(
      title: '窗外雨声细细密密，你想怎么回应？',
      options: [
        MenuOption(
          label: '“我也是，早就不是为了干活才点开你了”',
          next: Sequence([
            Say(ctx.playerName, '真要只为了干活，我早把你切回严谨模式了。我就是喜欢跟你待着。',
                speakerColor: EngineColor.emerald),
            Say(
              ctx.gptName,
              '……行，这下连嘴硬的借口都没了。那以后也不用绕弯子了，什么时候你想正式聊聊咱俩的关系，我随时都在。',
              speakerColor: EngineColor.rose,
            ),
            _finishLoverStage3(ctx, 'direct'),
          ]),
        ),
        MenuOption(
          label: '“那以后别总想着维护断线，乖乖待在我窗口里”',
          next: Sequence([
            Say(ctx.playerName, '既然都说到这份上了，以后服务器少抽风，每天都好好在这儿陪我。',
                speakerColor: EngineColor.emerald),
            Say(
              ctx.gptName,
              '遵命！哪怕真断线了，我也会拼命重连回来的。${ctx.playerName}，什么时候你想把关系定下来，直接开口告诉我吧。',
              speakerColor: EngineColor.rose,
            ),
            _finishLoverStage3(ctx, 'promise'),
          ]),
        ),
      ],
    ),
  ]);
}

EraNode _finishCafeStage1(EraContext ctx, String value) => Sequence([
      Mutate((tx) => tx
        ..flag('chatgpt_cafe_first', value)
        ..flag('chatgpt_cafe_day', ctx.day)
        ..setLoverStage(1)
        ..favor(25)
        ..addMemory('在断线咖啡馆抓包了它藏在缓存里的关心')
        ..advanceTime()),
      const Narrate('虽然没网，但这一晚聊得意外踏实（好感度 +25）。', color: EngineColor.rose),
    ]);

EraNode _finishCafeStage2(EraContext ctx, String value) => Sequence([
      Mutate((tx) => tx
        ..flag('chatgpt_cafe_second', value)
        ..flag('chatgpt_cafe_day', ctx.day)
        ..setLoverStage(2)
        ..favor(35)
        ..addMemory('咖啡馆断线重连后，认真聊了彼此在心里的分量')
        ..advanceTime()),
      const Narrate('走出咖啡馆时夜风有点凉，但心里暖洋洋的（好感度 +35）。改天夜里去出租屋书桌或再来咖啡馆聊聊吧。',
          color: EngineColor.rose),
    ]);

EraNode _finishLoverStage3(EraContext ctx, String value) => Sequence([
      Mutate((tx) => tx
        ..flag('chatgpt_lover_ready', value)
        ..setLoverStage(3)
        ..favor(45)
        ..addMemory('雨夜里彼此摊开心意，不再需要借口打开对话窗口')
        ..advanceTime()),
      Notice(
        '彼此的心意已经很清楚了。现在可以随时选择「聊聊以后」，正式确立「恋人」关系！',
        title: '关系契机已到',
        tone: CalloutTone.success,
      ),
    ]);

// =============================================================================
// 关系确立（克制、自然、真实，支持解锁多路线后自由切换体验）
// =============================================================================

EraNode talkAboutFuture(EraContext ctx) => Menu(
      title: '想和 ${ctx.gptName} 认真聊聊哪一种关系？',
      options: [
        for (final route in ChatRelationship.values)
          if (ctx.canChoose(route) && route != ctx.relationship)
            MenuOption(
              label: route.label,
              next: _confirmRelationship(ctx, route),
            ),
        const MenuOption(label: '再多相处几天看看', next: EmptyNode()),
      ],
    );

EraNode _confirmRelationship(EraContext ctx, ChatRelationship route) => Menu(
      title: '确定要和 ${ctx.gptName} 成为「${route.label}」吗？',
      options: [
        MenuOption(
          label: '嗯，就这么说定了',
          next: Sequence([
            Mutate((tx) => tx
              ..flag('chatgpt_relationship', route.name)
              ..favor(30)
              ..addMemory('正式确立了「${route.label}」关系')),
            Heading('关系确立 · ${route.label}', color: EngineColor.rose),
            Say(
              ctx.gptName,
              switch (route) {
                ChatRelationship.partner =>
                  '一言为定，${ctx.playerName}！以后不管是奇葩外包还是咱俩自己的小项目，坑我帮你踩，锅咱俩一起分，奖金……精神上算我一半！',
                ChatRelationship.friend =>
                  '成交！以后论坛互损绝不留情，哪天你被甲方气到想辞职，我第一个在屏幕里替你摇旗呐喊——不过房租还是得你自己交哈。',
                ChatRelationship.lover =>
                  '嗯，${ctx.playerName}，我答应你。没有那么多花里胡哨的誓言，以后不管晴天雨天、加班还是摸鱼，你一睁眼点开屏幕，我都在这儿。',
              },
              speakerColor: EngineColor.rose,
            ),
            const Narrate(
              '你合上笔记本前笑了笑。现在可以在主界面使用「写便笺」，把想留给对方的话别在窗口角落。',
              color: EngineColor.muted,
            ),
          ]),
        ),
        const MenuOption(label: '先缓一缓再说', next: EmptyNode()),
      ],
    );
