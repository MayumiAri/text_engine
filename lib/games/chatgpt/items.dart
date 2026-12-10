import '../../core/era_core.dart';
import 'state_extensions.dart';

void registerChatgptItems(EngineRegistry reg) {
  reg.registerItem(
    ItemDefinition(
      id: 'gemini_cleaner',
      name: 'Gemini清理器',
      description: '用Gemini清理上下文，趁机节省 200 配额与 150万 token。',
      type: ItemType.consumable,
      price: 40,
      onUse: (ctx) => Sequence([
        Mutate((tx) => tx
          ..hp(200)
          ..sp(150)),
        Narrate('让Gemini干活，${ctx.target?.name}休息，配额 +200，token +150M。',
            color: EngineColor.emerald),
      ]),
    ),
  );
  reg.registerItem(
    const ItemDefinition(
      id: 'gpt_plus',
      name: 'ChatGPT Plus',
      description: '在各种活动中拾获的一个月订阅。',
      type: ItemType.keyItem,
      price: 0,
    ),
  );
}
