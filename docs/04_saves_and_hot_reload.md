# 第四章：跨端持久化存档与热重载调试工作流

本章说明引擎如何通过 `shared_preferences` 实现真正的跨平台持久化存储，以及如何利用全自动热同步、断点热重放和开发调试工具栏大幅提速日常写剧情与调数值的效率。

---

## 1. 数据持久化与多游戏隔离

默认情况下，`GameLibraryPage` 与 `GameSessionPage` 会为每个 `GameEntry` 自动创建按 `gameId` 严格隔离的持久化存储：

- **底层实现**：`SharedPreferencesSaveStorage(gameId: entry.id)`（位于 `lib/storage/prefs_save_storage.dart`）
- **覆盖平台**：Windows、macOS、Linux、Android、iOS、Web 全端原生持久化
- **命名空间键格式**：
  - 槽位索引：`era_engine::<gameId>::slot_index`
  - 具体存档：`era_engine::<gameId>::slot::<slotId>`
  - 最近游玩记录：`era_engine::launcher::last_played_game_id`

这意味着在游戏合集模式下，不同游戏的自动存档和手动槽位（`slot_1` ~ `slot_6`）彼此完全独立，绝不会互相覆盖。

### JSON 存档导入导出

引擎内置的 `SaveLoadDialog` 自带「JSON 导入 / 导出」分页：
- 玩家或测试人员可一键导出当前进度或任意槽位为纯文本 JSON，用于跨设备迁移或提交 Bug 复现现场；
- 导入时自动校验 schema 版本与数据结构，校验通过后直接写入目标槽位并载入。

---

## 2. 全自动无损热重载（Hot Reload）

在桌面端或移动端运行 `flutter run` 开发游戏时，每次修改 Dart 代码并按 **`r`**（或在 IDE 中保存触发 Hot Reload），引擎会自动完成以下流程：

1. **动态刷新游戏清单**：`lib/games/games.dart` 的 `installedGames` 采用顶层 getter，修改卡片简介/标题或增删游戏模块会立即反映在游戏库主页。
2. **无损重装定义与模板同步**：`GameSessionPage.reassemble()` 在帧后安全阶段自动清空并重跑 `EraModule.onRegister(engine)`（事件总线钩子绝不重复叠加），并将最新的：
   - 角色名称、称谓、简介、基础属性上限、新增能力/特质与新增同伴；
   - 时段名称、地点描述、商店商品与价格；
   - `GameUiConfig`（货币、显隐规则、配色、自定义场景工厂）
   实时同步到当前运行中的 `GameState` 与全部 UI 组件，同时完整保留你当前的进度、资金和回合数。
3. **自动重绘或断点重放**：
   - 若停在主场景或子场景，自动重绘最新画面与按钮；
   - 若正好停在某段剧情/指令的 `Menu` 或 `Pause` 中途，引擎会自动回滚至该行动执行前的内存断点，并用最新代码重新执行，让你立刻看到改完后的新文案与新分支！

---

## 3. 开发者调试工具栏（仅 `kDebugMode`）

调试工具栏在 `flutter run` 调试模式下自动可用（桌面默认展开，移动端 `< 640px` 默认收起，可在顶栏「…」菜单中开启），**Release 打包时由编译器自动彻底剥离，零体积与零暴露风险**。

- **`热刷新 (F5)`**：手动触发一次完整的模组重载与场景重绘。
- **`重放上一步 (F6)`**：回滚到最近一次指令或剧情执行前的内存快照（不会重复扣除体力或推进时间），用最新代码立刻重跑一遍。
- **`自动重放: 开 / 关`**：开启后，每次按 Flutter `r` 键热重载都会自动执行 `F6` 重放，写长对话调文案时无需反复操作进入流程。
- **`直达测试`**：无需走前置条件，一键弹窗试跑任意 `EraCommand`、拉起任意 `EraStory` 或瞬移至任意 `LocationDefinition`。
- **`数值速调`**：实时回满全员基础槽、增减资金、推进时段、调整能力与好感、清空一次性事件记录以便反复重测事件。
- **`重置本局`**：快速重新开始当前游戏的新周目。

---

## 4. 编写可复现的纯 Dart 单元测试

由于 `lib/core/` 完全不依赖 Flutter UI，你可以直接给复杂剧情、属性检定和数值平衡编写毫秒级运行的单元测试（参考 `test/engine_core_test.dart`）：

```dart
final engine = EraEngine(rng: MyFixedRandom([15])); // 注入确定性随机数
engine.registerModuleFactory(myNewGame.createModule);
await engine.start(skipTitle: true);

engine.sendInput(1); // 执行 [001] 指令
await Future<void>.delayed(const Duration(milliseconds: 20));

expect(engine.money, equals(290));
expect(engine.buffer.toPlainText(), contains('探索成功'));
engine.dispose();
```

---

## 下一章

继续阅读 [第五章：单游与合集多端打包分发指南](./05_packaging_and_distribution.md)。
