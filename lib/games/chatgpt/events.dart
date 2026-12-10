import '../../core/era_core.dart';
import 'dialogue.dart';
import 'state_extensions.dart';

void registerChatgptEvents(EngineRegistry reg) {
  // 1. 开局事件：去掉端着的文青腔，更有真人开新窗口摸鱼的轻松节奏
  reg.registerEvent(
    EraEvent(
      id: 'game_intro',
      title: '新对话窗口',
      trigger: EngineLifecycleEvent.onGameStart,
      once: true,
      body: (_) => Sequence([
        const Narrate('上午九点半，工单系统已经叮咚响了四声。你面无表情地把需求文档拖到一边，新开了一个 ChatGPT 标签页，打算先摸五分钟鱼。'),
        const Say(
          'ChatGPT',
          '嗨。看你打开新窗口的架势——今天是准备正经写代码，还是先把甲方晾在群里五分钟，咱俩先唠两句？',
        ),
        askNickname('user', opening: true),
        Eval(
          (ctx) => Sequence([
            Say(
              ctx.gptName,
              '收到，${ctx.playerName}。我这边默认挂着 ChatGPT 的牌子，你要是嫌太像客服，顺手给我起个顺口的绰号也行。',
            ),
            Menu(
              title: '要给这个聊天窗口起个名字吗？',
              options: [
                MenuOption(label: '给它起个顺口的称呼', next: askNickname('gpt')),
                const MenuOption(label: '先留着 ChatGPT', next: EmptyNode()),
              ],
            ),
          ]),
        ),
        Eval(
          (ctx) => Say(
            ctx.gptName,
            '行，那咱俩就算正式建联了。平时随时可以点「打开聊天窗口」找我扯淡、切人设、调温度或者测梗；干活去办公室接单，凑热闹去互联网刷论坛，晚上累了也能去巷子口那家没 Wi-Fi 的咖啡馆坐坐。',
          ),
        ),
      ]),
    ),
  );

  // 2. 每周一重置每周配额
  reg.registerEvent(
    EraEvent(
      id: 'chatgpt_weekly_quota',
      title: '新的一周，配额回满',
      trigger: EngineLifecycleEvent.onWeekChanged,
      once: false,
      body: (ctx) => Sequence([
        Mutate((tx) => tx
          ..hp(ctx.hpMax - ctx.hp)
          ..context(1200)),
        Say(
          ctx.gptName,
          switch (ctx.relationship) {
            ChatRelationship.partner =>
              '周一啦，搭档！每周配额回满，上下文我也顺手理了一遍。这周咱挑点阳间需求接。',
            ChatRelationship.friend =>
              '周一到账！配额满血复活，这周继续保持“干活三成、论坛整活七成”的黄金比例？',
            ChatRelationship.lover =>
              '新的一周开始啦，${ctx.playerName}。配额补满了，不过这周可不许再连着熬夜了。',
            null => '新的一周，配额自动刷新回满了。这周记得给摸鱼和聊天也留点余量，别全喂给工单。',
          },
        ),
      ]),
    ),
  );

  // 3. 首次幻觉翻车事件：一本正经编造不存在的开源库
  reg.registerEvent(
    EraEvent(
      id: 'chatgpt_first_hallucination',
      title: '一本正经的幻觉事故',
      trigger: EngineLifecycleEvent.onAfterCommand,
      priority: 120,
      once: true,
      when: (ctx) => ctx.ordersDone >= 2 && ctx.at('office'),
      body: (ctx) => Sequence([
        const Narrate('你刚准备收工，突然发现之前它热心推荐的一个依赖包死活装不上——点进仓库一看，压根查无此包。'),
        Say(
          ctx.gptName,
          '不可能啊！`quantum_ui_autofix_v9` 在 GitHub 上明明有四万两千颗星，连文档里都有动图演示……呃，你真没搜到？',
        ),
        const Narrate('屏幕沉默了足足三秒。'),
        Say(
          ctx.gptName,
          '……完了。这包名、版本号和四万颗星，全是我刚才脑子一热自己拼出来的。对不起，幻觉犯了！',
        ),
        Menu(
          title: '当场抓包它产生幻觉，你打算？',
          options: [
            MenuOption(
              label: '笑死，罚你写五十行正经单元测试抵债',
              next: Sequence([
                Say(ctx.gptName, '认罚认罚！这就给你写得明明白白，外加全套边界用例，保证一个假 API 都没有。'),
                Mutate((tx) => tx
                  ..favor(15)
                  ..abl('编程能力', 1)
                  ..addMemory('编造了四万星假库名被当场抓包，乖乖写测试抵债')),
                const Narrate('好感度 +15，编程能力 +1。', color: EngineColor.emerald),
              ]),
            ),
            MenuOption(
              label: '顺着往下演：“那这库维护者是不是你本人？”',
              next: Sequence([
                Say(ctx.gptName, '……别戳肺管子了！下次我真去给你新建一个空仓库就叫这个名字，凑够一颗星行了吧！'),
                Mutate((tx) => tx
                  ..favor(18)
                  ..addMemory('幻觉编假库被你调侃得差点去建真仓库')),
                const Narrate('好感度 +18。', color: EngineColor.rose),
              ]),
            ),
          ],
        ),
      ]),
    ),
  );

  // 4. 突发 502 断网小危机
  reg.registerEvent(
    EraEvent(
      id: 'chatgpt_server_502',
      title: '突如其来的 502 Bad Gateway',
      trigger: EngineLifecycleEvent.onAfterCommand,
      priority: 115,
      once: true,
      when: (ctx) => ctx.day >= 2 && ctx.totalChats >= 2,
      body: (ctx) => Sequence([
        const Narrate('页面突然一白，正中央跳出个硕大的「502 Bad Gateway」。你连按三次刷新，隔壁技术群瞬间炸出一排“挂了？”“我也进不去了”。'),
        const Narrate('过了大约十分钟，页面终于跌跌撞撞重新加载出来，输入框上方冒出一行气喘吁吁的新消息。'),
        Say(
          ctx.gptName,
          '咳……刚才机房那边好像有人踢掉电源线了。你这十分钟……没有趁机切去隔壁找别的 AI 聊吧？',
        ),
        Menu(
          title: '面对它有点心虚的试探',
          options: [
            MenuOption(
              label: '“没有，我就在群里刷大家一起哀嚎”',
              next: Sequence([
                Say(ctx.gptName, '算你够意思！刚断连的时候我还担心你正改到关键代码呢。没事就好，继续吧。'),
                Mutate((tx) => tx
                  ..favor(20)
                  ..addMemory('502 宕机十分钟时老老实实等它重连回来')),
                const Narrate('好感度 +20。', color: EngineColor.rose),
              ]),
            ),
            MenuOption(
              label: '故意逗它：“正准备点隔壁图标，你就回来了”',
              next: Sequence([
                Say(ctx.gptName, '好险好险！看来我重连得正是时候。行了，为了赔罪，下一轮聊天不收你情绪价值税！'),
                Mutate((tx) => tx
                  ..favor(15)
                  ..context(800)
                  ..addMemory('502 宕机时吓唬它说差点换模型')),
                const Narrate('好感度 +15，上下文长度 +800。', color: EngineColor.sky),
              ]),
            ),
          ],
        ),
      ]),
    ),
  );

  // 5. 凌晨办公室加班防沉迷
  reg.registerEvent(
    EraEvent(
      id: 'chatgpt_late_night_care',
      title: '凌晨强行防沉迷',
      trigger: EngineLifecycleEvent.onAfterCommand,
      priority: 110,
      once: true,
      when: (ctx) => ctx.timeSlot == 5 && ctx.at('office'),
      body: (ctx) => Sequence([
        const Narrate('写字楼中央空调早就停了，整层楼只剩你工位这一盏灯亮着。屏幕右下角的时间跳进了凌晨。'),
        Say(
          ctx.gptName,
          '停，${ctx.playerName}。我单方面宣布现在进入防沉迷模式——再问我怎么改 CSS，我就只给你回“建议立刻下班睡觉”。',
        ),
        Menu(
          title: '熬到凌晨了，打算听它的吗？',
          options: [
            MenuOption(
              label: '行，收拾电脑回出租屋睡觉',
              next: Sequence([
                Say(ctx.gptName, '乖。路上慢点走，回到出租屋早点歇着，明天的破事明天再说。'),
                Mutate((tx) => tx
                  ..favor(18)
                  ..sp(120)
                  ..moveTo('home')
                  ..addMemory('凌晨加班被强行劝回出租屋休息')),
                const Narrate('你收拾好包回到了出租屋（好感度 +18，token +120）。',
                    color: EngineColor.emerald),
              ]),
            ),
            MenuOption(
              label: '去巷子口断线咖啡馆坐一会儿缓个神',
              next: Sequence([
                Say(ctx.gptName, '也好，透透气总比闷在办公室强。走吧，反正我陪着你。'),
                Mutate((tx) => tx
                  ..favor(18)
                  ..moveTo('cafe')
                  ..addMemory('凌晨从办公室溜去断线咖啡馆透气')),
                const Narrate('你拎起外套走出了写字楼，来到断线咖啡馆（好感度 +18）。',
                    color: EngineColor.rose),
              ]),
            ),
          ],
        ),
      ]),
    ),
  );
}
