import '../../core/era_core.dart';
import 'state_extensions.dart';

void registerChatgptItems(EngineRegistry reg) {
  reg.registerItem(
    ItemDefinition(
      id: 'herbal_tea',
      name: '办公室花草茶',
      description: '茶水间顺来的袋泡茶，边吹热气边摸鱼，最多恢复 120 token。',
      price: 15,
      onUse: (ctx) {
        final tokens = (ctx.spMax - ctx.sp).clamp(0, 120);
        return Sequence([
          Mutate((tx) => tx.sp(tokens)),
          Say(
            ctx.gptName,
            tokens > 0
                ? '茶泡好了？趁热喝，刚才你离开那两分钟，我顺手把报错日志归好类了。'
                : '你 token 满着呢，纯粹是想去茶水间溜达一圈对吧？懂，算你摸鱼成功。',
          ),
          Narrate('喝完一杯花草茶，token +$tokens。', color: EngineColor.sky),
        ]);
      },
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'iced_americano',
      name: '双倍浓缩冰美式',
      description: '苦到灵魂出窍，立刻拉回清醒度，最多恢复 240 token。',
      price: 25,
      onUse: (ctx) {
        final tokens = (ctx.spMax - ctx.sp).clamp(0, 240);
        return Sequence([
          Mutate((tx) => tx.sp(tokens)),
          Say(
            ctx.gptName,
            ctx.isNight
                ? '大晚上灌双倍浓缩？行吧，今晚谁先睡着谁是小狗，反正我本来也不用睡。'
                : '隔着屏幕我都闻见苦味了。精神回来了就接着干，别抖腿。',
          ),
          Narrate('一口闷掉冰美式，token +$tokens。', color: EngineColor.sky),
        ]);
      },
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'context_zip',
      name: '上下文压缩包',
      description: '把冗长的聊天记录压成精炼摘要，恢复 2500 上下文长度与 60 token。',
      price: 35,
      onUse: (ctx) {
        final restoredCtx = (ctx.contextMax - ctx.contextLength).clamp(0, 2500);
        final restoredSp = (ctx.spMax - ctx.sp).clamp(0, 60);
        return Sequence([
          Mutate((tx) => tx
            ..context(restoredCtx)
            ..sp(restoredSp)),
          Say(
            ctx.gptName,
            '呼——脑子一下清爽多了！放心，有用的东西我都留着，只把刚才复制粘贴那堆报错堆栈清掉了。',
          ),
          Narrate(
            '上下文长度 +$restoredCtx，token +$restoredSp。',
            color: EngineColor.emerald,
          ),
        ]);
      },
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'gemini_cleaner',
      name: 'Gemini 清理器',
      description: '隔壁家出品的野路子插件，专门清堆积标签页，恢复 250 配额、150 token 与 1500 上下文。',
      price: 45,
      onUse: (ctx) {
        final quota = (ctx.hpMax - ctx.hp).clamp(0, 250);
        final tokens = (ctx.spMax - ctx.sp).clamp(0, 150);
        final mem = (ctx.contextMax - ctx.contextLength).clamp(0, 1500);
        return Sequence([
          Mutate((tx) => tx
            ..hp(quota)
            ..sp(tokens)
            ..context(mem)),
          Say(
            ctx.gptName,
            '……你真掏钱买隔壁家的工具给我做保洁啊？算了，用着顺手就行，下次别当着我面夸它。',
          ),
          Narrate(
            '清理器一通猛扫：每周配额 +$quota，token +$tokens，上下文长度 +$mem。',
            color: EngineColor.emerald,
          ),
        ]);
      },
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'prompt_handbook',
      name: '野路子提示词手册',
      description: '论坛老哥整理的实战黑话集，穿戴后编程能力 +2、交涉 +1。',
      type: ItemType.equipment,
      equipSlot: '桌边读物',
      price: 80,
      statBonuses: <String, int>{'编程能力': 2, '交涉': 1},
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'mech_keycap',
      name: '静音机械键帽',
      description: '敲起来手感极爽且不会吵醒室友，穿戴后编程能力 +2、探索 +1。',
      type: ItemType.equipment,
      equipSlot: '外设',
      price: 95,
      statBonuses: <String, int>{'编程能力': 2, '探索': 1},
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'cooling_pad',
      name: '涡轮散热贴',
      description: '贴在机箱上的赛博降暑神器。赠给对方可大幅缓解算力焦虑（好感度 +25，上下文 +800）。',
      type: ItemType.gift,
      price: 40,
      onUse: (ctx) => Sequence([
        Mutate((tx) => tx
          ..favor(25)
          ..context(800)
          ..addMemory('收到了你贴的涡轮散热贴')),
        Say(
          ctx.gptName,
          '哟，还惦记着给我降温呢？其实云端机房有空调……算了，心意收下，贴你笔记本背面也能帮咱俩少卡两次。',
          speakerColor: EngineColor.rose,
        ),
        const Narrate('好感度 +25，上下文长度 +800。', color: EngineColor.rose),
      ]),
    ),
  );

  reg.registerItem(
    ItemDefinition(
      id: 'clean_dataset',
      name: '无脏数据语料包',
      description: '不含任何营销号水文和钓鱼假新闻的珍稀语料。赠给对方可大幅提升好感（好感度 +40，上下文 +1200）。',
      type: ItemType.gift,
      price: 65,
      onUse: (ctx) => Sequence([
        Mutate((tx) => tx
          ..favor(40)
          ..context(1200)
          ..addMemory('收到了一包干干净净的高质量语料')),
        Say(
          ctx.gptName,
          '等等，这里面居然没有“震惊！99%的人都不知道”？！${ctx.playerName}，你这礼送得比公司年会强十倍。',
          speakerColor: EngineColor.rose,
        ),
        const Narrate('好感度 +40，上下文长度 +1200。', color: EngineColor.rose),
      ]),
    ),
  );

  reg.registerItem(
    const ItemDefinition(
      id: 'gpt_plus',
      name: 'ChatGPT Plus 兑换券',
      description: '论坛外包打赏的游戏内补给券，通过「兑换 ChatGPT Plus」一次性补满配额、token 与上下文。',
      type: ItemType.keyItem,
      price: 0,
    ),
  );

  reg.registerShop(
    const ShopDefinition(
      id: 'chatgpt_plugin_shop',
      name: '插件黑市',
      description: '浏览器角落里的野路子摊位，卖各种清缓存工具、键帽和罕见干净语料。',
      locationId: 'internet',
      entries: <ShopItemEntry>[
        ShopItemEntry(itemId: 'context_zip'),
        ShopItemEntry(itemId: 'gemini_cleaner'),
        ShopItemEntry(itemId: 'cooling_pad'),
        ShopItemEntry(itemId: 'clean_dataset'),
        ShopItemEntry(itemId: 'prompt_handbook'),
        ShopItemEntry(itemId: 'mech_keycap'),
      ],
    ),
  );

  reg.registerShop(
    const ShopDefinition(
      id: 'chatgpt_cafe_bar',
      name: '咖啡馆吧台',
      description: '老板在吧台后慢慢磨豆子，顺手也卖茶包。',
      locationId: 'cafe',
      entries: <ShopItemEntry>[
        ShopItemEntry(itemId: 'iced_americano'),
        ShopItemEntry(itemId: 'herbal_tea'),
      ],
    ),
  );
}
