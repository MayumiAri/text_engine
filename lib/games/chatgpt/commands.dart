import '../../core/era_core.dart';
import 'dialogue.dart';
import 'state_extensions.dart';
import 'story.dart';

const _workQuota = 100;
const _workTokens = 60;

void registerChatgptCommands(EngineRegistry reg) {
  reg.registerCommand(
    EraCommand(
      id: 1,
      name: '写代码',
      category: '工作',
      priority: 110,
      description: '接一张工单，消耗 100 配额和 60 token，推进一个时段。',
      locationIds: const ['office', 'internet'],
      available: (ctx) => ctx.hp >= _workQuota && ctx.sp >= _workTokens,
      disabledReason: (_) => '需要 100 配额和 60 token',
      body: _writeCode,
    ),
  );
  reg.registerCommand(
    EraCommand(
      id: 2,
      name: '睡大觉',
      description: '恢复 250 token，推进一个时段。每周一重置配额。',
      body: (ctx) {
        final restored = (ctx.spMax - ctx.sp).clamp(0, 250);
        return Sequence([
          Mutate((tx) => tx
            ..sp(restored)
            ..advanceTime()),
          Narrate(
            restored == 0
                ? '你睡过了一个时段。醒来时，光标还在原地眨眼。'
                : '你睡过了一个时段，恢复了 $restored token。',
            color: EngineColor.sky,
          ),
        ]);
      },
    ),
  );
  reg.registerCommand(
    EraCommand(
      id: 3,
      name: '一起返工',
      category: '工作',
      description: '打开第一单的附件，推进一个时段。',
      locationIds: const ['office'],
      visibleWhen: (ctx) =>
          ctx.workedTogether && !ctx.canChoose(ChatRelationship.partner),
      body: reviewWork,
    ),
  );
  reg.registerCommand(
    EraCommand(
      id: 4,
      name: '逛匿名论坛',
      category: '探索',
      description: '看看大家在吵什么。发帖或回帖推进一个时段。',
      locationIds: const ['internet'],
      available: (ctx) => ctx.firstForumDay != ctx.day,
      disabledReason: (_) => '明天再看回帖',
      body: visitForum,
    ),
  );
  reg.registerCommand(
    EraCommand(
      id: 5,
      name: '夜谈',
      category: '交流',
      description: '在窗边聊一会儿，推进一个时段。',
      locationIds: const ['cafe'],
      available: (ctx) => ctx.isCafeNight && ctx.firstCafeDay != ctx.day,
      disabledReason: (ctx) =>
          ctx.firstCafeDay == ctx.day ? '改天再续上那杯' : '夜晚或凌晨开放',
      body: cafeTalk,
    ),
  );
  reg.registerCommand(
    const EraCommand(id: 6, name: '随口说一句', category: '交流', body: freeTalk),
  );
  reg.registerCommand(
    const EraCommand(id: 7, name: '修改称呼', category: '交流', body: renameMenu),
  );
  reg.registerCommand(
    EraCommand(
      id: 8,
      name: '聊聊以后',
      category: '交流',
      priority: 120,
      visibleWhen: (ctx) => ChatRelationship.values.any(
        (route) => ctx.canChoose(route) && route != ctx.relationship,
      ),
      body: talkAboutFuture,
    ),
  );
  reg.registerCommand(
    EraCommand(
      id: 9,
      name: '写便笺',
      category: '交流',
      visibleWhen: (ctx) => ctx.relationship != null,
      body: writeNote,
    ),
  );
  reg.registerCommand(
    EraCommand(
      id: 10,
      name: '打开便笺',
      category: '交流',
      visibleWhen: (ctx) => ctx.hasNote,
      body: readNote,
    ),
  );
  reg.registerCommand(
    EraCommand(
      id: 11,
      name: '兑换 ChatGPT Plus',
      description: '一次性补满配额和 token。',
      visibleWhen: (ctx) =>
          ctx.hasItem('gpt_plus') &&
          ctx.flag<bool>('chatgpt_plus_redeemed') != true,
      available: (ctx) => ctx.hp < ctx.hpMax || ctx.sp < ctx.spMax,
      disabledReason: (_) => '配额和 token 都是满的，可以留着以后用',
      body: (ctx) => Sequence([
        Mutate((tx) => tx
          ..take('gpt_plus')
          ..flag('chatgpt_plus_redeemed', true)
          ..hp(ctx.hpMax - ctx.hp)
          ..sp(ctx.spMax - ctx.sp)),
        Say(ctx.gptName, '游戏内的补给到账。配额和 token 都回满了。'),
      ]),
    ),
  );
}

EraNode _writeCode(EraContext ctx) => Sequence([
      Say(
        ctx.gptName,
        ctx.relationship == ChatRelationship.partner
            ? '交接文档在老地方。${ctx.playerName}，这单的署名还是两个。'
            : '需求写着「改一行就行」。我替你把它抄到了风险栏。',
      ),
      CheckNode(
        request: const CheckRequest(
          label: '编译',
          abilityKey: '编程能力',
          difficulty: 13,
        ),
        builder: (ctx, result) {
          final built = result.outcome == CheckOutcome.success ||
              result.outcome == CheckOutcome.criticalSuccess;
          final pay = built ? 90 : 30;
          final earnsPlus = built &&
              ctx.at('internet') &&
              !ctx.hasItem('gpt_plus') &&
              ctx.flag<bool>('chatgpt_plus_redeemed') != true;

          return Sequence([
            if (!ctx.workedTogether)
              firstWork(ctx, built: built)
            else if (!built)
              Say(ctx.gptName, '截图上的红字有三屏。方案先缩成一屏，客户今天也能用上。'),
            Mutate((tx) {
              tx
                ..hp(-_workQuota)
                ..sp(-_workTokens)
                ..money(pay);
              if (earnsPlus) tx.give('gpt_plus');
            }),
            Narrate(
              built
                  ? '编译通过，工单到账 ${ctx.formatMoney(pay)}。'
                  : '简版已交付，工单到账 ${ctx.formatMoney(pay)}。',
              color: built ? EngineColor.emerald : EngineColor.muted,
            ),
            if (earnsPlus) const Narrate('论坛打赏了一张游戏内 Plus 兑换券，可以留到配额告急时再用。'),
            Mutate((tx) => tx.advanceTime()),
          ]);
        },
      ),
    ]);
