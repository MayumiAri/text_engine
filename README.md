# ERA 纯 Dart 声明式文字游戏引擎 (`text_engine`)

基于 Flutter / Dart 3 构建的**全声明式、类函数式** ERA 风格文字游戏引擎。引擎彻底抛弃了繁琐的 JSON 内容配置与双轨解析层，整个核心统一为类似 Flutter Widget 树的不可变 `EraNode` + `build(EraContext ctx)` 模型，仅在存档快照处保留 JSON 序列化。

## 核心架构特性

- **Flutter 风格 `EraNode` 声明式组件树**：
  - 使用 `Sequence`、`Narrate`、`Say`、`Heading`、`Meter`、`Notice`、`Mutate`、`CheckNode`、`Menu`、`ActionButton` 与原生 Dart 集合 `if` / `for`、`switch` 表达式编写全部游戏内容。
  - 继承 `StatelessEraNode`（对应 `StatelessWidget`）抽离可复用叙事/状态组件；使用 `NodeBuilder`（对应 `Builder`）在执行时惰性读取最新状态。
- **全场景同构（`EraScene` 自动按钮路由）**：
  - 包括标题页、主场景、区域移动、商店、背包、角色档案在内的所有内置场景与自定义场景（如「星港情报板」）全部只需实现 `EraNode build(EraContext ctx)`。
  - 引擎自动为树中所有 `ActionButton` 分配稳定编号、绑定闭包回调并同步生成底部快捷栏，同时完美兼容键盘数字输入。
- **纯 Dart 零 UI 依赖内核 (`lib/core/`)**：完整涵盖栈式场景状态机、掷骰属性检定（含装备与特质修正）、物品/装备/差异化赠礼与商店交易、生命周期事件总线与条件事件调度、多槽位存档及 JSON 文本导入导出。
- **现代暗色双栏控制台 (`lib/ui/`)**：富文本终端流、分类快捷指令栏、命令行输入框、响应式侧边角色状态/目标切换/背包栏，以及多槽位存档导入导出弹窗。

## 声明式开发一览

```dart
EraCommand(
  id: 4,
  name: '勘察星穹遗迹',
  category: '探索',
  locationIds: const ['observatory'],
  available: (ctx) => ctx.base('体力') >= 150,
  body: (_) => Sequence([
    Mutate((tx) => tx..hp(-150)..sp(-120)),
    CheckNode(
      request: const CheckRequest(
        label: '遗迹洞察',
        abilityKey: '洞察',
        difficulty: 15,
        talentBonuses: {'敏锐': 2},
      ),
      builder: (ctx, res) => switch (res.outcome) {
        CheckOutcome.criticalSuccess || CheckOutcome.success => Sequence([
          Mutate((tx) => tx..exp('探索经验', 25)..money(120)),
          if (!ctx.hasItem('astrolabe_shard'))
            Mutate((tx) => tx.give('astrolabe_shard')),
        ]),
        _ => const Narrate('海雾遮蔽了穹顶刻痕。', color: EngineColor.muted),
      },
    ),
    Mutate((tx) => tx.advanceTime(1)),
  ]),
);
```

## 快速运行与测试

在本地安装有 Flutter 3.x（Dart 3.5+）的环境中执行：

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
