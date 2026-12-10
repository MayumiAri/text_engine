# 第二章：声明式 EraNode DSL 与成对状态读写扩展

本引擎采用与 Flutter Widget 树高度一致的声明式设计：所有对话、叙述、数值变更、骰子检定、分支选项与页面跳转都是不可变的 `EraNode`，直接用原生 Dart 3 的 `if`、`for`、`switch` 表达式自由组合。

---

## 1. 常用 `EraNode` 速查表

| 节点 | 用途 | 示例 |
| :--- | :--- | :--- |
| `Sequence([...])` | 顺序执行多个子节点 | `Sequence([Mutate(...), Narrate(...)])` |
| `InlineRow([...])` | 将多个节点排在同一行（支持自动换行） | `InlineRow([ActionButton(...), Narrate(...)])` |
| `Narrate(text)` | 输出旁白或普通文本 | `const Narrate('海风拂过码头。', color: EngineColor.muted)` |
| `Say(speaker, text)` | 输出带说话人高亮的角色台词 | `const Say('艾莉亚', '准备出发了吗？')` |
| `Heading(title)` | 区块大标题（含顶部强调线与副标题） | `const Heading('星港情报板', subtitle: '今日快讯')` |
| `RuleLine(title)` | 细分割线（可选居中标题） | `const RuleLine(title: '第 1 天 · 清晨')` |
| `Notice(msg, tone)` | 语义提示块（`info`/`success`/`warning`/`danger`/`story`） | `const Notice('获得钥匙', tone: CalloutTone.success)` |
| `Meter(...)` | 底层数值进度条（桌面方块 / 移动弹性条） | `Meter(label: '氧气', current: 80, max: 100)` |
| `Mutate((tx) => ...)` | 事务化修改状态并自动派发生命周期钩子 | `Mutate((tx) => tx..money(100)..advanceTime(1))` |
| `Eval((ctx) => ...)` | **惰性求值节点**：在执行到此位置时才读取最新 `ctx` | `Eval((c) => switch (c.sp) { ... })` |
| `CheckNode(...)` | 执行 `NdM + 能力 + 装备 + 特质` 检定并按结果分支 | `CheckNode(request: ..., builder: (c, res) => ...)` |
| `Menu(...)` | 等待玩家从多个选项中选择分支 | `Menu(title: '你的决定', options: [...])` |
| `ReadInput(request, onResult: ...)` | 读取文字或整数，可配置校验、默认值、超时与取消 | `ReadInput(InputRequest.text(prompt: '输入呼号'), onResult: ...)` |
| `Pause(prompt)` | 等待玩家点击控制台或按回车继续 | `const Pause(prompt: '按回车继续...')` |
| `RunStory(id)` | 拉起已注册的多节点剧情图（`EraStory`） | `const RunStory('story_first_market')` |
| `JumpTo(nodeId)` | 在 `EraStory` 内部跳转至另一具名节点 | `const JumpTo('ending_good')` |
| `PushScene` / `PopScene` / `ReplaceScene` | 操作场景栈 | `PushScene(HarborBoardScene())` |
| `PresentScene<T>` / `ReturnSceneResult<T>` | 暂停父剧情，打开子场景并接收结果 | `PresentScene<String>(scene, onResult: ...)` |

## 可复用的行动与输入

可以用普通 Dart 函数返回节点，再把函数交给 `EraCommand.body`、放入 `Eval`，或从另一段剧情继续组合。入门模组的「试用营地信标」演示了以下写法。

```dart
EraNode readCallSign(EraContext ctx) => ReadInput(
  InputRequest.text(
    prompt: '输入三位电台呼号',
    defaultValue: '007',
    allowCancel: true,
    validate: (value) =>
        RegExp(r'^[0-9]{3}$').hasMatch(value) ? null : '呼号必须是三位数字。',
  ),
  onResult: (_, result) => switch (result.value) {
    final callSign? => Say('守听员', '已收到呼号 $callSign。'),
    null => const Narrate('你关掉了信标。'),
  },
);

final command = EraCommand(
  id: 3,
  name: '试用营地信标',
  cost: CommandCost.base('体力', 40),
  body: readCallSign,
);
```

`InputResponse.end` 区分提交、使用默认值、超时和主动取消。校验失败时仍等待同一次输入，超时后使用配置的默认值，未配置时结果为 `null`。行动成本用于可用条件、按钮提示和执行时扣除。它在指令正文开始前结算，所以正文里取消输入也会保留这笔消耗。

`locationIds` 和 `visibleWhen` 决定行动何时出现。`available` 失败时，可以用 `disabledReason` 给灰色按钮提供原因。符合展示条件的行动付不起 `CommandCost` 时，引擎会显示所需资源。比如当面交谈可以用 `visibleWhen: (ctx) => ctx.isCharacterHere('npc_id')`，再用 `cost: CommandCost.base('气力', 60)` 声明成本。

---

## 2. 黄金法则：`Mutate` 之后必须用 `Eval` 读取最新状态

这是初写声明式节点时最容易踩的坑。

### 错误写法（提前求值）

```dart
body: (ctx) => Sequence([
  Mutate((tx) => tx..sp(-250)),
  // 注意：这里的 switch 在 Sequence 构造时就会立刻执行，读到的是扣血之前的旧值！
  switch (ctx.sp) {
    > 250 => const Narrate('精力充沛'),
    _ => const Narrate('气力不足'),
  },
])
```

### 正确写法（使用 `Eval` 惰性求值）

```dart
body: (_) => Sequence([
  Mutate((tx) => tx..sp(-250)),
  // Eval 会在上一行 Mutate 执行完毕后才被引擎求值，读到的一定是最新状态！
  Eval(
    (c) => switch (c.sp) {
      > 250 => Narrate('${c.master.name}精力充沛（剩余 ${c.sp}）'),
      _ => Say(c.master.name, '哎哟，气力不够了！'),
    },
  ),
])
```

---

## 3. 内核对称原语 vs 游戏专属 `extension`

引擎内核的 `EraContext`（只读）与 `StateTx`（写入）保持 **100% 通用且读写对称**，不写死任何具体游戏的中文属性名：

| 维度 | `EraContext`（读取） | `StateTx`（写入） |
| :--- | :--- | :--- |
| 基础槽位 | `ctx.base('氧气')` / `ctx.baseMax('氧气')` | `tx.base('氧气', -20)` / `tx.setBase('氧气', 100)` |
| 目标基础槽 | `ctx.targetBase('信任')` / `ctx.targetBaseMax('信任')` | `tx.base('信任', 15, actor: 'target')` |
| 能力等级 | `ctx.abl('工程')` / `ctx.effectiveAbl('工程')` | `tx.abl('工程', 1)` / `tx.setAbl('工程', 5)` |
| 经验与特质 | `ctx.exp('探索经验')` / `ctx.hasTalent('夜视')` | `tx.exp('探索经验', 10)` / `tx.talent('夜视', true)` |
| 资金与背包 | `ctx.money` / `ctx.hasItem('key')` / `ctx.itemCount('key')` | `tx.money(90)` / `tx.give('key')` / `tx.take('key')` |
| 旗标 | `ctx.flag<bool>('door_open')` / `ctx.cflag<int>('mood')` | `tx.flag('door_open', true)` / `tx.cflag('mood', 3)` |
| 世界状态 | `ctx.day` / `ctx.timeSlot` / `ctx.at('bridge')` | `tx.advanceTime(1)` / `tx.moveTo('bridge')` |

### 在游戏目录内编写成对 `extension`

在 `lib/games/cyber_station/state_extensions.dart` 中，用十几行代码把你自己的核心属性封装成极简成对读写：

```dart
import '../../core/era_core.dart';

extension StationContextExt on EraContext {
  int get oxygen => base('氧气');
  int get oxygenMax => baseMax('氧气');
  int get power => base('电量');
  bool get reactorOnline => flag<bool>('reactor_online') == true;
}

extension StationTxExt on StateTx {
  int oxygen(int delta, {String? actor}) => base('氧气', delta, actor: actor);
  int power(int delta, {String? actor}) => base('电量', delta, actor: actor);
}
```

随后在本游戏的 `commands.dart`、`items.dart`、`scenes.dart` 中 `import 'state_extensions.dart';`，就能写出像下面一样极其清爽且强类型补全的业务代码：

```dart
available: (ctx) => ctx.oxygen >= 20 && ctx.power >= 10,
body: (_) => Sequence([
  Mutate((tx) => tx..oxygen(-20)..power(-10)..advanceTime(1)),
  Eval((c) => Narrate('舱外检修完成，当前氧气 ${c.oxygen}/${c.oxygenMax}。')),
]),
```

---

## 4. 抽离可复用叙事组件（`StatelessEraNode`）

就像 Flutter 的 `StatelessWidget` 一样，重复出现的对话模板、收益摘要或状态面板都可以继承 `StatelessEraNode`：

```dart
class OxygenAlert extends StatelessEraNode {
  const OxygenAlert();

  @override
  EraNode build(EraContext ctx) {
    if (ctx.oxygen > 30) return const EmptyNode();
    return const Notice('警告：舱内氧气低于 30%，请立即补充！', tone: CalloutTone.danger);
  }
}
```

---

## 下一章

继续阅读 [第三章：进度条自由度、自定义场景接管与 GameUiConfig](./03_custom_ui_and_scenes.md)。
