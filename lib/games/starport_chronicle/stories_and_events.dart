import '../../core/era_core.dart';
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
