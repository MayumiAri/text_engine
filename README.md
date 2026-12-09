# ERA 纯 Dart 声明式文字游戏引擎 (`text_engine`)

基于 Flutter / Dart 3 构建的**全声明式、类函数式** ERA 风格文字游戏引擎。引擎面向“散装手写 Dart 代码、整体编译分发（单款独立游戏或游戏合集）”的开发工作流，抛弃繁琐的 JSON 内容脚本层，统一采用类似 Flutter Widget 树的不可变 `EraNode` + `build(EraContext ctx)` 模型，支持桌面端与移动端自适应游玩，以及跨平台本地持久化存档。

## 核心特性

- **零内核硬编码 + 高自由度定制（`GameUiConfig` + 可组合 HUD 积木）**：
  - 引擎内核不写死任何具体游戏的属性名或货币符号；各游戏通过自身的 `state_extensions.dart` 成对扩展状态读写（`ctx.hp`/`tx.hp`），并用 `Eval` 节点在 `Mutate` 后安全读取最新状态。
  - 内置 `BaseMeter`、`CharacterBars`、`CommandButtonGroup`、`SystemNavBar` 四个纯 Dart 基础积木；支持各游戏通过 `GameUiConfig` 自定义货币单位、开关内置子系统（移动/商店/背包/档案/存档）、动态隐藏/解锁属性进度条，或通过 `mainSceneFactory` / `titleSceneFactory` 整页接管主场景与标题画面。
- **桌面端全自动无损热重载与断点热重放**：
  - `installedGames` 采用顶层 getter，新增游戏或改标题/简介按 `r` 即生效；运行中按 `r` 自动同步角色/上限/商店/配置改动并重绘，配合仅 `kDebugMode` 可见的调试工具栏（`F5` 热刷新、`F6` 断点无损重放、直达测试、数值速调）。
- **桌面 & 移动双端自适应终端 UI**：
  - 桌面宽屏双栏工作台；移动窄屏（`< 640px`）自动切换为零溢出精简顶栏、支持右缘左滑手势的滑出状态抽屉、底部拇指优先交互区与自适应弹性进度条，全应用交互控件配备悬停手型指针。
- **真正跨端的数据持久化（`shared_preferences`）**：
  - 按 `gameId` 严格隔离的本地持久化存储与 JSON 导入/导出，覆盖 Windows / macOS / Linux / Android / iOS / Web。

## 创作者开发与分发手册（`docs/`）

- [第一章：快速上手与多文件模块化开发](docs/01_quick_start.md)
- [第二章：声明式 `EraNode` DSL 与成对状态读写扩展](docs/02_nodes_and_state.md)
- [第三章：进度条自由度、自定义场景接管与 `GameUiConfig`](docs/03_custom_ui_and_scenes.md)
- [第四章：跨端持久化存档与热重载调试工作流](docs/04_saves_and_hot_reload.md)
- [第五章：单游与合集多端打包分发指南](docs/05_packaging_and_distribution.md)

## 目录速览

- `lib/core/`：纯 Dart 零 UI 依赖内核（完整 DartDoc，支持 `dart doc` 生成 API 文档站）
- `lib/storage/`：基于 `shared_preferences` 的跨端持久化适配层
- `lib/games/`：独立多文件游戏模块（`starport_chronicle/`、`starter_template/`、`f8fq/`）与动态清单 `games.dart`
- `lib/ui/`：游戏库主页（`GameLibraryPage`）、热重载宿主（`GameSessionPage`）、调试工具栏与响应式终端外壳（`GameShell`）
- `docs/`：面向独立作者与打包分发者的 5 章完整使用手册

## 本地运行与测试

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d windows # 或 macos / linux / android / ios
```
