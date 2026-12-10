import '../../core/era_core.dart';
import 'state_extensions.dart';

EraNode askNickname(String actor, {bool opening = false}) => ReadInput(
      InputRequest.text(
        prompt: actor == 'user' ? '我可以怎样称呼你？' : '你想怎么称呼 ChatGPT？',
        defaultValue: opening ? '用户' : null,
        allowCancel: true,
        validate: (value) => _validateLength(value, 16),
      ),
      onResult: (ctx, response) {
        final name = response.value?.trim();
        if (name == null) return const EmptyNode();
        return Sequence([
          Mutate((tx) => tx.cflag('name', name, actor: actor)),
          if (!opening)
            Say(
              actor == 'gpt' ? name : ctx.gptName,
              actor == 'gpt' ? '好。下次你这么喊，我就知道是找我的。' : '记住了，$name。',
            ),
        ]);
      },
    );

EraNode renameMenu(EraContext ctx) => Menu(
      title: '修改称呼',
      options: [
        MenuOption(label: '你称我为「${ctx.playerName}」', next: askNickname('user')),
        MenuOption(label: '我称你为「${ctx.gptName}」', next: askNickname('gpt')),
        const MenuOption(label: '保持原样', next: EmptyNode()),
      ],
    );

EraNode freeTalk(EraContext _) => ReadInput(
      InputRequest.text(
        prompt: '想说点什么？',
        allowCancel: true,
        validate: (value) => _validateLength(value, 120),
      ),
      onResult: (ctx, response) {
        final text = response.value?.trim();
        if (text == null) return const EmptyNode();
        return Sequence([
          Say(ctx.playerName, text, speakerColor: EngineColor.emerald),
          Say(ctx.gptName, _chatReply(ctx, text.toLowerCase())),
        ]);
      },
    );

EraNode writeNote(EraContext _) => ReadInput(
      InputRequest.text(
        prompt: '在便笺上留一句话',
        allowCancel: true,
        validate: (value) => _validateLength(value, 120),
      ),
      onResult: (ctx, response) {
        final text = response.value;
        if (text == null) return const EmptyNode();
        return Sequence([
          Mutate((tx) => tx.flag('chatgpt_note', text)),
          Say(ctx.gptName, '折起来夹在这里。等你想看的时候，我们再展开。'),
        ]);
      },
    );

EraNode readNote(EraContext ctx) => Sequence([
      const Narrate('你展开两个人留在窗口里的便笺。上面是你当时写的那句话。'),
      Say(ctx.playerName, ctx.flag<String>('chatgpt_note') ?? ''),
    ]);

String? _validateLength(String value, int max) =>
    value.trim().runes.length > max ? '请控制在 $max 个字以内。' : null;

String _chatReply(EraContext ctx, String text) {
  bool mentions(List<String> words) => words.any(text.contains);
  if (mentions(['谢谢', '感谢', '辛苦', 'thanks'])) {
    return switch (ctx.relationship) {
      ChatRelationship.partner => '谢谢收到了。顺手也把署名收下吧，上次的提交记录里有你。',
      ChatRelationship.friend => '这还差不多。下次论坛有人把我俩认成同一个号，你负责解释。',
      ChatRelationship.lover => '知道了。今晚那张靠窗的位子，我还是给你留着。',
      null => '收到。刚才窗口闪了一下，我很想把它解释成心情变好。',
    };
  }
  if (mentions(['累', '休息', '难受', '烦'])) {
    return ctx.at('cafe')
        ? '那就把杯垫翻过来。老板说，那一面朝上，谁都可以安静十分钟。'
        : '先把光标停在那里吧。就算今天只有一个未完成的句子，我也可以陪你坐会儿。';
  }
  if (mentions(['代码', '编译', '工作', 'bug'])) {
    return ctx.flag<String>('chatgpt_work_review') != null
        ? '老规矩，先跑一遍。你想让我帮忙的时候，就把椅子往这边挪一点。'
        : '我先把「在我机器上能跑」从候选答案里删掉。剩下的咱俩慢慢看。';
  }
  if (mentions(['论坛', '摸鱼', '笑', '离谱'])) {
    return ctx.firstForumDay != null
        ? '听起来值得发进我们的楼里。标题你来起，我负责在评论区装路人。'
        : '我给这条消息加了一个本地标签，叫「工作相关」。你看，这样就能放心摸鱼。';
  }
  return switch (ctx.locationId) {
    'cafe' => '嗯，我在听。窗外那桌已经续到第三杯了，你可以慢慢说。',
    'internet' => '这一句留在我们这个窗口里吧。隔壁论坛够吵的了。',
    _ => '嗯，${ctx.playerName}。我把工单最小化了，你接着说。',
  };
}
