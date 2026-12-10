import 'dart:math';

import 'era_node.dart';
import 'text_span.dart';

/// 引擎核心生命周期事件类型（用于 [EngineEventBus] 与 [EraEvent.trigger]）。
enum EngineLifecycleEvent {
  /// 新开局初始化完成并进入主场景后触发。
  onGameStart,

  /// 每次执行 [EraCommand] 之前触发（`metadata` 含 `commandId`、`commandName`）。
  onBeforeCommand,

  /// 每次执行 [EraCommand] 且回合数 +1 之后触发。
  onAfterCommand,

  /// 通过 `tx.advanceTime(...)` 推进时段后触发。
  onTimeAdvanced,

  /// 时段跨过当日上限进入新的一天时触发。
  onDayChanged,

  /// 跨过星期周期进入新的一周时触发（`metadata` 含 `weekNumber`、`date`）。
  onWeekChanged,

  /// 跨入新月份时触发（`metadata` 含 `year`、`month`、`monthName`）。
  onMonthChanged,

  /// 季节交替时触发（`metadata` 含 `seasonIndex`、`seasonName`）。
  onSeasonChanged,

  /// 跨入新历法年份时触发（`metadata` 含 `year`）。
  onYearChanged,

  /// 进入包含一个或多个节假日的新一天时触发（`metadata` 含 `holidayIds`、`holidayNames`）。
  onHoliday,

  /// 通过 `tx.moveTo(...)` 或调试瞬移切换地点后触发（`metadata` 含 `from`、`to`）。
  onLocationChanged,

  /// 成功使用、装备或赠予物品后触发（`metadata` 含 `itemId`）。
  onItemUsed,

  /// 成功读取存档恢复状态后触发。
  onGameLoaded,
}

/// 生命周期钩子函数签名：直接返回一个声明式 [EraNode] 子树即可，无需操作底层缓冲。
typedef LifecycleNodeHook = EraNode Function(
  EraContext ctx,
  Map<String, dynamic> metadata,
);

/// 轻量生命周期事件总线（热重载时会自动清空并随 `EraModule.onRegister` 重新注册，绝不重复叠加）。
class EngineEventBus {
  final Map<EngineLifecycleEvent, List<LifecycleNodeHook>> _hooks =
      <EngineLifecycleEvent, List<LifecycleNodeHook>>{};

  /// 订阅指定生命周期 [type] 的钩子回调。
  void on(EngineLifecycleEvent type, LifecycleNodeHook hook) {
    _hooks.putIfAbsent(type, () => <LifecycleNodeHook>[]).add(hook);
  }

  /// 取消订阅指定生命周期 [type] 的钩子回调。
  void off(EngineLifecycleEvent type, LifecycleNodeHook hook) {
    _hooks[type]?.remove(hook);
  }

  /// 依次派发事件并执行各钩子返回的非空 [EraNode]。
  Future<void> emit({
    required EngineLifecycleEvent type,
    required EraContext ctx,
    required Future<void> Function(EraNode node) runNode,
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) async {
    final list = _hooks[type];
    if (list == null || list.isEmpty) return;
    for (final hook in List<LifecycleNodeHook>.from(list)) {
      final node = hook(ctx, metadata);
      if (node is! EmptyNode) {
        await runNode(node);
      }
    }
  }

  /// 清空全部已注册钩子（热重载时由引擎内部调用）。
  void clear() => _hooks.clear();
}

/// 声明式条件事件：在指定生命周期时机自动检查 [when] 谓词、一次性/冷却与触发概率，并执行 [body]。
class EraEvent {
  /// 事件全局唯一 ID（写入存档的 `triggeredEvents` 与 `eventCooldowns`）。
  final String id;

  /// 事件标题（触发时自动以故事提示块展示）。
  final String title;

  /// 触发检查的生命周期时机（默认 [EngineLifecycleEvent.onAfterCommand]）。
  final EngineLifecycleEvent trigger;

  /// 优先级，数值越高越先判定（默认 `100`）。
  final int priority;

  /// 是否为全周目一次性事件（默认 `true`）。
  final bool once;

  /// 重复事件的冷却回合数（`once: false` 时生效，默认 `0`）。
  final int cooldownTurns;

  /// 触发概率（`0.0` 到 `1.0`，默认 `1.0` 必触发）。
  final double chance;

  /// 触发条件谓词；为 `null` 表示无额外条件。
  final EraCondition? when;

  /// 事件触发时执行的声明式节点树构建器。
  final EraNodeBuilder body;

  const EraEvent({
    required this.id,
    required this.title,
    required this.body,
    this.trigger = EngineLifecycleEvent.onAfterCommand,
    this.priority = 100,
    this.once = true,
    this.cooldownTurns = 0,
    this.chance = 1.0,
    this.when,
  });

  /// 构建事件输出，供正常触发和开发期试跑共用。
  EraNode build() => Sequence([
        Notice('触发事件：$title', tone: CalloutTone.story),
        NodeBuilder(body),
      ]);
}

/// 条件事件调度器：在生命周期时机按优先级筛选并执行满足条件的 [EraEvent]（带防重入锁）。
class EventDispatcher {
  final Random _rng;
  final Set<Object?> _activeDispatches = {};

  EventDispatcher({Random? rng}) : _rng = rng ?? Random();

  Future<List<EraEvent>> dispatch({
    required EngineLifecycleEvent trigger,
    required List<EraEvent> registeredEvents,
    required EraContext ctx,
    required Future<void> Function(EraNode node) runNode,
    int maxTriggersPerPass = 1,
    Object? scope,
  }) async {
    if (!_activeDispatches.add(scope)) return const <EraEvent>[];
    final executed = <EraEvent>[];

    try {
      final state = ctx.state;
      final candidates = registeredEvents
          .where((e) => e.trigger == trigger)
          .toList()
        ..sort((a, b) => b.priority.compareTo(a.priority));

      for (final event in candidates) {
        if (executed.length >= maxTriggersPerPass) break;
        if (event.once && state.triggeredEvents.contains(event.id)) continue;
        if (state.isEventOnCooldown(event.id)) continue;
        if (!(event.when?.call(ctx) ?? true)) continue;
        if (event.chance < 1.0 && _rng.nextDouble() > event.chance) continue;

        state.markEventTriggered(event.id, cooldownTurns: event.cooldownTurns);
        executed.add(event);

        await runNode(event.build());
      }
    } finally {
      _activeDispatches.remove(scope);
    }

    return executed;
  }
}
