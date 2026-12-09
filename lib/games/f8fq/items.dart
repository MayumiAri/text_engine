import '../../core/era_core.dart';
import 'state_extensions.dart';

void registerFeibaItems(EngineRegistry reg) {
  reg.registerItem(
    ItemDefinition(
      id: 'herbal_tea',
      name: '迎宾酒',
      description: '驱散疲惫的冰红茶，恢复 200 体力与 150 气力。',
      type: ItemType.consumable,
      price: 40,
      onUse: (_) => Sequence([
        Mutate((tx) => tx
          ..hp(200)
          ..sp(150)),
        const Narrate(
          '清香的迎宾酒下肚，体力 +200，气力 +150。',
          color: EngineColor.emerald,
        ),
      ]),
    ),
  );
  reg.registerItem(
    const ItemDefinition(
      id: 'rune_coin',
      name: '白粥',
      description: '在飞门遗迹附近拾获的纪念品。',
      type: ItemType.keyItem,
      price: 0,
    ),
  );
}
