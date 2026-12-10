import 'dart:async';

import 'calendar_system.dart';
import 'check_system.dart';
import 'game_state.dart';
import 'input_request.dart';
import 'text_span.dart';

/// 声明式构建函数与条件谓词类型签名（原生 Dart 闭包 + switch 表达式）
typedef EraNodeBuilder = EraNode Function(EraContext ctx);
typedef CharacterLocationResolver = String? Function(EraContext ctx);
typedef EraCondition = bool Function(EraContext ctx);
typedef EraActionHandler = FutureOr<EraNode?> Function(EraContext ctx);

/// 底部快捷栏按钮展示模型（由 EraNodeRunner 自动从场景树中的 ActionButton 收集生成）
class QuickActionItem {
  final String label;
  final dynamic inputValue;
  final String category;
  final String? subtitle;
  final bool enabled;
  final bool isPrimary;

  const QuickActionItem({
    required this.label,
    required this.inputValue,
    this.category = '系统',
    this.subtitle,
    this.enabled = true,
    this.isPrimary = false,
  });
}

/// 只读游戏上下文（对应 Flutter 的 BuildContext）。
/// 为原生 Dart `if`、`for` 与 `switch` 表达式提供简洁、强类型的状态访问入口。
abstract class EraContext {
  GameState get state;
  Character get master => state.master;
  Character? get target => state.target;

  int get day => state.day;
  int get timeSlot => state.timeSlot;
  String get timeSlotName => state.timeSlotName;
  int get minuteOfDay => state.minuteOfDay;
  int get money => state.money;
  int get turnCount => state.turnCount;
  String get locationId => state.currentLocationId;

  /// 角色的有效位置。null 表示随行或可在任何地点互动。
  String? characterLocation(String characterId) =>
      state.characters[characterId]?.locationId;

  bool isCharacterHere(String characterId) {
    if (!state.characters.containsKey(characterId)) return false;
    if (characterId == state.masterId) return true;
    final place = characterLocation(characterId);
    return place == null || place == locationId;
  }

  List<Character> get charactersHere =>
      state.companions.where((actor) => isCharacterHere(actor.id)).toList();

  /// 当前完整历法与时钟快照（包含年/月/日/星期/季节/时钟/今日节日/日程倒计时）。
  CalendarSnapshot get calendar;

  /// 格式化后的当前日期标签（纯天数游戏为 `第 N 天`，历法游戏如 `星历 412年 朔月3日 星三`）。
  String get dateLabel => calendar.dateLabel;

  /// 格式化后的当前时刻/时段标签（如 `夜晚` 或 `09:30 上午`）。
  String get timeLabel => calendar.timeLabel;

  /// 今日是否命中任意节日规则。
  bool get isHoliday => calendar.isHoliday;

  /// 距离指定绝对天数 [targetTotalDay] 剩余天数。
  int daysUntilDay(int targetTotalDay) => targetTotalDay - day;

  /// 距离指定 [scheduleId] 日程的剩余天数（不存在则返回 `null`）。
  int? daysUntilSchedule(String scheduleId) =>
      calendar.daysUntilSchedule(scheduleId);

  /// 距离指定历法月日（或年月日）的剩余天数（纯天数模式下返回 `null`）。
  int? daysUntilDate({
    int? year,
    required int month,
    required int dayOfMonth,
  });

  String get locationName;
  String get locationDescription;

  /// 解析物品与地点显示名
  String itemName(String itemId);
  String locationNameOf(String locationId);

  /// 按当前游戏 [GameUiConfig] 的货币配置格式化金额（默认格式化当前持有资金 [money]）。
  String formatMoney([int? amount]);

  /// 读取主角（或指定角色）基础数值当前值
  int base(String key, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null || !c.hasBase(key)) return 0;
    return c.getBase(key).current;
  }

  /// 读取主角（或指定角色）基础数值上限
  int baseMax(String key, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null || !c.hasBase(key)) return 0;
    return c.getBase(key).max;
  }

  /// 读取当前目标角色基础数值（如好感度）
  int targetBase(String key) => base(key, actor: 'target');

  /// 读取当前目标角色基础数值上限
  int targetBaseMax(String key) => baseMax(key, actor: 'target');

  /// 读取角色基础能力等级（不含装备加成）
  int abl(String key, {String? actor}) =>
      _resolveActor(actor)?.getAbl(key) ?? 0;

  /// 读取角色装备对某项能力的加成值
  int equipmentBonus(String abilityKey, {String? actor});

  /// 读取角色最终有效能力等级（基础 + 装备）
  int effectiveAbl(String key, {String? actor}) =>
      abl(key, actor: actor) + equipmentBonus(key, actor: actor);

  int exp(String key, {String? actor}) =>
      _resolveActor(actor)?.getExp(key) ?? 0;

  bool hasTalent(String key, {String? actor}) =>
      _resolveActor(actor)?.hasTalent(key) ?? false;

  bool hasItem(String itemId, [int minCount = 1]) =>
      state.hasItem(itemId, minCount);

  int itemCount(String itemId) => state.getItemCount(itemId);

  T? flag<T>(String key, [T? defaultValue]) {
    final val = state.getFlag(key);
    return val is T ? val : defaultValue;
  }

  T? cflag<T>(String key, {String? actor, T? defaultValue}) {
    final val = _resolveActor(actor)?.getCFlag(key);
    return val is T ? val : defaultValue;
  }

  bool at(String id) => state.currentLocationId == id;

  bool targetIs(String characterId) => state.targetId == characterId;

  bool eventTriggered(String eventId) =>
      state.triggeredEvents.contains(eventId);

  Character? _resolveActor(String? actor) {
    if (actor == null || actor == 'master') return state.master;
    if (actor == 'target') return state.target;
    return state.characters[actor];
  }
}

/// 作用域化状态事务器（配合 Mutate 节点使用，支持级联 `tx..base('体力', -100)..money(160)`，具体游戏可用 extension 封装成对读写）。
/// 同步状态变更立刻生效并通知监听；时间推进与地点切换按队列有序触发完整生命周期钩子。
class StateTx {
  final GameState state;
  final List<int> _pendingTimeAdvances = <int>[];
  final List<int> _pendingMinuteAdvances = <int>[];
  final List<({int hour, int minute})> _pendingClockSets =
      <({int hour, int minute})>[];
  final List<String> _pendingLocationMoves = <String>[];
  final List<String> _pendingItemNotices = <String>[];

  StateTx(this.state);

  List<int> get pendingTimeAdvances => List.unmodifiable(_pendingTimeAdvances);
  List<int> get pendingMinuteAdvances =>
      List.unmodifiable(_pendingMinuteAdvances);
  List<({int hour, int minute})> get pendingClockSets =>
      List.unmodifiable(_pendingClockSets);
  List<String> get pendingLocationMoves =>
      List.unmodifiable(_pendingLocationMoves);
  List<String> get pendingItemNotices => List.unmodifiable(_pendingItemNotices);

  Character? _resolveActor(String? actor) {
    if (actor == null || actor == 'master') return state.master;
    if (actor == 'target') return state.target;
    return state.characters[actor];
  }

  /// 按增量修改角色基础槽位，并返回修改后的当前值（具体游戏可通过 extension 封装如 `tx.hp(-100)`）
  int base(String key, int delta, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null) return 0;
    c.getBase(key).modify(delta);
    state.touch();
    return c.getBase(key).current;
  }

  /// 直接设定角色基础槽位数值（自动夹紧在 [0, max]），并返回设定后的当前值
  int setBase(String key, int value, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null) return 0;
    final b = c.getBase(key);
    b.current = value.clamp(0, b.max).toInt();
    state.touch();
    return b.current;
  }

  void abl(String key, int delta, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null) return;
    c.addAbl(key, delta);
    state.touch();
  }

  void setAbl(String key, int value, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null) return;
    c.setAbl(key, value);
    state.touch();
  }

  void exp(String key, int delta, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null) return;
    c.addExp(key, delta);
    state.touch();
  }

  void talent(String key, dynamic value, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null) return;
    c.setTalent(key, value);
    state.touch();
  }

  void flag(String key, dynamic value) => state.setFlag(key, value);

  void cflag(String key, dynamic value, {String? actor}) {
    final c = _resolveActor(actor);
    if (c == null) return;
    c.setCFlag(key, value);
    state.touch();
  }

  void money(int delta) => state.addMoney(delta);

  void give(String itemId, [int count = 1, bool silent = false]) {
    if (count <= 0) return;
    state.addItem(itemId, count);
    if (!silent) {
      _pendingItemNotices.add('$itemId:$count');
    }
  }

  void take(String itemId, [int count = 1]) {
    if (count <= 0) return;
    state.removeItem(itemId, count);
  }

  void setTarget(String? characterId) => state.setTarget(characterId);

  void advanceTime([int slots = 1]) {
    if (slots > 0) _pendingTimeAdvances.add(slots);
  }

  /// 按分钟推进精确时钟（自动更新对应离散时段，跨午夜时依次派发跨天/跨周/跨月/换季/跨年/节日钩子）。
  void advanceMinutes(int minutes) {
    if (minutes > 0) _pendingMinuteAdvances.add(minutes);
  }

  /// 直接设定当日时刻（例如 `tx.setClock(19, 30)`）。
  void setClock(int hour, int minute) {
    _pendingClockSets.add((hour: hour, minute: minute));
  }

  /// 添加或更新一条运行期动态日程/倒计时（随存档自动保存）。
  void addSchedule(CalendarSchedule schedule) {
    state.upsertSchedule(schedule);
  }

  /// 将指定 ID 的日程标记为已完成。
  void completeSchedule(String scheduleId, {String? title}) {
    state.completeSchedule(scheduleId, title: title);
  }

  /// 移除指定 ID 的运行期动态日程。
  void removeSchedule(String scheduleId) {
    state.removeSchedule(scheduleId);
  }

  void moveTo(String locationId) {
    _pendingLocationMoves.add(locationId);
  }

  /// 任意自定义状态逻辑逃生舱
  void run(void Function(GameState state) custom) {
    custom(state);
    state.touch();
  }
}

/// 声明式节点树基类（对应 Flutter 的 Widget）。
abstract class EraNode {
  const EraNode();
}

/// 可复用声明式组件基类（对应 Flutter 的 StatelessWidget）。
/// 创作者可继承此类并实现 `build(EraContext ctx)` 抽离任意叙事或界面积木。
abstract class StatelessEraNode extends EraNode {
  const StatelessEraNode();

  EraNode build(EraContext ctx);
}

/// 声明式场景基类（对应 Flutter 页面级 Widget）。
/// 只需实现 `build(EraContext ctx)`，树中的所有 ActionButton 会自动编号并同步至底部快捷栏。
abstract class EraScene {
  String get id;
  String get title;

  /// 每次渲染前是否自动清屏（子场景默认清屏，主场景保留上一回合操作日志）
  bool get clearBeforeRender => true;

  Future<void> onEnter(EraContext ctx) async {}
  Future<void> onResume(EraContext ctx) async {}
  Future<void> onExit(EraContext ctx) async {}

  /// 纯声明式构建当前场景的节点树
  EraNode build(EraContext ctx);
}

// =============================================================================
// 基础展示节点（Leaf Output Nodes）
// =============================================================================

/// 空节点（对应 Flutter 的 SizedBox.shrink，便于在 if / switch 中返回无操作）
class EmptyNode extends EraNode {
  const EmptyNode();
}

/// 空行间距
class SpacerLine extends EraNode {
  const SpacerLine();
}

/// 清屏指令节点
class ClearScreen extends EraNode {
  const ClearScreen();
}

/// 叙述文本行
class Narrate extends EraNode {
  final String text;
  final EngineColor? color;
  final bool bold;
  final bool italic;
  final bool newLine;

  const Narrate(
    this.text, {
    this.color,
    this.bold = false,
    this.italic = false,
    this.newLine = true,
  });
}

/// 角色对白行（格式化为 `「角色名」 对白内容`）
class Say extends EraNode {
  final String speaker;
  final String text;
  final EngineColor? color;
  final EngineColor speakerColor;
  final bool bold;

  const Say(
    this.speaker,
    this.text, {
    this.color,
    this.speakerColor = EngineColor.accent,
    this.bold = false,
  });
}

/// 章节或场景大标题
class Heading extends EraNode {
  final String title;
  final String? subtitle;
  final EngineColor? color;

  const Heading(this.title, {this.subtitle, this.color});
}

/// 分割线（可选居中标题）
class RuleLine extends EraNode {
  final String char;
  final int count;
  final EngineColor? color;
  final String? title;

  const RuleLine({
    this.char = '─',
    this.count = 48,
    this.color,
    this.title,
  });
}

/// 结构化提示/事件通知块
class Notice extends EraNode {
  final String message;
  final String? title;
  final CalloutTone tone;

  const Notice(
    this.message, {
    this.title,
    this.tone = CalloutTone.info,
  });
}

/// 数值进度条
class Meter extends EraNode {
  final String label;
  final num current;
  final num max;
  final int length;
  final EngineColor filledColor;
  final bool showValues;

  const Meter({
    required this.label,
    required this.current,
    required this.max,
    this.length = 16,
    this.filledColor = EngineColor.emerald,
    this.showValues = true,
  });
}

/// 同一行内横向排布子节点（如按钮组或按钮+说明文字）
class InlineRow extends EraNode {
  final List<EraNode> children;

  const InlineRow(this.children);
}

// =============================================================================
// 组合、延迟求值与逻辑流节点（Composition & Control Flow Nodes）
// =============================================================================

/// 顺序组合节点列表（天然兼容 Dart 集合 if / for / ... 展开）
class Sequence extends EraNode {
  final List<EraNode> children;

  const Sequence(this.children);
}

/// 惰性构建节点（对应 Flutter 的 Builder：执行到该节点时读取最新状态构建子树）
class NodeBuilder extends EraNode {
  final EraNodeBuilder builder;

  const NodeBuilder(this.builder);
}

/// `NodeBuilder` 的极简语义别名：在 `Sequence` 中紧接 `Mutate` 后安全读取变更后的最新状态做 `switch` 分支。
/// 示例：`Eval((ctx) => switch (ctx.sp) { > 250 => ..., _ => ... })`
class Eval extends NodeBuilder {
  const Eval(super.builder);
}

/// 状态变更节点
class Mutate extends EraNode {
  final void Function(StateTx tx) updater;

  const Mutate(this.updater);
}

/// 属性检定分支节点：执行掷骰检定并将 CheckResult 传入原生 Dart switch 构建器
class CheckNode extends EraNode {
  final CheckRequest request;
  final EraNode Function(EraContext ctx, CheckResult result) builder;
  final bool printBreakdown;

  const CheckNode({
    required this.request,
    required this.builder,
    this.printBreakdown = true,
  });
}

/// 交互式菜单选项
class MenuOption {
  final String label;
  final EraNode next;
  final bool when;
  final EngineColor? color;

  const MenuOption({
    required this.label,
    required this.next,
    this.when = true,
    this.color,
  });
}

/// 交互式分支菜单节点（玩家选择后直接递归执行对应选项的 next 子树）
class Menu extends EraNode {
  final String? title;
  final List<MenuOption> options;
  final String prompt;

  const Menu({
    this.title,
    required this.options,
    this.prompt = '请选择编号',
  });
}

/// 暂停节点树，读取玩家输入，然后根据结果构建后续节点。
class ReadInput<T extends Object> extends EraNode {
  final InputRequest<T> request;
  final EraNode Function(EraContext ctx, InputResponse<T> result) onResult;

  const ReadInput(this.request, {required this.onResult});

  Future<EraNode> resolve(EraContext ctx, InputReader read) async =>
      onResult(ctx, await read(request));
}

/// 暂停等待点击或按回车继续
class Pause extends EraNode {
  final String prompt;

  const Pause({this.prompt = '点击控制台或按回车继续...'});
}

/// 等待现实时间后继续执行当前剧情。
class Delay extends EraNode {
  final Duration duration;

  const Delay(this.duration);
}

/// 在 EraStory 节点图中跳转到目标具名节点
class JumpTo extends EraNode {
  final String nodeId;

  const JumpTo(this.nodeId);
}

/// 调用已注册的具名剧情（EraStory）
class RunStory extends EraNode {
  final String storyId;

  const RunStory(this.storyId);
}

// =============================================================================
// 场景交互按钮与导航节点（Scene Action & Navigation Nodes）
// =============================================================================

/// 声明式场景动作按钮（引擎自动分配编号、注册闭包回调，并同步至底部快捷栏）
class ActionButton extends EraNode {
  final String label;
  final EraActionHandler onPressed;
  final int? commandId;
  final String category;
  final String? subtitle;
  final EngineColor? color;
  final bool bold;
  final bool enabled;
  final bool isPrimary;
  final bool newLine;
  final bool showInQuickBar;

  const ActionButton({
    required this.label,
    required this.onPressed,
    this.commandId,
    this.category = '行动',
    this.subtitle,
    this.color,
    this.bold = false,
    this.enabled = true,
    this.isPrimary = false,
    this.newLine = true,
    this.showInQuickBar = true,
  });
}

/// 触发执行指定 ID 的已注册指令（完整走 before/afterCommand 与自动存档流程）
class ExecuteCommandNode extends EraNode {
  final int commandId;

  const ExecuteCommandNode(this.commandId);
}

/// 场景栈导航节点
class PushScene extends EraNode {
  final EraScene scene;

  const PushScene(this.scene);
}

/// 暂停当前剧情，等待子场景返回结果后继续。
class PresentScene<T extends Object> extends EraNode {
  final EraScene scene;
  final EraNode Function(EraContext ctx, T? result) onResult;

  const PresentScene(this.scene, {required this.onResult});

  EraNode resume(EraContext ctx, Object? result) => onResult(ctx, result as T?);
}

/// 结束当前子场景。null 表示玩家主动取消。
class ReturnSceneResult<T extends Object> extends EraNode {
  final T? result;

  const ReturnSceneResult(this.result);
}

class PopScene extends EraNode {
  final bool clearScreen;

  const PopScene({this.clearScreen = true});
}

class ReplaceScene extends EraNode {
  final EraScene scene;

  const ReplaceScene(this.scene);
}

class StartNewGameNode extends EraNode {
  const StartNewGameNode();
}

class LoadSlotNode extends EraNode {
  final String slotId;

  const LoadSlotNode(this.slotId);
}

class OpenSaveDialogNode extends EraNode {
  const OpenSaveDialogNode();
}

/// 打开剧情对话回看日志弹窗节点（供自定义场景或主场景扩展按钮调用）。
class OpenLogDialogNode extends EraNode {
  const OpenLogDialogNode();
}
