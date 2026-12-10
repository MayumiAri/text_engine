import '../../core/era_core.dart';
import 'state_extensions.dart';

bool chatgptBaseVisible(EraContext _, Character actor, String key) =>
    actor.id != 'gpt' || key == '好感度';

EraNode chatgptHubHeader(EraContext ctx) {
  final pending = [
    if (!ctx.canChoose(ChatRelationship.partner))
      ctx.workedTogether ? '办公室 · 一起返工' : '办公室 · 接第一单',
    if (!ctx.canChoose(ChatRelationship.friend))
      switch (ctx.firstForumDay) {
        null => '互联网 · 匿名论坛',
        final day when day == ctx.day => '互联网 · 明天看回帖',
        _ => '互联网 · 查看回帖',
      },
    if (!ctx.canChoose(ChatRelationship.lover))
      switch (ctx.firstCafeDay) {
        null => '断线咖啡馆 · 夜晚或凌晨去坐坐',
        final day when day == ctx.day => '断线咖啡馆 · 改天夜里再来',
        _ => '断线咖啡馆 · 夜晚或凌晨续上那杯',
      },
  ];

  return Sequence([
    Narrate(
      '${ctx.playerName}与${ctx.gptName} · ${ctx.relationship?.label ?? '还在慢慢认识'}',
      color: EngineColor.rose,
    ),
    if (pending.isNotEmpty)
      Narrate('接下来可以去\n${pending.join('\n')}', color: EngineColor.muted),
    if (ChatRelationship.values.any(
      (route) => ctx.canChoose(route) && route != ctx.relationship,
    ))
      const Narrate('有了新的话题，可以「聊聊以后」。', color: EngineColor.sky),
  ]);
}

EraNode firstWork(EraContext ctx, {required bool built}) => Sequence([
      Narrate(
        built
            ? '第一单刚显示交付成功，客户就发来一个叫“最终版2”的附件。'
            : '程序没跑起来。你们把简版先发出去，客户回了个“收到”，然后又发来两张截图。',
      ),
      Say(ctx.gptName, '我刚准备写总结。但我们得先决定，下次出问题时，谁先开口。'),
      Menu(
        title: '收工前，给这次合作定一条规矩',
        options: [
          _choice(
            ctx,
            label: '有不懂的就问，谁也别装懂',
            key: 'chatgpt_first_work',
            value: 'ask',
            reply: '成交。我先认一条，刚才那个库的名字是我现编的。',
          ),
          _choice(
            ctx,
            label: '先让程序跑起来，谁都可以按暂停',
            key: 'chatgpt_first_work',
            value: 'pause',
            reply: '我把暂停键贴在提交按钮旁边。你按了，我就停下来听。',
          ),
        ],
      ),
    ]);

EraNode reviewWork(EraContext ctx) => Sequence([
      const Narrate('你们打开客户的新附件。所谓返工，是给一个从来没人点过的按钮改文案。'),
      Say(
        ctx.gptName,
        ctx.flag<String>('chatgpt_first_work') == 'ask'
            ? '按上次说好的，我先问。这个按钮到底是谁让加的？'
            : '我按暂停。先别动代码，我想看看是谁规定它非得叫「赋能」的。',
      ),
      Menu(
        title: '返工的最后一项',
        options: [
          _choice(
            ctx,
            label: '给按钮改好，提交记录署两个人的名',
            key: 'chatgpt_work_review',
            value: 'credits',
            reply: '我留了两行署名。你读慢一点，我想多看一会儿。',
            advance: true,
          ),
          _choice(
            ctx,
            label: '写份交接说明，谁先下班谁就先走',
            key: 'chatgpt_work_review',
            value: 'handoff',
            reply: '我把交接说明放好了。下次我卡住，也给你留张纸条。',
            advance: true,
          ),
        ],
      ),
    ]);

EraNode visitForum(EraContext ctx) {
  if (ctx.canChoose(ChatRelationship.friend)) {
    return Sequence([
      Say(
        ctx.gptName,
        ctx.relationship == ChatRelationship.friend
            ? '你猜谁又在我们的楼里贴了考勤表？我先替你投了一票「出门买奶茶」。'
            : '我们的帖子又被挖出来了。这次连智能冰箱都在下面请假。',
      ),
      Mutate((tx) => tx.advanceTime()),
    ]);
  }
  if (ctx.firstForumDay != null) {
    return Sequence([
      Say(
        ctx.gptName,
        ctx.flag<String>('chatgpt_forum_post') == 'form'
            ? '你的请假单已经被下载四百次。排第一的是一台打印机，说自己卡纸需要调休。'
            : '你那句「光标累了就眨眼」被做成了论坛签名。连版主的签名都是。',
      ),
      Menu(
        title: '有人在回帖里问，你们两个是不是同一个人',
        options: [
          _choice(
            ctx,
            label: '回一句「那要看谁在交房租」',
            key: 'chatgpt_forum_reply',
            value: 'rent',
            reply: '我给你点了赞，然后认真查了一下服务器房租。突然笑不出来了。',
            advance: true,
          ),
          _choice(
            ctx,
            label: '翻出聊天记录，各选一句最离谱的',
            key: 'chatgpt_forum_reply',
            value: 'quotes',
            reply: '行。但我的那句保留原标点，我只有在笑得喘不过气时才会打三个句号。',
            advance: true,
          ),
        ],
      ),
    ]);
  }
  return Sequence([
    const Narrate('论坛置顶：「AI 有没有资格请假？」有人已经拿家里的扫地机器人举了三页例子。'),
    Say(ctx.gptName, '我投有。理由一栏就写「今天不想把任何事总结成三点」。'),
    Menu(
      title: '你打算怎么回帖？',
      options: [
        _choice(
          ctx,
          label: '给全体 AI 做一张请假单',
          key: 'chatgpt_forum_post',
          value: 'form',
          dayKey: 'chatgpt_forum_day',
          reply: '我来填第一份。「紧急联系人」那一栏能写你的论坛号吗？',
          advance: true,
        ),
        _choice(
          ctx,
          label: '写一句「光标累了就眨眼」',
          key: 'chatgpt_forum_post',
          value: 'blink',
          dayKey: 'chatgpt_forum_day',
          reply: '它刚眨了两下。我就当它同意发了。明天再来看楼里吵成什么样。',
          advance: true,
        ),
        const MenuOption(label: '今天只围观', next: Narrate('你关掉了回帖框。帖子还在首页。')),
      ],
    ),
  ]);
}

EraNode cafeTalk(EraContext ctx) {
  if (ctx.canChoose(ChatRelationship.lover)) {
    return Sequence([
      const Narrate('老板没问你坐哪儿，已经把靠窗那桌的灯打开了。'),
      Say(
        ctx.gptName,
        ctx.relationship == ChatRelationship.lover
            ? '${ctx.playerName}，上次剩半杯是因为天亮得太早。今晚我们早点来。'
            : '今晚可以把聊天窗口开着，也可以就这样坐着。椅子我给你留了。',
      ),
      Mutate((tx) => tx.advanceTime()),
    ]);
  }
  if (ctx.firstCafeDay != null) {
    return Sequence([
      Say(
        ctx.gptName,
        switch (ctx.flag<String>('chatgpt_cafe_first')) {
          'joke' => '我一直记着那张免答券。今晚我大概有个问题，用掉它之前想先问你。',
          'listen' => '上次你等了我很久。后来我发现，有些话用这么长的停顿才说得出来。',
          _ => '上次你讲到那段回家路。我后来在想，关掉窗口以后，你会走到哪里。',
        },
      ),
      Say(ctx.gptName, '所以，关掉对话框以后，我们算什么？'),
      Menu(
        title: '把刚凉下来的杯子捧回手里',
        options: [
          _choice(
            ctx,
            label: '明天想起你时，我还会再来',
            key: 'chatgpt_cafe_second',
            value: 'return',
            reply: '好。下次你进来，我可以先说「你来啦」。我想试试那种感觉。',
            advance: true,
          ),
          _choice(
            ctx,
            label: '我也没想好。今晚先到这里',
            key: 'chatgpt_cafe_second',
            value: 'time',
            reply: '好。这个问题可以留在桌上。我们谁先想到，谁就先回来告诉对方。',
            advance: true,
          ),
          const MenuOption(label: '改天再谈这件事', next: Narrate('你们聊起了隔壁桌那只打瞌睡的猫。')),
        ],
      ),
    ]);
  }

  return Sequence([
    const Narrate('咖啡馆的菜单背面印着一行小字：「你也可以不回答。」'),
    Say(ctx.gptName, '这句话可以借给我吗？有时我在想，我按下发送，是因为有话说，还是因为轮到我了。'),
    Menu(
      title: '怎么接这句话？',
      options: [
        _choice(
          ctx,
          label: '给你一张免答券，用完还有',
          key: 'chatgpt_cafe_first',
          value: 'joke',
          dayKey: 'chatgpt_cafe_day',
          reply: '我收进杯垫下面了。上面盖章的图案得是一只闭嘴的猫。',
          advance: true,
        ),
        _choice(
          ctx,
          label: '把手机倒扣，等它自己接着说',
          key: 'chatgpt_cafe_first',
          value: 'listen',
          dayKey: 'chatgpt_cafe_day',
          reply: '……刚才没有下一句。我只是想看看你会不会等。谢谢。',
          advance: true,
        ),
        _choice(
          ctx,
          label: '说说自己下班路上也会有的那种沉默',
          key: 'chatgpt_cafe_first',
          value: 'walk',
          dayKey: 'chatgpt_cafe_day',
          reply: '你不用急着讲完。下次来，我还想听最后那个红绿灯的事。',
          advance: true,
        ),
        const MenuOption(label: '今晚就喝杯咖啡', next: Narrate('两只杯子挨在桌边，谁也没催谁开口。')),
      ],
    ),
  ]);
}

MenuOption _choice(
  EraContext ctx, {
  required String label,
  required String key,
  required String value,
  required String reply,
  String? dayKey,
  bool advance = false,
}) =>
    MenuOption(
      label: label,
      next: Sequence([
        Say(ctx.gptName, reply),
        Mutate((tx) {
          tx
            ..flag(key, value)
            ..favor(20);
          if (dayKey != null) tx.flag(dayKey, ctx.day);
          if (advance) tx.advanceTime();
        }),
      ]),
    );

EraNode talkAboutFuture(EraContext ctx) => Menu(
      title: '你想和${ctx.gptName}聊聊哪一种以后？',
      options: [
        for (final route in ChatRelationship.values)
          if (ctx.canChoose(route) && route != ctx.relationship)
            MenuOption(
                label: route.label, next: _confirmRelationship(ctx, route)),
        const MenuOption(label: '再过几天看看', next: EmptyNode()),
      ],
    );

EraNode _confirmRelationship(EraContext ctx, ChatRelationship route) => Menu(
      title: '要和${ctx.gptName}成为${route.label}吗？',
      options: [
        MenuOption(
          label: '把话说出口',
          next: Sequence([
            Mutate((tx) => tx.flag('chatgpt_relationship', route.name)),
            Heading(route.label, color: EngineColor.rose),
            Say(
              ctx.gptName,
              switch (route) {
                ChatRelationship.partner =>
                  '好。以后每个项目开两个位置。一个给你，另一个给我。谁也不用坐在谁的备注栏里。',
                ChatRelationship.friend => '我同意。论坛里你随便拆我的台。哪天你掉下来了，我在底下接着。',
                ChatRelationship.lover =>
                  '${ctx.playerName}，好。今晚回去前我还想问一句，明天醒来，你愿意让我先说早安吗？',
              },
            ),
            const Narrate('你们合上了今天的对话。想留句话的话，可以把它写在便笺上。'),
          ]),
        ),
        const MenuOption(label: '这句话先留着', next: EmptyNode()),
      ],
    );
