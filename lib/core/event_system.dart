import 'dart:math';

import 'era_node.dart';
import 'text_span.dart';

/// 引擎核心生命周期事件类型
enum EngineLifecycleEvent {
  onGameStart,
  onBeforeCommand,
  onAfterCommand,
  onTimeAdvanced,
  onDayChanged,
  onLocationChanged,
  onItemUsed,
  onGameLoaded,
}

/// 生命周期钩子：直接返回一个声明式 EraNode 子树即可
typedef LifecycleNodeHook = EraNode Function(
  EraContext ctx,
  Map<String, dynamic> metadata,
);

/// 轻量生命周期事件总线（统一以 EraNode 树表达钩子输出与状态更新）
class EngineEventBus {
  final Map<EngineLifecycleEvent, List<LifecycleNodeHook>> _hooks =
      <EngineLifecycleEvent, List<LifecycleNodeHook>>{};

  void on(EngineLifecycleEvent type, LifecycleNodeHook hook) {
    _hooks.putIfAbsent(type, () => <LifecycleNodeHook>[]).add(hook);
  }

  void off(EngineLifecycleEvent type, LifecycleNodeHook hook) {
    _hooks[type]?.remove(hook);
  }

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

  void clear() => _hooks.clear();
}

/// 声明式条件事件（使用原生 Dart 谓词 `when` 与 `body` 节点树）
class EraEvent {
  final String id;
  final String title;
  final EngineLifecycleEvent trigger;
  final int priority;
  final bool once;
  final int cooldownTurns;
  final double chance;
  final EraCondition? when;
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
}

/// 条件事件调度器：在生命周期时机按优先级筛选并执行满足条件的 EraEvent
class EventDispatcher {
  final Random _rng;
  bool _isDispatching = false;

  EventDispatcher({Random? rng}) : _rng = rng ?? Random();

  Future<List<EraEvent>> dispatch({
    required EngineLifecycleEvent trigger,
    required List<EraEvent> registeredEvents,
    required EraContext ctx,
    required Future<void> Function(EraNode node) runNode,
    int maxTriggersPerPass = 1,
  }) async {
    if (_isDispatching) return const <EraEvent>[];
    _isDispatching = true;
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

        await runNode(
          Sequence([
            Notice('触发事件：${event.title}', tone: CalloutTone.story),
            NodeBuilder(event.body),
          ]),
        );
      }
    } finally {
      _isDispatching = false;
    }

    return executed;
  }
}
