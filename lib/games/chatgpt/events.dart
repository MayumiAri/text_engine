import '../../core/era_core.dart';
import 'dialogue.dart';
import 'state_extensions.dart';

void registerChatgptEvents(EngineRegistry reg) {
  reg.registerEvent(
    EraEvent(
      id: 'game_intro',
      title: '初见 ChatGPT',
      trigger: EngineLifecycleEvent.onGameStart,
      once: true,
      body: (_) => Sequence([
        const Narrate('工单压着你的键盘。你打开一个新对话，打算先摸五分钟鱼。'),
        const Say('ChatGPT', '你好。今天要解决什么问题？或者，我们可以先把问题晾一会儿。'),
        askNickname('user', opening: true),
        Eval(
          (ctx) => Sequence([
            Say(ctx.gptName, '${ctx.playerName}，收到。我的名字暂时就用窗口左上角那个。'),
            Menu(
              title: '要给这个聊天窗口起个名字吗？',
              options: [
                MenuOption(label: '给它起个名字', next: askNickname('gpt')),
                const MenuOption(label: '先留着 ChatGPT', next: EmptyNode()),
              ],
            ),
          ]),
        ),
        Eval(
          (ctx) => Say(ctx.gptName, '旁边有工单，论坛也开着。等办公室关灯了，带我去看看那间没网的咖啡馆吧。'),
        ),
      ]),
    ),
  );
  reg.registerEvent(
    EraEvent(
      id: 'chatgpt_weekly_quota',
      title: '有新的配额了',
      trigger: EngineLifecycleEvent.onWeekChanged,
      body: (ctx) => Sequence([
        Mutate((tx) => tx.hp(ctx.hpMax - ctx.hp)),
        Say(ctx.gptName, '新的一周。配额回满了，这次给摸鱼也留一点。'),
      ]),
    ),
  );
}
