# ERA Dart Snippets

适用于 `text_engine` 的 VS Code 扩展。在 Dart 文件中输入 `era`，从补全列表选择片段，按 Tab 依次填写字段。同一片段中重复使用的角色名、ID 和剧情节点名会联动更新。

## 新游戏

在项目根目录打开 VS Code，按 `Ctrl+Shift+P`，选择 **ERA: 新建游戏骨架**，然后输入游戏 ID 和标题。扩展会生成以下文件，并把入口加入 `lib/games/games.dart` 的 `installedGames`。

```text
lib/games/mist_harbor/
  mist_harbor.dart       GameEntry、EraModule 和初始配置
  world.dart             玩家与两个可相互到达的地点
  commands.dart          探索与休息指令
  characters/guide.dart  向导、问候、专属指令和分支剧情
```

运行游戏后可以直接从游戏库进入。如果 `games.dart` 原本有未保存的更改，生成器会保留这些编辑，等你一起保存。游戏 ID 已存在时可以换一个 ID。

## 常用片段

| 前缀 | 内容 |
| --- | --- |
| `eraimport` / `eramodule` | 引擎导入 / 可启动的单文件模组 |
| `eracharfile` / `erachar` | 独立角色文件 / 注册角色 |
| `eralocation` | 地图地点与相邻路线 |
| `eracommand` / `eracost` | 普通指令 / 带地点条件和自动消耗的指令 |
| `erastory` / `eraevent` | 具名剧情 / 条件事件 |
| `erascene` / `eranode` | 场景与可复用节点组件 |
| `erasay` / `eramenu` / `erabutton` | 台词、剧情分支及场景按钮 |
| `erainput` / `eracheck` / `eraext` | 输入、检定和状态读写扩展 |

`eracharfile` 生成的注册函数可直接在模组的 `onRegister` 中调用。把问候函数接到 `GameUiConfig.hubHeaderBuilder`，或在已有的问候函数中按角色或地点调用它。其他插入式片段用 `eraimport` 引入公开 API，`reg.register…` 片段放在持有 `EngineRegistry reg` 的函数中。

## 本地打包

```powershell
vsce package --no-dependencies --allow-missing-repository --skip-license
code --install-extension era-dart-snippets-0.1.1.vsix
```
