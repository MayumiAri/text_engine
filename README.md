# ERA 纯 Dart 声明式文字游戏引擎 (`text_engine`)

基于 Flutter / Dart 3 构建的**全声明式、类函数式** ERA 风格文字游戏引擎。引擎面向“散装手写 Dart 代码、整体打包分发（单款游戏或游戏合集）”的开发工作流，彻底抛弃繁琐的 JSON 内容脚本层，统一采用类似 Flutter Widget 树的不可变 `EraNode` + `build(EraContext ctx)` 模型，仅在存档快照与导入导出处使用 JSON。

## 核心能力

- **内核去硬编码 + 游戏侧成对读写扩展（`extension`）**：
  - 引擎内核 `EraContext`（只读）与 `StateTx`（事务写入）只提供完全通用、严格对称的底层原语（`base`/`baseMax`/`setBase`、`abl`/`setAbl`、`exp`、`talent`、`flag`、`cflag` 等），不写死任何具体游戏的中文属性名。
  - 各游戏在自身目录下的 `state_extensions.dart` 中使用 Dart `extension` 成对声明快捷读写（如 `ctx.hp` / `tx.hp`、`ctx.sp` / `tx.sp`、`ctx.favor` / `tx.favor`），仅在该游戏目录内部导入，彻底避免多游戏合并导出时的命名冲突。
  - 提供惰性求值节点 `Eval((ctx) => switch (ctx.sp) { ... })`，确保在 `Mutate` 之后即时读取最新状态并进行 Dart 3 模式匹配分支。
- **Flutter 风格 `EraNode` 声明式树**：
  - 使用 `Sequence`、`Narrate`、`Say`、`Heading`、`Meter`、`Notice`、`Mutate`、`Eval`、`CheckNode`、`Menu`、`ActionButton` 与原生 Dart `if` / `for`、`switch` 表达式编写全部剧情与玩法。
  - 继承 `StatelessEraNode` 抽离可复用叙事组件；继承 `EraScene` 实现自定义页面，引擎自动为 `ActionButton` 分配编号、绑定闭包并生成底部快捷栏。
- **桌面端全自动无损热重载与断点热重放**：
  - **动态游戏清单**：`installedGames` 采用顶层 getter，新增游戏或修改卡片标题/简介/标签后按 `r` 即可在游戏库主页生效，无需 Hot Restart。
  - **帧后安全刷新 + 模板运行态同步**：`GameSessionPage.reassemble()` 在帧后安全阶段自动重装模组定义，将修改后的角色名字、称谓、上限、新增能力/特质与新增同伴、时段名称与动态商店货架即时同步至运行中的 `GameState` 与全部界面。
  - **断点无损热重放**：每次执行指令或剧情前自动记录内存断点；停在 `Menu`/`Pause` 中途按 `r`，或开启「自动重放」/ 按 `F6`，引擎会自动回滚至执行前状态并用最新代码立刻重跑最新文案。
- **移动端窄屏专属 UI + 桌面悬停交互体验**：
  - **移动端（`< 640px`）**：零溢出精简顶栏 + 支持右缘左滑手势的滑出状态抽屉（`StatusSidebar`）+ 屏幕底部拇指优先交互区（可折叠快捷动作栏、底部「状态 / 存档 / 发送」一键触达）+ 自适应弹性 `BarSpan` 数值进度条。
  - **全局悬停手型指针**：全应用所有标准按钮与自定义可点击区域（终端内联按钮、分类标签、分段页签、等待继续条）在鼠标悬停时自动切换为点击手型指针（禁用时退回默认指针）。
- **真正跨端的数据持久化（`shared_preferences`）**：
  - `lib/storage/prefs_save_storage.dart` 提供按 `gameId` 命名空间彻底隔离的 `SharedPreferencesSaveStorage`，覆盖 Windows / macOS / Linux / Android / iOS / Web。

## 散装开发：模块化多文件拆分规范

每款内置游戏均已按职责拆分为多文件目录，并通过单一入口文件汇入 `lib/games/games.dart`：

```text
lib/games/<your_game>/
  ├── state_extensions.dart   # 成对声明 EraContext / StateTx 扩展（仅目录内部引入）
  ├── world.dart              # 地点与角色模板注册
  ├── items.dart              # 物品与商店注册
  ├── commands.dart           # 声明式指令注册
  ├── events.dart / stories_and_events.dart  # 剧情、条件事件与生命周期钩子
  ├── scenes.dart             # （可选）自定义 StatelessEraNode 与 EraScene
  └── <your_game>.dart        # 统一入口文件：定义 GameEntry 与 EraModule
```

接入新游戏只需两步：

1. 直接复制 `lib/games/starter_template/` 目录并改名，按需修改各子文件与入口 `GameEntry`；
2. 在 `lib/games/games.dart` 中 `import` / `export` 该入口文件，并将其加入 `installedGames` getter 列表（保存后按 `r` 即可热重载生效）。

### 单款游戏独立分发模式

如果只想将某一款游戏单独打包发布（不显示游戏库主页），只需修改 `lib/main.dart` 中的一行：

```dart
void main() {
  runApp(const EraGameApp(initialGame: starportChronicleGame));
}
```

## 目录结构

- `lib/core/`：纯 Dart 零 UI 依赖内核（`EraNode`、`Eval`、`EraScene`、`EraEngine`、`CheckSystem`、`InventoryService`、`SaveManager`、`GameEntry`）
- `lib/storage/`：基于 `shared_preferences` 的跨端持久化存储适配层
- `lib/games/`：模块化多文件游戏目录（`starport_chronicle/`、`starter_template/`、`f8fq/`）与动态清单入口 `games.dart`
- `lib/ui/`：游戏库主页（`GameLibraryPage`）、热重载会话宿主（`GameSessionPage`）、开发调试工具栏（`DevDebugToolbar`）及响应式控制台外壳（`GameShell`）

## 本地运行与测试

在安装有 Flutter 3.x（Dart 3.5+）的环境中执行：

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d windows # 或 macos / linux / android / ios
```
