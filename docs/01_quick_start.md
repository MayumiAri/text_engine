# 第一章：快速上手与多文件模块化开发

本章介绍如何在本引擎中启动开发环境，并在 5 分钟内以“散装手写 Dart 代码”的方式创建并装配一款全新的模块化文字游戏。

---

## 1. 环境准备与本地运行

确保本机已安装 **Flutter 3.24+（Dart 3.5+）**：

```bash
flutter pub get
flutter analyze
flutter test

# 推荐在桌面端开发（热重载响应最快，且支持 F5/F6 调试快捷键）
flutter run -d windows   # 或 macos / linux
```

> 引擎已内置移动窄屏专用 UI（零溢出顶栏 + 右缘左滑状态抽屉 + 底部拇指交互区），你也可以直接运行在 Android / iOS 模拟器或真机上，或在桌面端将窗口拖窄至 `< 640px` 实时预览移动端排版。

---

## 2. 推荐的游戏模块目录结构

引擎内核位于 `lib/core/`，与任何具体游戏完全解耦。每款游戏都作为独立目录放在 `lib/games/<your_game>/` 下，按领域拆分为多个小文件，再由一个统一入口文件导出 `GameEntry`：

```text
lib/games/my_game/
  ├── state_extensions.dart   # 成对声明 EraContext / StateTx 快捷读写（仅本目录内部 import）
  ├── world.dart              # 地点与角色模板注册
  ├── items.dart              # 物品与商店注册
  ├── commands.dart           # 声明式行动指令（EraCommand）
  ├── events.dart             # 剧情（EraStory）、条件事件（EraEvent）与生命周期钩子
  ├── scenes.dart             # （可选）自定义 StatelessEraNode 组件与自定义 EraScene
  └── my_game.dart            # 模块唯一入口：定义 GameEntry 与 EraModule
```

> **为什么 `state_extensions.dart` 不能被入口文件 `export`？**
> `lib/games/games.dart` 会同时导出多款游戏的入口文件。如果多款游戏都把名为 `hp`/`sp` 的 `extension` 对外 `export`，Dart 编译器在同时引用两款游戏时会报 `ambiguous_extension_member_access`。只在各自游戏目录内部 `import 'state_extensions.dart';` 即可彻底避免冲突。

---

## 3. 五分钟新建并装配一款游戏

使用 VS Code 时，可以用仓库自带的 [ERA Dart Snippets](../tools/vscode-era-snippets/README.md) 扩展生成游戏骨架，或在 Dart 文件里输入 `era` 使用代码片段。命令面板中的 `ERA: 新建游戏骨架` 会创建模组、世界、指令和独立角色文件，并将游戏加入游戏库。

### 第一步：复制模板目录

将 `lib/games/starter_template/` 整份复制并重命名为 `lib/games/cyber_station/`，将入口文件改为 `cyber_station.dart`：

```dart
import '../../core/era_core.dart';
import 'commands.dart';
import 'events.dart';
import 'items.dart';
import 'world.dart';

const GameEntry cyberStationGame = GameEntry(
  id: 'cyber_station', // 同时作为本地存档隔离命名空间，发布后勿随意更改
  title: '深空前哨站',
  subtitle: '低氧环境下的空间站生存记录',
  description: '在失联的轨道前哨站维持氧气与电力，探索各舱室并揭开事故真相。',
  version: '0.1.0',
  author: '你的名字',
  accentColor: EngineColor.sky,
  highlights: <String>['科幻生存', '自定义状态条'],
  createModule: CyberStationModule.new,
);

class CyberStationModule extends EraModule {
  @override
  String get id => 'cyber_station';

  @override
  String get name => '深空前哨站';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'cyber_station',
      title: '深空前哨站',
      subtitle: '轨道生存日志',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['轮班一', '轮班二', '静默期'],
      money: 120,
      startLocationId: 'airlock',
      masterId: 'engineer',
    );

    registerStationWorld(reg);
    registerStationItems(reg);
    registerStationCommands(reg);
    registerStationEvents(reg);
  }
}
```

### 第二步：在 `lib/games/games.dart` 注册一行

打开 `lib/games/games.dart`，导入并添加到 `installedGames` 动态 getter 中：

```dart
import 'cyber_station/cyber_station.dart';
export 'cyber_station/cyber_station.dart';

List<GameEntry> get installedGames => <GameEntry>[
  starportChronicleGame,
  starterTemplateGame,
  feiBaFenQianGame,
  cyberStationGame,
];
```

保存后在 Flutter 终端按 **`r`（Hot Reload）**，无需重启应用，新游戏卡片就会立刻出现在游戏库主页上！

---

## 下一章

继续阅读 [第二章：声明式 EraNode DSL 与成对状态读写扩展](./02_nodes_and_state.md)。
