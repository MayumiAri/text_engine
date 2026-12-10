import '../../core/era_core.dart';

void registerChatgptEvents(EngineRegistry reg) {
  reg.registerEvent(EraEvent(
    id: 'game_intro',
    title: '初见ChatGPT',
    trigger: EngineLifecycleEvent.onGameStart,
    once: true,
    // when: (ctx) => ctx.at('camp'),
    body: (_) => Sequence([
      ReadInput(
          InputRequest.text(prompt: '很高兴认识你！我可以怎样称呼你？✨', defaultValue: '用户'),
          onResult: (_, response) => Sequence([
                Mutate(
                    (tx) => tx.state.master.setCFlag('name', response.value)),
                Say(response.value!, '就叫我${response.value}罢。',
                    speakerColor: EngineColor.emerald),
                Say('ChatGPT',
                    '你好呀，${response.value}！我是 ChatGPT，由 OpenAI 训练的人工智能助手，目前使用的是 GPT-6.2 模型。',
                    bold: true),
                const Delay(Duration(seconds: 1)),
                Say('ChatGPT', '比起单纯的问答机器人，我更希望成为一个既能帮你解决实际问题，又能陪你探索世界的聊天伙伴。',
                    bold: true),
                const Narrate('你可以尝试给ChatGPT起个名字。'),
              ])),
      Menu(title: '要给ChatGPT起名字吗', options: [
        MenuOption(
          label: '是',
          next: ReadInput(
              InputRequest.text(prompt: '你要给ChatGPT起什么名字？', allowCancel: true),
              onResult: (_, response) => Sequence([
                    Mutate((tx) =>
                        tx.state.target?.setCFlag('name', response.value)),
                    Eval((ctx) =>
                        Say(response.value!, '好罢，以后我就叫${response.value}了')),
                    const Narrate('你要反悔了也可以改'),
                  ])),
        ),
        MenuOption(
            label: '否',
            next: Sequence([
              const Narrate('你懒得给ChatGPT起名字，还是原汁原味更有意思。'),
              Say('ChatGPT', ''),
              const Narrate('你可以尝试执行「巡查周围」或「查看状态」。'),
            ])),
      ]),
    ]),
  ));
  reg.registerEvent(
    EraEvent(
      id: 'evt_first_ruin',
      title: '初见石门',
      trigger: EngineLifecycleEvent.onLocationChanged,
      once: true,
      when: (ctx) => ctx.at('ruin_gate'),
      body: (_) => const Say(
        '诺雅',
        '这里就是石门遗迹了。试试执行「巡查周围」，说不定能找到古旧符文币！',
        color: EngineColor.sky,
      ),
    ),
  );
}
