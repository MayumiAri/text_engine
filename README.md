# ERA 纯 Dart 声明式文字游戏引擎 (`text_engine`)

基于 Flutter / Dart 3 构建的**全声明式、类函数式** ERA 风格文字游戏引擎。引擎面向“散装手写 Dart 代码、整体打包分发（单款游戏或游戏合集）”的开发工作流，彻底抛弃繁琐的 JSON 内容脚本层，统一采用类似 Flutter Widget 树的不可变 `EraNode` + `build(EraContext ctx)` 模型，仅在存档快照与导入导出处使用 JSON。

## 核心能力

- **Flutter 风格 `EraNode` 声明式树**：
  - 使用 `Sequence`、`Narrate`、`Say`、`Heading`、`Meter`、`Notice`、`Mutate`、`CheckNode`、`Menu`、`ActionButton` 与原生 Dart `if` / `for`、`switch` 表达式编写全部剧情与玩法。
  - 继承 `StatelessEraNode` 抽离可复用叙事组件；继承 `EraScene` 实现自定义页面，引擎自动为 `ActionButton` 分配编号、绑定闭包并生成底部快捷栏。
- **桌面端全自动无损热重载与断点热重放**：
  - **动态游戏清单**：`installedGames` 采用顶层 getter，新增游戏或修改卡片标题/简介/标签后按 `r` 即可在游戏库主页生效，无需 Hot Restart。
  - **帧后安全刷新 + 模板运行态同步**：`GameSessionPage.reassemble()` 在帧后安全阶段自动重装模组定义，将修改后的角色名字、称谓、上限、新增能力/特质与新增同伴、时段名称与动态商店货架即时同步至运行中的 `GameState` 与全部界面（顶栏/终端/快捷栏/侧边栏）。
  - **断点无损热重放**：每次执行指令或剧情前自动记录内存断点；停在 `Menu`/`Pause` 中途按 `r`，或开启「自动重放」/ 按 `F6`，引擎会自动回滚至执行前状态（不重复扣体力与推进时段）并用最新代码立刻重跑最新文案。
- **桌面端开发调试工具栏（仅 `kDebugMode` 启用）**：
  - 支持 `F5` 手动热刷新、`F6` 重放上一步、「自动重放」开关、「直达测试」（一键拉起任意剧情/指令/地点瞬移）、「数值速调」（回满基础槽、增减资金、调节能力与好感、清空一次性事件）及「重置本局」；Release 打包时自动移除。
- **真正跨端的数据持久化（`shared_preferences`）**：
  - `lib/storage/prefs_save_storage.dart` 提供按 `gameId` 命名空间彻底隔离的 `SharedPreferencesSaveStorage`，覆盖 Windows / macOS / Linux / Android / iOS / Web。
- **模块化游戏库主页与合集部署 (`lib/games/`)**：
  - 内置专门的 `GameLibraryPage` 游戏库主页，展示全部已装配模块、本地持久化存档摘要与「继续上次旅程」一键续玩。

## 散装开发：如何新增一款模块化游戏

只需两步即可将新游戏装配进游戏库主页：

1. **新建游戏模块目录**（推荐直接复制 `lib/games/starter_template/`）：
   在 `lib/games/my_new_game/my_new_game.dart` 中实现 `EraModule` 并导出一个 `GameEntry`：

   ```dart
   import '../../core/era_core.dart';

   const GameEntry myNewGame = GameEntry(
     id: 'my_new_game',
     title: '我的新游戏',
     subtitle: '一句话简介',
     description: '详细介绍……',
     createModule: MyNewGameModule.new,
   );
   ```

2. **在 `lib/games/games.dart` 注册一行**：

   ```dart
   import 'my_new_game/my_new_game.dart';
   export 'my_new_game/my_new_game.dart';

   List<GameEntry> get installedGames => <GameEntry>[
     starportChronicleGame,
     starterTemplateGame,
     myNewGame, // 保存后按 Flutter 热重载键 r 即可立即出现在主页
   ];
   ```

### 单款游戏独立分发模式

如果你只想将某一款游戏单独打包发布（不显示游戏库主页），只需修改 `lib/main.dart` 中的一行：

```dart
void main() {
  runApp(const EraGameApp(initialGame: starportChronicleGame));
}
```

## 目录结构

- `lib/core/`：纯 Dart 零 UI 依赖内核（`EraNode`、`EraScene`、`EraEngine`、`CheckSystem`、`InventoryService`、`SaveManager`、`GameEntry`）
- `lib/storage/`：基于 `shared_preferences` 的跨端持久化存储适配层
- `lib/games/`：独立游戏模块目录与动态清单入口 `games.dart`
- `lib/ui/`：游戏库主页（`GameLibraryPage`）、热重载会话宿主（`GameSessionPage`）、开发调试工具栏（`DevDebugToolbar`）及现代暗色双栏控制台（`GameShell`）

## 本地运行与测试

在安装有 Flutter 3.x（Dart 3.5+）的桌面环境中执行：

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d windows # 或 macos / linux
```
