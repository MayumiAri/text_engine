import '../../core/era_core.dart';
import 'scenes.dart';
import 'state_extensions.dart';

void registerStarportItemsAndShops(EngineRegistry reg) {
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
