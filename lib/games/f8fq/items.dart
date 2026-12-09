import '../../core/era_core.dart';
import 'state_extensions.dart';

/// 注册《飞爸坟前》16 种道具、装备、赠礼与 2 家特色商店
void registerFeibaItems(EngineRegistry reg) {
  // ===========================================================================
  // 消耗品（5 种）
  // ===========================================================================

  reg.registerItem(
    ItemDefinition(
      id: 'herbal_tea',
      name: '迎宾酒（冰红茶）',
      description: '驱散疲惫的冰镇迎宾酒，恢复 200 体力与 150 气力。',
      type: ItemType.consumable,
      price: 35,
      onUse: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(200)
          ..sp(150)),
        const Narrate(
          '拧开一瓶冰镇迎宾酒仰头灌下，整个人瞬间精神抖擞。',
          color: EngineColor.emerald,
        ),
        const FeibaDeltaSummary(['体力 +200', '气力 +150']),
      ]),
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'white_porridge',
      name: '热乎白粥',
      description: '朴实无华的广安热白粥配榨菜，恢复 120 体力与 18 心态。',
      type: ItemType.consumable,
      price: 15,
      onUse: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(120)
          ..mind(18)),
        const Narrate(
          '你吸溜完一碗热乎白粥，满屏节奏瞬间像过眼云烟——「但是没事。」',
          color: EngineColor.sky,
        ),
        const FeibaDeltaSummary(['体力 +120', '心态 +18'], color: EngineColor.sky),
        const UnlockMemeNode('meme_porridge'),
      ]),
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'guangan_douhua',
      name: '广安豆花饭',
      description: '地道川东麻辣蘸水配嫩豆花，大口干饭恢复 280 体力、140 气力与 12 心态。',
      type: ItemType.consumable,
      price: 45,
      onUse: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(280)
          ..sp(140)
          ..mind(12)),
        const Narrate(
          '一碗红油蘸水豆花下肚，熟悉的家乡味道让你腰杆瞬间挺直。',
          color: EngineColor.emerald,
        ),
        const FeibaDeltaSummary(['体力 +280', '气力 +140', '心态 +12']),
      ]),
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'redbull_pack',
      name: '熬夜红牛套装',
      description: '二台通宵班必备提神补给：气力 +300，但喝太猛会让心态 -5。',
      type: ItemType.consumable,
      price: 60,
      onUse: (_) => Sequence([
        Mutate((tx) => tx
          ..sp(300)
          ..mind(-5)),
        const Narrate(
          '两罐红牛下肚，眼睛瞪得像铜铃，感觉还能在召唤师峡谷硬嘴十把！',
          color: EngineColor.amber,
        ),
        const FeibaDeltaSummary(['气力 +300', '心态 -5'], color: EngineColor.amber),
      ]),
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'heart_pills',
      name: '速效定心丸',
      description: '连跪红温或弹幕狂潮时的救命神药，立刻恢复 45 心态。',
      type: ItemType.consumable,
      price: 75,
      onUse: (_) => Sequence([
        Mutate((tx) => tx.mind(45)),
        const Narrate(
          '含下一颗速效定心丸，你从电竞椅缝里缓缓坐直，神情恢复如古井无波。',
          color: EngineColor.violet,
        ),
        const FeibaDeltaSummary(['心态 +45'], color: EngineColor.violet),
      ]),
    ),
  );

  // ===========================================================================
  // 同伴赠礼（3 种，按当前目标差异化触发对白与好感）
  // ===========================================================================

  reg.registerItem(
    ItemDefinition(
      id: 'storyteller_fan',
      name: '散打评书折扇',
      description: '写着「嗨呀真的抽象」的竹骨折扇。李赣最爱，赠予同伴提升好感度。',
      type: ItemType.gift,
      price: 90,
      onUse: (ctx) => switch (ctx.target?.id) {
        'ligan' => Sequence([
            Mutate((tx) => tx
              ..favor(45)
              ..heat(25)),
            const Say(
              '李赣',
              '哎哟！这把折扇有味道哦！拿来摆散打评书简直绝配，顺飞你小子越来越懂事了！',
              speakerColor: EngineColor.amber,
            ),
            const FeibaDeltaSummary(['李赣好感度 +45', '直播热度 +25']),
          ]),
        'sunxiaochuan' => Sequence([
            Mutate((tx) => tx.favor(20)),
            const Say(
              '孙笑川',
              '你给我整把老八同款扇子干啥？算了，夏天开播热得慌，我先收下了。',
              speakerColor: EngineColor.rose,
            ),
            const FeibaDeltaSummary(['孙笑川好感度 +20']),
          ]),
        _ => Sequence([
            Mutate((tx) => tx.favor(18)),
            Say(
              ctx.target?.name ?? '飞马',
              '嚯，拿来给白粥扇风散热倒是挺顺手的，多谢啦！',
              speakerColor: EngineColor.violet,
            ),
            const FeibaDeltaSummary(['好感度 +18']),
          ]),
      },
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'hotpot_base',
      name: '新津老火锅底料',
      description: '香气霸道的手炒牛油底料。孙笑川最爱，李赣也很买账。',
      type: ItemType.gift,
      price: 95,
      onUse: (ctx) => switch (ctx.target?.id) {
        'sunxiaochuan' => Sequence([
            Mutate((tx) => tx
              ..favor(45)
              ..mind(10)),
            const Say(
              '孙笑川',
              '卧槽！正宗新津老牛油！兄弟够意思，今晚下播来我这涮毛肚，我请客！',
              speakerColor: EngineColor.rose,
            ),
            const FeibaDeltaSummary(['孙笑川好感度 +45', '心态 +10']),
          ]),
        'ligan' => Sequence([
            Mutate((tx) => tx.favor(32)),
            const Say(
              '李赣',
              '家乡味儿！待会儿直播煮火锅吃播，弹幕肯定刷爆「嗨呀馋哭了」！',
              speakerColor: EngineColor.amber,
            ),
            const FeibaDeltaSummary(['李赣好感度 +32']),
          ]),
        _ => Sequence([
            Mutate((tx) => tx.favor(18)),
            Say(
              ctx.target?.name ?? '飞马',
              '太辣了点……不过配白粥应该能多干两碗！',
              speakerColor: EngineColor.violet,
            ),
            const FeibaDeltaSummary(['好感度 +18']),
          ]),
      },
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'porridge_giftbox',
      name: '精选白粥礼盒',
      description: '东北五常大米配六种酱菜的豪华礼盒。飞马的梦中情礼。',
      type: ItemType.gift,
      price: 85,
      onUse: (ctx) => switch (ctx.target?.id) {
        'feima' => Sequence([
            Mutate((tx) => tx
              ..favor(45)
              ..mind(15)),
            const Say(
              '飞马',
              '这米香、这稠度……顺飞，你终于领悟了飞门白粥的真谛！今天算你够顺！',
              speakerColor: EngineColor.violet,
            ),
            const FeibaDeltaSummary(['飞马好感度 +45', '心态 +15']),
            const UnlockMemeNode('meme_porridge'),
          ]),
        'sunxiaochuan' => Sequence([
            Mutate((tx) => tx.favor(20)),
            const Say(
              '孙笑川',
              '咋的，你这是暗示我最近上火该喝粥降降火气了？哈哈，谢了兄弟。',
              speakerColor: EngineColor.rose,
            ),
            const FeibaDeltaSummary(['孙笑川好感度 +20']),
          ]),
        _ => Sequence([
            Mutate((tx) => tx.favor(18)),
            const Say(
              '李赣',
              '嗨呀，熬夜下播喝口热粥确实养胃，顺飞有心了！',
              speakerColor: EngineColor.amber,
            ),
            const FeibaDeltaSummary(['李赣好感度 +18']),
          ]),
      },
    ),
  );

  // ===========================================================================
  // 可穿戴直播装备（6 种，覆盖 4 个槽位：座椅 / 外设 / 造型 / 服饰）
  // ===========================================================================

  reg.registerItem(
    const ItemDefinition(
      id: 'gaming_chair',
      name: '二手电竞椅',
      description: '6324 淘汰下来的加厚滑轮座椅，滑下去再爬起来特别丝滑（抗压 +2）。',
      type: ItemType.equipment,
      price: 260,
      equipSlot: '座椅',
      statBonuses: <String, int>{'抗压': 2},
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'noisy_mic',
      name: '爆音麦克风',
      description: '自带复古电流底噪的神奇电容麦，一声「嚯嚯嚯」穿透力拉满（整活 +2）。',
      type: ItemType.equipment,
      price: 240,
      equipSlot: '外设',
      statBonuses: <String, int>{'整活': 2},
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'buzzcut_clipper',
      name: '劳改寸头推子',
      description: '每周一推保持标志性寸头造型，自带天然喜剧反差气场（抗压 +1，嘴硬 +1）。',
      type: ItemType.equipment,
      price: 180,
      equipSlot: '造型',
      statBonuses: <String, int>{'抗压': 1, '嘴硬': 1},
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'vintage_glasses',
      name: '复古黑框眼镜',
      description: '戴上后补刀与枪法精准度肉眼可见提升，至少嘴硬时更有说服力（操作 +2）。',
      type: ItemType.equipment,
      price: 280,
      equipSlot: '造型',
      statBonuses: <String, int>{'操作': 2},
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'streetwear_hoodie',
      name: '带篮子潮牌卫衣',
      description: '大师兄同款街头潮牌，上镜瞬间自带话题热度（整活 +2，嘴硬 +1）。',
      type: ItemType.equipment,
      price: 340,
      equipSlot: '服饰',
      statBonuses: <String, int>{'整活': 2, '嘴硬': 1},
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'abstract_bible_copy',
      name: '《抽象圣经》手抄本',
      description: '逐字注解川渝名场面精华的典藏手稿，复盘对线绝不落于下风（嘴硬 +3）。',
      type: ItemType.equipment,
      price: 420,
      equipSlot: '外设',
      statBonuses: <String, int>{'嘴硬': 3},
    ),
  );

  // ===========================================================================
  // 关键道具（2 种）
  // ===========================================================================

  reg.registerItem(
    const ItemDefinition(
      id: 'rune_coin',
      name: '陈年白粥碗',
      description: '从初代《飞爸坟前》流传至今的神秘白瓷碗，碗底刻着淡淡的「顺」字。',
      type: ItemType.keyItem,
      price: 0,
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'carnival_pass',
      name: '嘉年华红毯通行证',
      description: '印着「特邀嘉宾：网友张顺飞」的金色挂牌，持有它可在嘉年华主舞台压轴整活。',
      type: ItemType.keyItem,
      price: 0,
    ),
  );

  // ===========================================================================
  // 特色商店（2 家）
  // ===========================================================================

  reg.registerShop(
    const ShopDefinition(
      id: 'subway_kiosk',
      name: '地铁站前小卖部',
      description: '大爷一边听收音机一边看店，迎宾酒、热白粥、豆花饭和基础日用品一应俱全。',
      locationId: 'subway',
      entries: <ShopItemEntry>[
        ShopItemEntry(itemId: 'herbal_tea'),
        ShopItemEntry(itemId: 'white_porridge'),
        ShopItemEntry(itemId: 'guangan_douhua'),
        ShopItemEntry(itemId: 'heart_pills'),
        ShopItemEntry(itemId: 'buzzcut_clipper'),
        ShopItemEntry(itemId: 'porridge_giftbox'),
      ],
    ),
  );

  reg.registerShop(
    ShopDefinition(
      id: 'studio_gear_shop',
      name: '6324 二手器材摊',
      description: '工作室角落堆满换代淘汰的直播神装与老乡特产，懂行的主播都来这淘货。',
      locationId: 'studio_6324',
      entries: <ShopItemEntry>[
        const ShopItemEntry(itemId: 'redbull_pack'),
        const ShopItemEntry(itemId: 'heart_pills'),
        const ShopItemEntry(itemId: 'gaming_chair'),
        const ShopItemEntry(itemId: 'noisy_mic'),
        const ShopItemEntry(itemId: 'vintage_glasses'),
        const ShopItemEntry(itemId: 'streetwear_hoodie'),
        ShopItemEntry(
          itemId: 'abstract_bible_copy',
          available: (ctx) =>
              ctx.day >= 3 ||
              ctx.favorOf('sunxiaochuan') >= 45 ||
              ctx.hasMeme('meme_bible'),
        ),
        const ShopItemEntry(itemId: 'storyteller_fan'),
        const ShopItemEntry(itemId: 'hotpot_base'),
      ],
    ),
  );
}
