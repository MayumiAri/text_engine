import '../../core/era_core.dart';
import 'scenes.dart';
import 'state_extensions.dart';

void registerStarportStoriesAndEvents(EngineRegistry reg) {
  // 剧情 1：旧港市集的赠饮（演示 MenuOption.when 与 JumpTo 多节点图）
  reg.registerStory(
    EraStory(
      id: 'market_encounter',
      title: '旧港市集的赠饮',
      startNodeId: 'intro',
      nodes: <String, EraNodeBuilder>{
        'intro': (ctx) => Sequence([
          const Narrate('刚踏入旧港市集，挂着黄铜风铃的杂货铺老板便笑着朝你招手。'),
          Say('杂货铺老板', '哟，这不是 ${ctx.master.name} 吗？新烘的一批琥珀冷萃刚装瓶，顺手拿一瓶尝尝？'),
          const SpacerLine(),
          Menu(
            options: <MenuOption>[
              MenuOption(
                label: '爽快收下并聊聊市集近况',
                next: Sequence([
                  Mutate((tx) => tx..give('amber_coffee')..flag('market_friend', true)),
                  const JumpTo('accept'),
                ]),
              ),
              MenuOption(
                label: '礼貌付下零钱以示支持（-\$30，提升委托经验）',
                when: ctx.money >= 30,
                next: Sequence([
                  Mutate((tx) => tx..money(-30)..give('amber_coffee')..exp('委托经验', 20)),
                  const JumpTo('pay'),
                ]),
              ),
            ],
          ),
        ]),
        'accept': (_) => const Say('杂货铺老板', '哈哈，以后需要调查装备或给同伴挑礼物，尽管来我这里！'),
        'pay': (_) => const Say('杂货铺老板', '真讲究啊！那这瓶算我半价，还附赠你一条消息——旧观星台最近常能挖到好东西。'),
      },
    ),
  );

  // 剧情 2：星盘残片的秘密（演示 CheckNode + JumpTo）
  reg.registerStory(
    EraStory(
      id: 'aria_archive_talk',
      title: '星盘残片的秘密',
      startNodeId: 'start',
      nodes: <String, EraNodeBuilder>{
        'start': (ctx) => Sequence([
          const Narrate('你将「古代星盘碎片」平放在灯光下，艾莉亚的目光瞬间被铜片上的微雕坐标吸引。'),
          Say('艾莉亚', '这组刻度和失落百年的『银潮航线』高度吻合……${ctx.master.name}，我们一起校准它的倾角吧。'),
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
              ..favor(60, actor: 'aria')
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
              ..favor(35, actor: 'aria'),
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
          const Say('艾莉亚', '其实一开始我不太习惯和外勤调查员搭档……但这段时间，和你一起整理线索反而成了我最期待的时刻。'),
          const SpacerLine(),
          Menu(
            options: <MenuOption>[
              MenuOption(
                label: '「以后有什么新发现，我还是第一个带来给你看。」',
                next: Sequence([
                  Mutate(
                    (tx) => tx
                      ..favor(40, actor: 'aria')
                      ..cflag('trusted_partner', true, actor: 'aria'),
                  ),
                  const Say('艾莉亚', '一言为定。档案室靠窗的那个位子，以后随时为你留着。', color: EngineColor.rose),
                ]),
              ),
              MenuOption(
                label: '「我们算是正式的星港搭档了。」',
                next: Sequence([
                  Mutate((tx) => tx..favor(25, actor: 'aria')..abl('交涉', 1)),
                  const Say('艾莉亚', '嗯，请多指教，搭档。', color: EngineColor.sky),
                ]),
              ),
            ],
          ),
        ]),
      },
    ),
  );

  // 条件事件 1：首次抵达旧港市集
  reg.registerEvent(
    EraEvent(
      id: 'evt_first_market',
      title: '旧港市集的赠饮',
      trigger: EngineLifecycleEvent.onLocationChanged,
      priority: 120,
      once: true,
      when: (ctx) => ctx.at('old_market'),
      body: (_) => const RunStory('market_encounter'),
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
      when: (ctx) => ctx.favorOf('aria') >= 100,
      body: (_) => const RunStory('aria_bond_event'),
    ),
  );
}

void registerStarportLifecycleHooks(EraEngine engine) {
  engine.eventBus.on(
    EngineLifecycleEvent.onDayChanged,
    (ctx, _) => Sequence([
      Mutate((tx) => tx..hp(150)..sp(150)),
      Notice(
        '新的一天开始了（第 ${ctx.day} 天）。经过整夜休整，体力与气力各自然恢复了 150 点。',
        title: '星港晨报',
        tone: CalloutTone.info,
      ),
    ]),
  );

  engine.eventBus.on(
    EngineLifecycleEvent.onAfterCommand,
    (ctx, _) => ctx.hp <= 200
        ? Narrate(
            '提示：当前体力偏低（${ctx.hp}/${ctx.hpMax}），建议执行「港畔小憩」或使用背包补给品。',
            color: EngineColor.amber,
          )
        : const EmptyNode(),
  );
}
