import '../../core/era_core.dart';
import 'state_extensions.dart';

void registerStarterItems(EngineRegistry reg) {
  reg.registerItem(
    ItemDefinition(
      id: 'herbal_tea',
      name: '温热草药茶',
      description: '驱散疲惫的营地热茶，恢复 200 体力与 150 气力。',
      type: ItemType.consumable,
      price: 40,
      onUse: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(200)
          ..sp(150)),
        const Narrate('清香的草药茶下肚，体力 +200，气力 +150。', color: EngineColor.emerald),
      ]),
    ),
  );
  reg.registerItem(
    const ItemDefinition(
      id: 'rune_coin',
      name: '古旧符文币',
      description: '在石门遗迹附近拾获的纪念币。',
      type: ItemType.keyItem,
      price: 0,
    ),
  );
}
