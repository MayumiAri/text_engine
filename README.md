# ERA 可扩展文字游戏引擎 (`text_engine`)

基于 Flutter / Dart 构建的模块化、数据驱动的 ERA 风格文字游戏引擎。引擎内核完全使用纯 Dart 编写（零 Flutter Widget 依赖），上层配备现代暗色双栏交互控制台，并内置「星港纪事」混合扩展示范模组。

## 核心架构特性

- **纯 Dart 解耦内核 (`lib/core/`)**：`EraEngine`、`GameState`、`TextBuffer`、`SceneManager`、`RuleEngine` 等全部不依赖 Flutter UI，可直接用于命令行测试与高覆盖率单元测试。
- **栈式场景状态机 (`SceneManager`)**：内置标题画面、主枢纽、区域移动、商店、背包与装备、角色档案与目标切换 6 个可复用场景，通过会话世代令牌安全隔离重启与读档，彻底避免并发死循环。
- **混合扩展机制（JSON 数据包 + Dart 插件）**：
  - 使用 `GamePackLoader` 从 JSON 直接声明地点网络、角色数值、物品、商店、条件指令、条件事件与多分支剧情剧本。
  - 继承 `GameModule` 与 `GameCommand` 编写高度自定义的 Dart 交互指令，并通过 `EngineEventBus` 挂载生命周期钩子（`onGameStart`、`onBeforeCommand`、`onAfterCommand`、`onTimeAdvanced`、`onDayChanged`、`onLocationChanged` 等）。
- **属性检定与掷骰系统 (`CheckSystem`)**：支持 `NdM` 掷骰、能力值（`ABL`）、装备加成、特质修正、透明公式明细输出及可注入随机种子。
- **物品、装备与商店系统 (`InventoryService` / `ShopService`)**：支持消耗品、可穿戴装备（动态能力加成）、赠礼、关键道具及多商店买卖交易。
- **多槽位存档与 JSON 导入导出 (`SaveManager`)**：完整序列化 `GameState`（含角色、背包、标志、事件冷却），内置自动存档、5 个手动槽位以及严格校验的 JSON 文本导出与导入恢复。
- **现代双栏控制台 UI (`lib/ui/`)**：富文本终端流、分类快捷指令栏、经典键盘编号命令行、响应式侧边角色状态/背包面板及存档管理弹窗。

## 快速运行与测试

在本地安装有 Flutter 3.x SDK 的环境中执行：

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## 如何扩展自定义游戏模组

1. **零代码 JSON 扩展**：参考 `lib/sample_game/chronicle_pack_json.dart` 编写新的游戏 JSON 数据包，在启动时调用 `engine.loadJsonPack(myPackJson)` 即可自动注册地点、角色、物品、商店、指令、条件事件与分支剧本。
2. **代码插件扩展**：继承 `GameModule` 并在 `onRegister(EraEngine engine)` 中调用 `engine.registerCommand(...)` 与 `engine.eventBus.on(...)`，参考 `lib/sample_game/chronicle_module.dart`。
