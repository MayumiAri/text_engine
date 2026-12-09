import '../../core/era_core.dart';

/// 「星港纪事」独立游戏模块入口定义（在 `lib/games/games.dart` 中注册即可自动接入游戏库主页）
const GameEntry starportChronicleGame = GameEntry(
  id: 'starport_chronicle',
  title: '星港纪事',
  subtitle: '都市奇幻港口调查与羁绊养成',
  description: '在海风与钟楼交织的星港自由探索、承接调查委托、收集装备与古星图残片，并与艾莉亚、凯尔等同伴逐步建立深厚羁绊。',
  version: '3.0.0',
  author: 'ERA Showcase',
  accentColor: EngineColor.accent,
  highlights: <String>['4 个地点', '2 位同伴', '商店与装备', '分支剧情图', '自定义情报板'],
  createModule: ChronicleGameModule.new,
);

// =============================================================================
// 1. 可复用声明式组件（类似 Flutter StatelessWidget）
// =============================================================================

/// 根据当前互动目标与时段动态生成问候语的复用组件（Dart 3 模式匹配 + switch 表达式）
class CompanionGreeting extends StatelessEraNode {
  const CompanionGreeting();

  @override
  EraNode build(EraContext ctx) => switch ((ctx.target?.id, ctx.timeSlot)) {
    ('aria', 3) => const Say(
      '艾莉亚',
      '深夜的档案室最安静，正好适合核对星轨坐标。',
      color: EngineColor.rose,
    ),
    ('aria', _) => const Say(
      '艾莉亚',
      '今天的航运卷宗已经归档完毕，你有发现新的线索吗？',
      color: EngineColor.defaultText,
    ),
    ('kael', 0) => const Say(
      '凯尔',
      '早啊！刚给飞艇换完黄铜阀门，今天去哪转转？',
      color: EngineColor.sky,
    ),
    ('kael', _) => const Say(
      '凯尔',
      '旧港的风向不错，随时可以帮你打听消息。',
      color: EngineColor.sky,
    ),
    _ => Narrate('${ctx.locationName}的海风正轻轻拂过。', color: EngineColor.muted),
  };
}

/// 统一格式的收益/变动提示组件
class DeltaSummary extends StatelessEraNode {
  final List<String> entries;
  final EngineColor color;

  const DeltaSummary(this.entries, {this.color = EngineColor.emerald});

  @override
  EraNode build(EraContext ctx) => Narrate(
    '变动：${entries.join(' · ')}',
    color: color,
  );
}

// =============================================================================
// 2. 自定义声明式子场景（类似 Flutter 页面 Widget）
// =============================================================================

/// 「星港情报板」示范子场景：完全用 build(ctx) + 原生 Dart 集合 if / switch 表达
class HarborBoardScene extends EraScene {
  @override
  String get id => 'harbor_board';

  @override
  String get title => '星港情报板';

  @override
  EraNode build(EraContext ctx) {
    final alreadyReadToday = ctx.flag<int>('board_last_day') == ctx.day;

    return Sequence([
      Heading(
        '星港情报板',
        subtitle: '第 ${ctx.day} 天 · ${ctx.timeSlotName} · 航运与传闻汇总',
        color: EngineColor.sky,
      ),
      const CompanionGreeting(),
      const SpacerLine(),
      const RuleLine(title: '近期热点'),
      Narrate(
        switch (ctx.timeSlot) {
          0 => '· 早班飞艇准点靠岸，旧港市集的咖啡摊刚刚出炉新品。',
          1 => '· 海风事务所贴出了数张高额寻物委托，适合具备交涉或洞察专长的调查员。',
          2 => '· 夕阳沉入外海，崖顶旧观星台的雾气逐渐散去。',
          _ => '· 深夜的星港静谧无声，唯有钟楼灯火仍亮着。',
        },
      ),
      if (!ctx.hasItem('astrolabe_shard') && ctx.flag<bool>('astrolabe_decoded') != true)
        const Narrate(
          '· 传闻：旧观星台坍塌石柱附近偶尔能发现镌刻星轨的古旧残片。',
          color: EngineColor.amber,
        )
      else if (ctx.flag<bool>('astrolabe_decoded') == true)
        const Narrate(
          '· 学院快讯：失落百年的『银潮航线』残片译本已正式收录入馆！',
          color: EngineColor.emerald,
        ),
      const SpacerLine(),
      if (!alreadyReadToday)
        ActionButton(
          label: '抄录今日航运线索（洞察经验 +10）',
          category: '情报',
          color: EngineColor.accent,
          onPressed: (c) => Sequence([
            Mutate((tx) => tx
              ..exp('探索经验', 10)
              ..flag('board_last_day', c.day)),
            const Notice('你记下了今日的潮汐与商船动向（探索经验 +10）。', tone: CalloutTone.success),
            const Pause(prompt: '点击或按回车返回情报板...'),
          ]),
        )
      else
        const Narrate('今日的公开情报已经整理完毕，明天再来看看吧。', color: EngineColor.muted),
      const SpacerLine(),
      ActionButton(
        commandId: 0,
        label: '[0] 返回主场景',
        category: '系统',
        color: EngineColor.muted,
        onPressed: (_) => const PopScene(),
      ),
    ]);
  }
}

// =============================================================================
// 3. 「星港纪事」纯 Dart 声明式模组（100% 原生 Dart 3 + switch，支持无损热重载）
// =============================================================================

class ChronicleGameModule extends EraModule {
  @override
  String get id => 'starport_chronicle';

  @override
  String get name => '星港纪事 · 纯声明式示范模组';

  @override
  String get version => '3.0.0';

  @override
  String get description => '完全基于 Flutter 风格 EraNode 树与原生 Dart switch 表达式编写。';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'starport_chronicle',
      title: '星港纪事',
      subtitle: '都市奇幻港口调查与羁绊养成',
      version: '3.0.0',
      author: 'ERA Showcase',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['清晨', '午后', '黄昏', '深夜'],
      money: 480,
      startLocationId: 'harbor_square',
      masterId: 'player',
      targetId: 'aria',
      inventory: <String, int>{
        'amber_coffee': 2,
        'velvet_bookmark': 1,
      },
      flags: <String, dynamic>{'prologue_done': true},
    );

    _registerLocations(reg);
    _registerCharacters(reg);
    _registerItemsAndShops(reg);
    _registerCommands(reg);
    _registerStoriesAndEvents(reg);
    _registerLifecycleHooks(engine);
  }

  void _registerLocations(EngineRegistry reg) {
    for (final loc in const <LocationDefinition>[
      LocationDefinition(
        id: 'harbor_square',
        name: '星港广场',
        description: '海风拂过青石钟楼，港口的飞艇泊位与咖啡露台在此交汇。',
        connectedIds: <String>['guild_hall', 'old_market', 'observatory'],
        tags: <String>['hub', 'safe'],
      ),
      LocationDefinition(
        id: 'guild_hall',
        name: '海风事务所',
        description: '挂满航线图与委托悬赏的木质大厅，是获取酬金与情报的核心场所。',
        connectedIds: <String>['harbor_square', 'old_market'],
        tags: <String>['work', 'indoor'],
      ),
      LocationDefinition(
        id: 'old_market',
        name: '旧港市集',
        description: '摊位林立的拱廊街区，空气中飘散着烘焙豆与黄铜机油的混合气息。',
        connectedIds: <String>['harbor_square', 'guild_hall'],
        tags: <String>['market', 'shop'],
      ),
      LocationDefinition(
        id: 'observatory',
        name: '旧观星台',
        description: '矗立在崖顶的古老铜穹遗迹，夜晚能望见清晰的海平线星轨。',
        connectedIds: <String>['harbor_square'],
        travelTimeCost: 1,
        tags: <String>['explore', 'ruin'],
      ),
    ]) {
      reg.registerLocation(loc);
    }
  }

  void _registerCharacters(EngineRegistry reg) {
    reg.registerCharacter(
      Character(
        id: 'player',
        name: '林砚',
        title: '自由调查员',
        description: '擅长整理线索与协调委托的星港调查员。',
        bases: <String, CharacterBase>{
          '体力': CharacterBase(current: 1000, max: 1000),
          '气力': CharacterBase(current: 800, max: 800),
          '理智': CharacterBase(current: 100, max: 100),
        },
        abilities: <String, int>{'交涉': 3, '洞察': 3, '体术': 2},
        experiences: <String, int>{'委托经验': 0, '探索经验': 0},
        talents: <String, dynamic>{'冷静': true, '敏锐': true},
      ),
    );

    reg.registerCharacter(
      Character(
        id: 'aria',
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
      ),
    );

    reg.registerCharacter(
      Character(
        id: 'kael',
        name: '凯尔',
        title: '飞艇整备技师',
        description: '爽朗干练的机械师，对旧港的每条暗巷都了如指掌。',
        bases: <String, CharacterBase>{
          '体力': CharacterBase(current: 1200, max: 1200),
          '气力': CharacterBase(current: 850, max: 850),
          '好感度': CharacterBase(current: 35, max: 500),
        },
        abilities: <String, int>{'体术': 4, '交涉': 3},
        talents: <String, dynamic>{'巧手': true, '直爽': true},
      ),
    );
  }

  void _registerItemsAndShops(EngineRegistry reg) {
    reg.registerItem(
      ItemDefinition(
        id: 'amber_coffee',
        name: '琥珀冷萃咖啡',
        description: '旧港特色冷萃，饮用后恢复 250 气力与 100 体力。',
        type: ItemType.consumable,
        price: 60,
        onUse: (_) => Sequence([
          Mutate((tx) => tx..sp(250)..hp(100)),
          const Narrate('浓郁微苦的咖啡让你精神一振（体力 +100，气力 +250）。', color: EngineColor.emerald),
        ]),
      ),
    );

    reg.registerItem(
      ItemDefinition(
        id: 'field_medkit',
        name: '便携医疗包',
        description: '包含绷带与镇痛膏，恢复 450 体力。',
        type: ItemType.consumable,
        price: 110,
        onUse: (_) => Sequence([
          Mutate((tx) => tx.hp(450)),
          const Narrate('简单处理了疲惫与擦伤（体力 +450）。', color: EngineColor.emerald),
        ]),
      ),
    );

    // 使用原生 Dart switch 表达式实现差异化赠礼效果（不同同伴有专属台词与好感加成）
    reg.registerItem(
      ItemDefinition(
        id: 'velvet_bookmark',
        name: '星纹丝绒书签',
        description: '精致的烫金书签，赠予喜爱古籍的同伴会有额外惊喜。',
        type: ItemType.gift,
        price: 140,
        onUse: (ctx) => switch (ctx.target?.id) {
          'aria' => Sequence([
            Mutate((tx) => tx.favor(45)),
            const Say(
              '艾莉亚',
              '这上面的星轨纹路竟然是旧历星图样式……我很喜欢，谢谢你。',
              color: EngineColor.rose,
            ),
            const DeltaSummary(['艾莉亚好感度 +45（格外喜爱）'], color: EngineColor.rose),
          ]),
          'kael' => Sequence([
            Mutate((tx) => tx.favor(20)),
            const Say(
              '凯尔',
              '哈哈，我平时看维修手册多过看书，不过夹在图纸里挺帅的！',
              color: EngineColor.sky,
            ),
            const DeltaSummary(['凯尔好感度 +20'], color: EngineColor.rose),
          ]),
          _ => Sequence([
            Mutate((tx) => tx.favor(30)),
            Narrate('${ctx.target?.name ?? '同伴'} 收下了星纹丝绒书签（好感度 +30）。', color: EngineColor.rose),
          ]),
        },
      ),
    );

    reg.registerItem(
      const ItemDefinition(
        id: 'brass_monocle',
        name: '黄铜星图单片镜',
        description: '精密校准的光学镜片，装备后提升 洞察 +2。',
        type: ItemType.equipment,
        equipSlot: '饰品',
        price: 320,
        statBonuses: <String, int>{'洞察': 2},
      ),
    );

    reg.registerItem(
      const ItemDefinition(
        id: 'guild_emblem',
        name: '银质调停徽章',
        description: '象征星港信誉的徽章，装备后提升 交涉 +2。',
        type: ItemType.equipment,
        equipSlot: '徽章',
        price: 340,
        statBonuses: <String, int>{'交涉': 2},
      ),
    );

    reg.registerItem(
      const ItemDefinition(
        id: 'astrolabe_shard',
        name: '古代星盘碎片',
        description: '在旧观星台发现的铭文残片，似乎记载着旧历航道坐标。',
        type: ItemType.keyItem,
        price: 0,
      ),
    );

    reg.registerShop(
      const ShopDefinition(
        id: 'old_market_shop',
        name: '旧港杂货铺',
        description: '货架上摆满提神饮品、精致赠礼与星港工匠打造的调查装备。',
        locationId: 'old_market',
        entries: <ShopItemEntry>[
          ShopItemEntry(itemId: 'amber_coffee'),
          ShopItemEntry(itemId: 'field_medkit'),
          ShopItemEntry(itemId: 'velvet_bookmark'),
          ShopItemEntry(itemId: 'brass_monocle'),
          ShopItemEntry(itemId: 'guild_emblem'),
        ],
      ),
    );
  }

  void _registerCommands(EngineRegistry reg) {
    // [001] 深入交谈：复用 CompanionGreeting + CheckNode switch 分支
    reg.registerCommand(
      EraCommand(
        id: 1,
        name: '深入交谈',
        category: '交流',
        description: '与当前目标交流见闻，进行一次交涉检定以加深羁绊。',
        priority: 120,
        available: (ctx) => ctx.target != null && ctx.base('气力') >= 80,
        body: (ctx) => Sequence([
          Mutate((tx) => tx.sp(-80)),
          Narrate('${ctx.master.name} 在 ${ctx.locationName} 找了个安静的角落，与 ${ctx.target!.name} 聊起星港近况。'),
          const CompanionGreeting(),
          CheckNode(
            request: const CheckRequest(
              label: '交流共鸣',
              abilityKey: '交涉',
              difficulty: 14,
              talentBonuses: <String, int>{'冷静': 2},
            ),
            builder: (c, res) => switch (res.outcome) {
              CheckOutcome.criticalSuccess => Sequence([
                Mutate((tx) => tx..favor(40)..exp('委托经验', 15)),
                Narrate('${c.target!.name} 兴致高昂地分享了许多鲜为人知的往事！', color: EngineColor.amber, bold: true),
                const DeltaSummary(['好感度 +40', '委托经验 +15'], color: EngineColor.rose),
              ]),
              CheckOutcome.success => Sequence([
                Mutate((tx) => tx..favor(28)..exp('委托经验', 10)),
                Narrate('话题恰到好处地契合了 ${c.target!.name} 的兴趣，交谈气氛十分融洽。', color: EngineColor.rose),
                const DeltaSummary(['好感度 +28', '委托经验 +10'], color: EngineColor.rose),
              ]),
              _ => Sequence([
                Mutate((tx) => tx.favor(10)),
                Narrate('虽然中途略有冷场，但 ${c.target!.name} 还是认真听完了你的讲述。', color: EngineColor.muted),
                const DeltaSummary(['好感度 +10'], color: EngineColor.muted),
              ]),
            },
          ),
          Mutate((tx) => tx.advanceTime(1)),
        ]),
      ),
    );

    // [002] 整理委托档案
    reg.registerCommand(
      EraCommand(
        id: 2,
        name: '整理委托档案',
        category: '日常',
        description: '在海风事务所或广场整理卷宗，稳定获取酬金与经验。',
        priority: 110,
        locationIds: const <String>['guild_hall', 'harbor_square'],
        available: (ctx) => ctx.base('体力') >= 180,
        body: (ctx) => Sequence([
          Mutate((tx) => tx..hp(-180)..sp(-100)..money(160)..exp('委托经验', 15)),
          Narrate('${ctx.master.name} 有条不紊地核对了当周的航运委托清单。'),
          const DeltaSummary(['资金 +\$160', '委托经验 +15', '体力 -180', '气力 -100'], color: EngineColor.amber),
          Mutate((tx) => tx.advanceTime(1)),
        ]),
      ),
    );

    // [003] 港畔小憩
    reg.registerCommand(
      EraCommand(
        id: 3,
        name: '港畔小憩',
        category: '日常',
        description: '暂停手头工作，吹着海风恢复大量体力与气力。',
        priority: 105,
        body: (ctx) => Sequence([
          Mutate((tx) => tx..hp(420)..sp(380)),
          Narrate(
            switch (ctx.timeSlot) {
              0 => '清晨带着咸味的海风扑面而来，${ctx.master.name} 很快恢复了精力。',
              2 => '金红色的落日洒满堤岸，${ctx.master.name} 静静听着潮声舒缓疲劳。',
              3 => '星光倒映在安静的港湾里，${ctx.master.name} 小睡了片刻。',
              _ => '${ctx.master.name} 在海风中闭目养神，紧绷的神经渐渐舒缓下来。',
            },
            color: EngineColor.sky,
          ),
          const DeltaSummary(['体力 +420', '气力 +380']),
          Mutate((tx) => tx.advanceTime(1)),
        ]),
      ),
    );

    // [004] 勘察星穹遗迹
    reg.registerCommand(
      EraCommand(
        id: 4,
        name: '勘察星穹遗迹',
        category: '探索',
        description: '在旧观星台搜寻古历铭文，通过洞察检定有机会发现古代星盘碎片。',
        priority: 115,
        locationIds: const <String>['observatory'],
        available: (ctx) => ctx.base('体力') >= 150,
        body: (_) => Sequence([
          Mutate((tx) => tx..hp(-150)..sp(-120)),
          CheckNode(
            request: const CheckRequest(
              label: '遗迹洞察',
              abilityKey: '洞察',
              difficulty: 15,
              talentBonuses: <String, int>{'敏锐': 2},
            ),
            builder: (c, res) => switch (res.outcome) {
              CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
                Mutate((tx) => tx..exp('探索经验', 25)..money(120)),
                if (!c.hasItem('astrolabe_shard') && c.flag<bool>('astrolabe_decoded') != true)
                  Sequence([
                    Mutate((tx) => tx.give('astrolabe_shard')),
                    const Narrate(
                      '你在坍塌的石柱缝隙中拂去灰尘，发现了一枚镌刻着星轨坐标的金属碎片！',
                      color: EngineColor.amber,
                      bold: true,
                    ),
                  ])
                else
                  const Narrate('你记录下了一组新的星象刻痕，将其拓本出售给了学院（+\$120）。', color: EngineColor.emerald),
              ]),
              _ => Sequence([
                Mutate((tx) => tx.exp('探索经验', 8)),
                const Narrate('海雾遮蔽了穹顶刻痕，你只勉强记录了外围结构（探索经验 +8）。', color: EngineColor.muted),
              ]),
            },
          ),
          Mutate((tx) => tx.advanceTime(1)),
        ]),
      ),
    );

    // [005] 解读星盘残片（触发分支剧情图）
    reg.registerCommand(
      EraCommand(
        id: 5,
        name: '解读星盘残片',
        category: '剧情',
        description: '带着古代星盘碎片，邀请艾莉亚共同解读。',
        priority: 130,
        available: (ctx) =>
            ctx.hasItem('astrolabe_shard') &&
            ctx.targetIs('aria') &&
            ctx.flag<bool>('astrolabe_decoded') != true,
        body: (_) => const RunStory('aria_archive_talk'),
      ),
    );

    // [006] 查看星港情报板（推入自定义声明式 EraScene）
    reg.registerCommand(
      EraCommand(
        id: 6,
        name: '星港情报板',
        category: '探索',
        description: '翻看广场公告栏上的航运动态与传闻（自定义声明式场景示范）。',
        priority: 106,
        locationIds: const <String>['harbor_square', 'guild_hall'],
        body: (_) => PushScene(HarborBoardScene()),
      ),
    );

    // [101] 承接特殊委托（纯声明式 Menu + CheckNode + switch 表达式）
    reg.registerCommand(
      EraCommand(
        id: 101,
        name: '承接特殊委托',
        category: '委托',
        description: '在海风事务所与雇主面谈，根据策略选择进行检定并赢取高额报酬。',
        priority: 118,
        locationIds: const <String>['guild_hall'],
        available: (ctx) => ctx.base('体力') >= 220 && ctx.base('气力') >= 150,
        body: (_) => Sequence([
          const Narrate('事务所柜台前，一位身着深蓝大衣的商船船长正焦急地寻找可靠的调查员。'),
          const Say('商船船长', '我的一箱精密航海仪器在卸货时不知所踪，你打算怎么接手？', color: EngineColor.amber),
          const SpacerLine(),
          Menu(
            title: '选择调查方案：',
            options: <MenuOption>[
              MenuOption(
                label: '直接询问码头搬运工（交涉检定 DC 14，高额报酬）',
                next: _commissionPlanNode(abilityKey: '交涉', label: '码头交涉取证', talent: '冷静', expReward: 25),
              ),
              MenuOption(
                label: '仔细勘察货舱残留痕迹（洞察检定 DC 14，额外经验）',
                next: _commissionPlanNode(abilityKey: '洞察', label: '货舱痕迹追踪', talent: '敏锐', expReward: 35),
              ),
              const MenuOption(
                label: '婉拒这单紧急委托（不消耗体力与时间）',
                color: EngineColor.muted,
                next: Narrate('你礼貌地表示目前日程已满，船长点头致意后转向其他调查员。', color: EngineColor.muted),
              ),
            ],
          ),
        ]),
      ),
    );

    // [102] 协同体能特训（Menu + NodeBuilder 实时判定经验升级）
    reg.registerCommand(
      EraCommand(
        id: 102,
        name: '协同专项特训',
        category: '成长',
        description: '消耗体力进行专项训练，累积足够经验后直接提升能力等级。',
        priority: 108,
        locationIds: const <String>['harbor_square', 'observatory'],
        available: (ctx) => ctx.base('体力') >= 250,
        body: (_) => Menu(
          title: '选择本次特训科目：',
          options: <MenuOption>[
            MenuOption(label: '体术耐力训练（提升 体术 经验）', next: _trainingPlanNode('体术')),
            MenuOption(label: '辩论与礼仪演练（提升 交涉 经验）', next: _trainingPlanNode('交涉')),
            MenuOption(label: '星图与速记训练（提升 洞察 经验）', next: _trainingPlanNode('洞察')),
          ],
        ),
      ),
    );
  }

  /// 抽离成纯函数返回 EraNode 子树——就像 Flutter 抽离 helper Widget 方法一样自然！
  EraNode _commissionPlanNode({
    required String abilityKey,
    required String label,
    required String talent,
    required int expReward,
  }) {
    return Sequence([
      Mutate((tx) => tx..hp(-220)..sp(-150)),
      CheckNode(
        request: CheckRequest(
          label: label,
          abilityKey: abilityKey,
          difficulty: 14,
          talentBonuses: <String, int>{talent: 2},
        ),
        builder: (ctx, res) => switch (res.outcome) {
          CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
            Mutate((tx) {
              final reward = res.outcome == CheckOutcome.criticalSuccess ? 420 : 280;
              tx
                ..money(reward)
                ..exp('委托经验', expReward);
              if (ctx.target != null) tx.favor(12);
            }),
            Narrate(
              '调查大获成功！你迅速追回了遗失的仪器箱，船长当场支付了 \$${res.outcome == CheckOutcome.criticalSuccess ? 420 : 280} 酬金。',
              color: EngineColor.emerald,
              bold: true,
            ),
            if (ctx.target != null)
              Narrate('同行同伴 ${ctx.target!.name} 对你的专业表现颇为赞赏（好感度 +12）。', color: EngineColor.rose),
          ]),
          _ => Sequence([
            Mutate((tx) => tx..money(80)..exp('委托经验', 12)),
            const Narrate('线索在半途中断，最终只收回了部分线索资料，船长支付了 \$80 车马费。', color: EngineColor.muted),
          ]),
        },
      ),
      Mutate((tx) => tx.advanceTime(2)),
    ]);
  }

  EraNode _trainingPlanNode(String abilityKey) {
    final expKey = '$abilityKey训练';
    return Sequence([
      Mutate((tx) => tx..hp(-250)..sp(-100)..exp(expKey, 35)),
      NodeBuilder((ctx) {
        final currentExp = ctx.exp(expKey);
        final needed = (ctx.abl(abilityKey) + 1) * 30;
        final leveledUp = currentExp >= needed;
        return Sequence([
          Narrate(
            '${ctx.master.name} 完成了高强度的【$abilityKey】专项训练（$expKey +35，当前 $currentExp）。',
            color: EngineColor.sky,
          ),
          if (leveledUp) ...[
            Mutate((tx) {
              tx.abl(abilityKey, 1);
              tx.run((s) => s.master.experiences[expKey] = currentExp - needed);
            }),
            NodeBuilder(
              (after) => Notice(
                '突破瓶颈！${after.master.name} 的【$abilityKey】等级提升至 Lv.${after.abl(abilityKey)}！',
                title: '能力晋升',
                tone: CalloutTone.success,
              ),
            ),
          ],
          if (ctx.targetIs('kael') && abilityKey == '体术') ...[
            Mutate((tx) => tx.favor(20)),
            const Narrate('凯尔兴致勃勃地陪你对练了一场（凯尔好感度 +20）。', color: EngineColor.rose),
          ],
        ]);
      }),
      Mutate((tx) => tx.advanceTime(1)),
    ]);
  }

  void _registerStoriesAndEvents(EngineRegistry reg) {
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
            Mutate((tx) => tx
              ..flag('astrolabe_decoded', true)
              ..money(450)
              ..favor(60, actor: 'aria')
              ..abl('洞察', 1)),
            const DeltaSummary(['资金 +\$450', '艾莉亚好感度 +60', '洞察 Lv.+1']),
          ]),
          'decoded_partial': (_) => Sequence([
            const Say('艾莉亚', '虽然还有两段刻度暂时模糊，但已经足够写出一份珍贵的初步报告了。谢谢你愿意信任我。'),
            Mutate((tx) => tx
              ..flag('astrolabe_decoded', true)
              ..money(220)
              ..favor(35, actor: 'aria')),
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
                    Mutate((tx) => tx
                      ..favor(40, actor: 'aria')
                      ..cflag('trusted_partner', true, actor: 'aria')),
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
        when: (ctx) => ctx.base('好感度', actor: 'aria') >= 100,
        body: (_) => const RunStory('aria_bond_event'),
      ),
    );
  }

  void _registerLifecycleHooks(EraEngine engine) {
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
      (ctx, _) => ctx.base('体力') <= 200
          ? Narrate(
              '提示：当前体力偏低（${ctx.base('体力')}/${ctx.master.getBase('体力').max}），建议执行「港畔小憩」或使用背包补给品。',
              color: EngineColor.amber,
            )
          : const EmptyNode(),
    );
  }
}
