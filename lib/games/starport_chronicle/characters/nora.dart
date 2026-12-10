import '../../../core/era_core.dart';
import '../state_extensions.dart';
import 'character_content.dart';

const _id = 'nora';
const _name = '诺拉';
const _storyId = 'nora.observatory_echo';
const _storyTitle = '穹顶下的回声';
const _heardEcho = 'heard_dome_echo';

const nora = CharacterContent(
  id: _id,
  create: _create,
  greeting: _greeting,
  registerContent: _registerContent,
);

Character _create(String id) => Character(
      id: id,
      name: _name,
      title: '港务测绘员',
      description: '习惯随身带着一支粉笔，沿途记录风向与回声。',
      bases: {
        '体力': CharacterBase(current: 800, max: 800),
        '气力': CharacterBase(current: 750, max: 750),
        '好感度': CharacterBase(current: 30, max: 500),
      },
      abilities: {'洞察': 4, '交涉': 2},
      talents: {'方向感': true},
    );

EraNode _greeting(EraContext ctx) {
  if (ctx.cflag<bool>(_heardEcho, actor: _id) == true) {
    return const Say(_name, '下次听见两声回响，记得数一数它们隔了多久。');
  }
  return const Say(_name, '你留意过吗？风经过不同的楼梯，声音也不一样。');
}

void _registerContent(EngineRegistry reg) {
  reg.registerStory(
    EraStory(
      id: _storyId,
      title: _storyTitle,
      startNodeId: 'dome',
      nodes: {
        'dome': (_) => Sequence([
              const Narrate('刚登上旧观星台，诺拉便用粉笔在铜穹下画了一道短线。'),
              const Say(_name, '在这里拍一下手，声音会从两个方向回来。要听听吗？'),
              Menu(
                options: [
                  MenuOption(
                    label: '站到粉笔线旁，仔细听回声',
                    next: Sequence([
                      Mutate((tx) => tx
                        ..cflag(_heardEcho, true, actor: _id)
                        ..favor(15, actor: _id)),
                      const Say(_name, '第二声更轻。那下面还有一层，这张旧图漏画了。'),
                    ]),
                  ),
                  const MenuOption(
                    label: '先去查看观星仪',
                    next: Say(_name, '好，你去看仪器，我把这处回声记在图上。'),
                  ),
                ],
              ),
            ]),
      },
    ),
  );

  reg.registerEvent(
    EraEvent(
      id: 'nora.first_observatory_visit',
      title: _storyTitle,
      trigger: EngineLifecycleEvent.onLocationChanged,
      when: (ctx) =>
          ctx.at('observatory') && ctx.state.characters.containsKey(_id),
      body: (_) => const RunStory(_storyId),
    ),
  );
}
