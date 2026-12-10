import '../../core/era_core.dart';
import 'state_extensions.dart';

void registerChatgptItems(EngineRegistry reg) {
  reg.registerItem(
    ItemDefinition(
      id: 'gemini_cleaner',
      name: 'Gemini 清理器',
      description: '把堆积的上下文打包处理，最多恢复 200 配额和 150 token。',
      price: 40,
      onUse: (ctx) {
        final quota = (ctx.hpMax - ctx.hp).clamp(0, 200);
        final tokens = (ctx.spMax - ctx.sp).clamp(0, 150);
        return Sequence([
          Mutate((tx) => tx
            ..hp(quota)
            ..sp(tokens)),
          Narrate('Gemini 清理完了旧标签页。配额 +$quota，token +$tokens。'),
        ]);
      },
    ),
  );
  reg.registerItem(
    ItemDefinition(
      id: 'herbal_tea',
      name: '办公室花草茶',
      description: '摸鱼时泡一杯，最多恢复 100 token。',
      price: 10,
      onUse: (ctx) {
        final tokens = (ctx.spMax - ctx.sp).clamp(0, 100);
        return Sequence([
          Mutate((tx) => tx.sp(tokens)),
          Say(ctx.gptName, '你去泡茶的那会儿，我把草稿存好了。'),
          Narrate('喝掉一杯花草茶，token +$tokens。'),
        ]);
      },
    ),
  );
  reg.registerItem(
    const ItemDefinition(
      id: 'gpt_plus',
      name: 'ChatGPT Plus',
      description: '论坛打赏的游戏内兑换券，通过「兑换 ChatGPT Plus」一次性补满配额和 token。',
      type: ItemType.keyItem,
      price: 0,
    ),
  );
  reg.registerShop(
    const ShopDefinition(
      id: 'chatgpt_plugin_shop',
      name: '插件小卖部',
      locationId: 'internet',
      entries: [ShopItemEntry(itemId: 'gemini_cleaner')],
    ),
  );
}
