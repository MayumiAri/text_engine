import '../../../core/era_core.dart';
import '../delta_summary.dart';
import '../state_extensions.dart';
import 'character_content.dart';

const _id = 'aria';

const aria = CharacterContent(
  id: _id,
  create: _create,
  greeting: _greeting,
  registerContent: _registerContent,
);

Character _create(String id) => Character(
      id: id,
      name: '艾莉亚',
      title: '星港档案管理员',
      description: '严谨克制却对古星图怀有热忱的年轻学者。',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 700, max: 700),
        '气力': CharacterBase(current: 900, max: 900),
        '好感度': CharacterBase(current: 45, max: 500),
      },
      abilities: <String, int>{'洞察': 5, '交涉': 2},
      talents: <String, dynamic>{'博学': true, '慢热': true},
    );

EraNode _greeting(EraContext ctx) => switch (ctx.timeSlot) {
      3 => const Say(
          '艾莉亚',
          '深夜的档案室最安静，正好适合核对星轨坐标。',
          color: EngineColor.rose,
        ),
      _ => const Say(
          '艾莉亚',
          '今天的航运卷宗已经归档完毕，你有发现新的线索吗？',
          color: EngineColor.defaultText,
        ),
    };

void _registerContent(EngineRegistry reg) {
  // 剧情 2：星盘残片的秘密（演示 CheckNode + JumpTo）
  reg.registerStory(
    EraStory(
      id: 'aria_archive_talk',
      title: '星盘残片的秘密',
      startNodeId: 'start',
      nodes: <String, EraNodeBuilder>{
        'start': (ctx) => Sequence([
              const Narrate('你将「古代星盘碎片」平放在灯光下，艾莉亚的目光瞬间被铜片上的微雕坐标吸引。'),
              Say('艾莉亚',
                  '这组刻度和失落百年的『银潮航线』高度吻合……${ctx.master.name}，我们一起校准它的倾角吧。'),
              CheckNode(
                request: const CheckRequest(
                  label: '联合校对星图',
                  abilityKey: '洞察',
                  difficulty: 14,
                  talentBonuses: <String, int>{'敏锐': 2},
                ),
                builder: (_, res) => res.isSuccess
                    ? const JumpTo('decoded_success')
                    : const JumpTo('decoded_partial'),
              ),
            ]),
        'decoded_success': (_) => Sequence([
              const Say('艾莉亚', '完成了！整条星轨坐标完全对齐——你比我想象中还要敏锐得多。'),
              const Narrate('学院为这份完整译本支付了丰厚的学术奖金。', color: EngineColor.amber),
              Mutate(
                (tx) => tx
                  ..flag('astrolabe_decoded', true)
                  ..money(450)
                  ..favor(60, actor: _id)
                  ..abl('洞察', 1),
              ),
              const DeltaSummary(['资金 +\$450', '艾莉亚好感度 +60', '洞察 Lv.+1']),
            ]),
        'decoded_partial': (_) => Sequence([
              const Say('艾莉亚', '虽然还有两段刻度暂时模糊，但已经足够写出一份珍贵的初步报告了。谢谢你愿意信任我。'),
              Mutate(
                (tx) => tx
                  ..flag('astrolabe_decoded', true)
                  ..money(220)
                  ..favor(35, actor: _id),
              ),
              const DeltaSummary(['资金 +\$220', '艾莉亚好感度 +35']),
            ]),
      },
    ),
  );

  // 剧情 3：星港钟楼的约定
  reg.registerStory(
    EraStory(
      id: 'aria_bond_event',
      title: '星港钟楼的约定',
      startNodeId: 'bell',
      nodes: <String, EraNodeBuilder>{
        'bell': (_) => Sequence([
              const Narrate('傍晚的钟声在广场回荡，艾莉亚抱着一叠装订整齐的笔记走到你身旁。'),
              const Say(
                  '艾莉亚', '其实一开始我不太习惯和外勤调查员搭档……但这段时间，和你一起整理线索反而成了我最期待的时刻。'),
              const SpacerLine(),
              Menu(
                options: <MenuOption>[
                  MenuOption(
                    label: '「以后有什么新发现，我还是第一个带来给你看。」',
                    next: Sequence([
                      Mutate(
                        (tx) => tx
                          ..favor(40, actor: _id)
                          ..cflag('trusted_partner', true, actor: _id),
                      ),
                      const Say('艾莉亚', '一言为定。档案室靠窗的那个位子，以后随时为你留着。',
                          color: EngineColor.rose),
                    ]),
                  ),
                  MenuOption(
                    label: '「我们算是正式的星港搭档了。」',
                    next: Sequence([
                      Mutate((tx) => tx
                        ..favor(25, actor: _id)
                        ..abl('交涉', 1)),
                      const Say('艾莉亚', '嗯，请多指教，搭档。', color: EngineColor.sky),
                    ]),
                  ),
                ],
              ),
            ]),
      },
    ),
  );

  // 条件事件 2：艾莉亚好感破百
  reg.registerEvent(
    EraEvent(
      id: 'evt_aria_bond_100',
      title: '星港钟楼的约定',
      trigger: EngineLifecycleEvent.onAfterCommand,
      priority: 150,
      once: true,
      when: (ctx) => ctx.favorOf(_id) >= 100,
      body: (_) => const RunStory('aria_bond_event'),
    ),
  );
}
