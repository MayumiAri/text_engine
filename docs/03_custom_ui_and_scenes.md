# 第三章：进度条自由度、自定义场景接管与 `GameUiConfig`

引擎内核不预设任何游戏类型——无论是传统养成、科幻生存、跑团调查还是纯文字推理 AVG，都可以通过 **`GameUiConfig`** 与 **可组合 HUD 积木** 完全掌控界面元素与主场景排版。

---

## 1. 渐进式自由度：三档定制方式

你可以按游戏复杂程度选择最省心的一档：

1. **零配置开箱即用**：不配 `uiConfig` 时，默认 `MainHubScene` 自动遍历主角与当前目标已注册的全部 `bases` 并渲染进度条，零样板代码。
2. **轻量配置（`GameUiConfig`）**：配置货币符号/单位、隐藏不需要的子系统（如关闭商店/背包）、定制进度条配色与动态显隐条件、或在默认主场景的头/状态/尾插槽中注入内容。
3. **完全接管（`mainSceneFactory` / `titleSceneFactory`）**：用你自己的 `EraScene` 整页接管主场景或标题画面，在 `build(ctx)` 中自由拼装内核提供的基础积木，想放几条 Bar、放在哪里、什么时候隐藏、甚至完全不放 Bar，全由你决定。

---

## 2. `GameUiConfig` 完整配置项

在 `EraModule.onRegister(EraEngine engine)` 中赋值给 `engine.registry.uiConfig`：

```dart
reg.uiConfig = GameUiConfig(
  // 1. 货币格式（顶栏、主场景、商店、侧边栏、存档列表全部自动同步）
  showCurrency: true,         // 纯文字推理游戏可直接设为 false 彻底隐藏货币
  currencyLabel: '信用点',     // 默认 '资金'
  currencySymbol: '',         // 默认 '$'
  currencySuffix: ' Cr',      // 最终显示为 "480 Cr"

  // 2. 内置子系统开关
  enableTravel: true,         // [901] 移动地点
  enableShop: false,          // [902] 商店（设为 false 彻底隐藏）
  enableInventory: false,     // [903] 背包与装备（同时自动隐藏侧边栏「背包」页签！）
  enableCharacterSheet: true, // [904] 角色档案
  enableSave: true,           // [905] 存档管理与顶栏存档按钮

  // 3. 进度条语义配色与全局动态显隐（主场景、角色档案与侧边栏同步遵守，防剧透）
  baseColors: const <String, EngineColor>{
    '氧气': EngineColor.sky,
    '电量': EngineColor.amber,
    '腐化度': EngineColor.crimson,
  },
  baseVisibleWhen: (ctx, actor, key) {
    // 秘密属性条：在触发特定旗标前，主场景与右侧抽屉里都会彻底隐藏
    if (key == '腐化度') {
      return ctx.flag<bool>('corruption_revealed') == true;
    }
    return true;
  },

  // 4. 默认主场景轻量扩展插槽（不替换整页时生效）
  hubHeaderBuilder: (ctx) => const OxygenAlert(),
  hubStatusBuilder: (ctx) => const Sequence([
    BaseMeter('氧气'),
    BaseMeter('电量'),
    BaseMeter('腐化度'),
  ]),
  hubFooterBuilder: (ctx) => const Narrate('提示：按右缘左滑可随时查看详细状态。', color: EngineColor.muted),
);
```

---

## 3. 用自定义 `EraScene` 完整接管主场景（推荐深度定制）

当你想彻底掌控主场景的结构（例如把某些 Bar 隐藏、插入实时计算的进度条、调整行动区与状态区顺序，或加入自定义按钮），只需继承 `EraScene` 并自由组合内核提供的 4 个基础积木：

- `BaseMeter('属性键', actor: ..., color: ..., visibleWhen: ...)`：单条基础属性条，不存在或条件为 `false` 时自动隐藏。
- `CharacterBars(character, includeKeys: ..., excludeKeys: ...)`：批量渲染指定角色的可见属性条。
- `CommandButtonGroup(title: ..., category: ...)`：自动渲染当前地点与条件下可用的 `EraCommand` 按钮。
- `SystemNavBar(extraButtons: [...])`：自动渲染已启用的内置子系统按钮，并支持追加你的专属系统入口。

### 完整示范：科幻生存游戏自定义主场景

```dart
class StationMainScene extends EraScene {
  @override
  String get id => 'main_hub';

  @override
  String get title => '前哨站控制台';

  @override
  bool get clearBeforeRender => false;

  @override
  EraNode build(EraContext ctx) {
    final missionSteps = ctx.flag<int>('repaired_modules') ?? 0;

    return Sequence([
      RuleLine(title: '第 ${ctx.day} 天 · ${ctx.timeSlotName} · ${ctx.locationName}'),
      if (ctx.locationDescription.isNotEmpty)
        Narrate(ctx.locationDescription, color: EngineColor.muted),

      // 1. 自由决定展示哪些基础属性条，并支持按条件隐藏
      const BaseMeter('氧气', color: EngineColor.sky),
      const BaseMeter('电量', color: EngineColor.amber),
      BaseMeter(
        '辐射值',
        color: EngineColor.crimson,
        visibleWhen: (c) => c.base('辐射值') > 0, // 为 0 时完全隐藏
      ),

      // 2. 任意纯计算公式进度条（无需绑定角色 bases）
      Meter(
        label: '修复进度',
        current: missionSteps,
        max: 5,
        filledColor: EngineColor.accent,
      ),

      const RuleLine(),

      // 3. 一行复用全部指令过滤与快捷栏生成逻辑
      const CommandButtonGroup(title: '舱内可执行操作：'),
      const SpacerLine(),

      // 4. 一行复用内置子系统导航，并无缝追加专属页面按钮
      SystemNavBar(
        extraButtons: [
          ActionButton(
            commandId: 910,
            label: '[910] 船员日志',
            category: '系统',
            color: EngineColor.sky,
            onPressed: (_) => PushScene(CrewLogScene()),
          ),
        ],
      ),
    ]);
  }
}
```

然后在模组注册中挂载工厂即可（同样支持热重载即时切换！）：

```dart
reg.uiConfig = GameUiConfig(
  mainSceneFactory: StationMainScene.new,
  // 可选：连标题页也可以整页替换
  // titleSceneFactory: StationTitleScene.new,
);
```

---

## 下一章

继续阅读 [第四章：跨端持久化存档与热重载调试工作流](./04_saves_and_hot_reload.md)。
