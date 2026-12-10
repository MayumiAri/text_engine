import '../../core/era_core.dart';
import 'dialogue.dart';
import 'state_extensions.dart';
import 'story.dart';

const _workQuota = 100;
const _workTokens = 60;

const List<({String title, String brief, String quip})> _clientOrders = [
  (
    title: '五彩斑斓的首页改版',
    brief: '客户发来语音：“Logo 放大两倍的同时视觉上显得更小巧精致，明天早上要。”',
    quip: '我刚把“五彩斑斓的黑”自动翻译成了「加个渐变阴影试试能不能过关」。',
  ),
  (
    title: '祖传表格抢救单',
    brief: '一份嵌套了十七层公式的 Excel 崩了，客户希望“用 AI 一键重构顺便接个微信支付”。',
    quip: '打开源码看了一眼，写这表的前辈肯定已经转行去开奶茶店了。',
  ),
  (
    title: '“只改一行”紧急需求',
    brief: '需求文档只有一句话：“就在登录页加个按钮，顺便支持人脸识别和离线同步。”',
    quip: '每次看到“只改一行”，我就想先给咱俩预约一个通宵外卖。',
  ),
  (
    title: '周末外包救火单',
    brief: '某创业团队演示前夜把前端样式删了半套，群里正十万火急找人顶上。',
    quip: '单价给得还算痛快，干完这票够去插件黑市扫一波货了。',
  ),
];

void registerChatgptCommands(EngineRegistry reg) {
  reg.registerCommand(
    EraCommand(
      id: 1,
      name: '打开聊天窗口',
      category: '交流',
      priority: 130,
      description: '进入多轮聊天室：连续追问、调参切人设、测隐藏梗与斜杠命令（不消耗时段）。',
      body: (_) => PushScene(ChatSessionScene()),
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 2,
      name: '接外包写代码',
      category: '工作',
      priority: 115,
      description: '接一张外包工单，消耗 100 配额和 60 token，推进一个时段。',
      locationIds: const ['office', 'internet'],
      available: (ctx) => ctx.hp >= _workQuota && ctx.sp >= _workTokens,
      disabledReason: (_) => '需要 100 配额和 60 token',
      body: _writeCode,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 3,
      name: '睡大觉 / 歇会儿',
      category: '日常',
      priority: 95,
      description: '恢复 token 与上下文，推进一个时段（在出租屋书桌休息回复更多）。每周一重置配额。',
      body: (ctx) {
        final atHome = ctx.at('home');
        final spGain = (ctx.spMax - ctx.sp).clamp(0, atHome ? 340 : 260);
        final ctxGain =
            (ctx.contextMax - ctx.contextLength).clamp(0, atHome ? 1800 : 900);
        return Sequence([
          Mutate((tx) => tx
            ..sp(spGain)
            ..context(ctxGain)
            ..advanceTime()),
          Narrate(
            atHome
                ? '你在出租屋舒舒服服睡了一觉，电脑也顺便清了波内存（token +$spGain，上下文 +$ctxGain）。'
                : '你趴在桌边眯过了一个时段（token +$spGain，上下文 +$ctxGain）。',
            color: EngineColor.sky,
          ),
        ]);
      },
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 4,
      name: '一起返工',
      category: '工作',
      priority: 112,
      description: '打开第一单发来的《真最终版3》附件，推进一个时段。',
      locationIds: const ['office'],
      visibleWhen: (ctx) => ctx.partnerStage == 1,
      body: partnerChapter2,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 14,
      name: '打磨自研小工具',
      category: '工作',
      priority: 112,
      description: '趁着没急单，一起把“甲方废话翻译器”做出来上线，推进一个时段。',
      locationIds: const ['office'],
      visibleWhen: (ctx) => ctx.partnerStage == 2,
      body: partnerChapter3,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 5,
      name: '逛匿名论坛',
      category: '探索',
      priority: 110,
      description: '刷热帖、发回复、和网友对线整活，推进一个时段。',
      locationIds: const ['internet'],
      available: (ctx) =>
          ctx.friendStage >= 3 || ctx.lastForumStoryDay != ctx.day,
      disabledReason: (_) => '帖子刚发出去，明天再来看热榜回帖',
      body: visitForum,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 6,
      name: '咖啡馆夜谈',
      category: '交流',
      priority: 110,
      description: '夜晚或凌晨在断线咖啡馆慢慢聊天，推进一个时段。',
      locationIds: const ['cafe'],
      available: (ctx) =>
          ctx.isCafeNight &&
          (ctx.loverStage >= 3 || ctx.lastCafeStoryDay != ctx.day),
      disabledReason: (ctx) =>
          !ctx.isCafeNight ? '夜晚或凌晨才适合坐下来夜谈' : '今晚聊得够久了，改天夜里再来',
      body: cafeNightTalk,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 7,
      name: '深夜桌边闲聊',
      category: '交流',
      priority: 108,
      description: '夜晚或凌晨窝在出租屋书桌前闲聊，推进一个时段。',
      locationIds: const ['home'],
      available: (ctx) =>
          ctx.isNight &&
          (ctx.loverStage != 2 || ctx.lastCafeStoryDay != ctx.day),
      disabledReason: (ctx) =>
          !ctx.isNight ? '夜晚或凌晨更有氛围' : '今晚刚聊过一回，改天夜里再接着聊',
      body: lateNightHeartToHeart,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 8,
      name: '聊聊以后',
      category: '交流',
      priority: 125,
      description: '某段关系的契机已经成熟，认真把想法说出口。',
      visibleWhen: (ctx) => ctx.hasUnlockableRelationship,
      body: talkAboutFuture,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 9,
      name: '图鉴与记忆簿',
      category: '档案',
      priority: 105,
      description: '查看 18 个隐藏对话梗收集进度、长记忆、便笺与三条关系进度。',
      body: (_) => PushScene(ChatCodexScene()),
    ),
  );

  reg.registerCommand(
    const EraCommand(
      id: 10,
      name: '修改称呼',
      category: '交流',
      priority: 90,
      body: renameMenu,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 11,
      name: '写便笺',
      category: '交流',
      priority: 88,
      visibleWhen: (ctx) => ctx.relationship != null,
      body: writeNote,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 12,
      name: '打开便笺',
      category: '交流',
      priority: 87,
      visibleWhen: (ctx) => ctx.hasNote,
      body: readNote,
    ),
  );

  reg.registerCommand(
    EraCommand(
      id: 13,
      name: '兑换 ChatGPT Plus',
      category: '日常',
      priority: 118,
      description: '一次性补满每周配额、token 与上下文长度。',
      visibleWhen: (ctx) =>
          ctx.hasItem('gpt_plus') &&
          ctx.flag<bool>('chatgpt_plus_redeemed') != true,
      available: (ctx) =>
          ctx.hp < ctx.hpMax ||
          ctx.sp < ctx.spMax ||
          ctx.contextLength < ctx.contextMax,
      disabledReason: (_) => '配额、token 和上下文都是满的，留着急用吧',
      body: (ctx) => Sequence([
        Mutate((tx) => tx
          ..take('gpt_plus')
          ..flag('chatgpt_plus_redeemed', true)
          ..hp(ctx.hpMax - ctx.hp)
          ..sp(ctx.spMax - ctx.sp)
          ..setContext(ctx.contextMax)),
        Say(ctx.gptName, '游戏内 Plus 补给到账！配额、token 和上下文全拉满了，这下可以放开折腾了。'),
      ]),
    ),
  );
}

EraNode _writeCode(EraContext ctx) {
  final order = _clientOrders[ctx.ordersDone % _clientOrders.length];
  return Sequence([
    Narrate('【接单】${order.title} — ${order.brief}', color: EngineColor.brightText),
    Say(
      ctx.gptName,
      ctx.relationship == ChatRelationship.partner
          ? '交接模版我都备好了，${ctx.playerName}。${order.quip}'
          : order.quip,
    ),
    Menu(
      title: '这张单打算怎么搞定？',
      options: [
        MenuOption(
          label: '硬核排障，照着需求直接写（编程能力检定）',
          next: _runCodeOrderCheck(
            ctx,
            label: '编译交付',
            abilityKey: '编程能力',
            difficulty: 12,
            successPay: 100,
            failPay: 40,
          ),
        ),
        MenuOption(
          label: '先和甲方砍掉一半离谱需求再开工（交涉检定）',
          next: _runCodeOrderCheck(
            ctx,
            label: '需求谈判',
            abilityKey: '交涉',
            difficulty: 11,
            successPay: 115,
            failPay: 45,
          ),
        ),
      ],
    ),
  ]);
}

EraNode _runCodeOrderCheck(
  EraContext ctx, {
  required String label,
  required String abilityKey,
  required int difficulty,
  required int successPay,
  required int failPay,
}) =>
    CheckNode(
      request: CheckRequest(
        label: label,
        abilityKey: abilityKey,
        difficulty: difficulty,
      ),
      builder: (c, result) {
        final built = result.outcome == CheckOutcome.success ||
            result.outcome == CheckOutcome.criticalSuccess;
        final pay = built ? successPay : failPay;
        final earnsPlus = built &&
            c.at('internet') &&
            !c.hasItem('gpt_plus') &&
            c.flag<bool>('chatgpt_plus_redeemed') != true;

        return Sequence([
          if (!c.workedTogether)
            firstWork(c, built: built)
          else if (built)
            Say(
              c.gptName,
              abilityKey == '交涉'
                  ? '甲方被你三句话说服得一愣一愣的，主动砍了一半加戏功能，收工收工！'
                  : '绿色通过！顺手还替你把两个历史警告消掉了，不用谢。',
            )
          else
            Say(
              c.gptName,
              '控制台红字滚了三屏，好在咱俩先把能跑的简版打了个包交上去，客户暂时没挑刺。',
            ),
          Mutate((tx) {
            tx
              ..hp(-_workQuota)
              ..sp(-_workTokens)
              ..context(-240)
              ..money(pay)
              ..incOrders()
              ..favor(built ? 8 : 4);
            if (earnsPlus) tx.give('gpt_plus');
          }),
          Narrate(
            built
                ? '工单顺利交付，到账 ${c.formatMoney(pay)}（好感度 +8）。'
                : '精简版已交付，到账 ${c.formatMoney(pay)}（好感度 +4）。',
            color: built ? EngineColor.emerald : EngineColor.muted,
          ),
          if (earnsPlus)
            const Narrate(
              '论坛悬赏主额外打赏了一张「ChatGPT Plus 兑换券」，配额告急时记得兑换！',
              color: EngineColor.amber,
            ),
          Mutate((tx) => tx.advanceTime()),
        ]);
      },
    );
