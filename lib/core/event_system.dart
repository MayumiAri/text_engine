import 'dart:math';

import 'rule_engine.dart';
import 'script_runner.dart';
import 'text_span.dart';

/// 引擎核心生命周期事件类型（用于 Dart 钩子与条件事件触发时机）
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

extension EngineLifecycleEventParser on EngineLifecycleEvent {
  static EngineLifecycleEvent parse(String? raw) {
    switch (raw) {
      case 'onGameStart':
        return EngineLifecycleEvent.onGameStart;
      case 'onBeforeCommand':
        return EngineLifecycleEvent.onBeforeCommand;
      case 'onAfterCommand':
        return EngineLifecycleEvent.onAfterCommand;
      case 'onTimeAdvanced':
        return EngineLifecycleEvent.onTimeAdvanced;
      case 'onDayChanged':
        return EngineLifecycleEvent.onDayChanged;
      case 'onLocationChanged':
        return EngineLifecycleEvent.onLocationChanged;
      case 'onItemUsed':
        return EngineLifecycleEvent.onItemUsed;
      case 'onGameLoaded':
        return EngineLifecycleEvent.onGameLoaded;
      default:
        return EngineLifecycleEvent.onAfterCommand;
    }
  }
}

/// 生命周期钩子上下文载荷
class LifecycleEventPayload {
  final EngineLifecycleEvent type;
  final ScriptRunnerHost host;
  final Map<String, dynamic> metadata;

  const LifecycleEventPayload({
    required this.type,
    required this.host,
    this.metadata = const <String, dynamic>{},
  });
}

typedef LifecycleHook = Future<void> Function(LifecycleEventPayload payload);

/// 强类型生命周期事件总线（供 Dart 插件模块挂载自定义回调）
class EngineEventBus {
  final Map<EngineLifecycleEvent, List<LifecycleHook>> _hooks =
      <EngineLifecycleEvent, List<LifecycleHook>>{};

  void on(EngineLifecycleEvent type, LifecycleHook hook) {
    _hooks.putIfAbsent(type, () => <LifecycleHook>[]).add(hook);
  }

  void off(EngineLifecycleEvent type, LifecycleHook hook) {
    _hooks[type]?.remove(hook);
  }

  Future<void> emit(LifecycleEventPayload payload) async {
    final list = _hooks[payload.type];
    if (list == null || list.isEmpty) return;
    for (final hook in List<LifecycleHook>.from(list)) {
      await hook(payload);
    }
  }

  void clear() => _hooks.clear();
}

/// 条件事件定义（既可通过 JSON 声明条件/概率/冷却/剧本，也可直接绑定 Dart 回调）
class ConditionalEvent {
  final String id;
  final String title;
  final EngineLifecycleEvent trigger;
  final int priority;
  final bool once;
  final int cooldownTurns;
  final double chance; // 0.0 - 1.0
  final Condition? condition;
  final List<Effect> effects;
  final String? scriptId;
  final LifecycleHook? handler;

  const ConditionalEvent({
    required this.id,
    required this.title,
    this.trigger = EngineLifecycleEvent.onAfterCommand,
    this.priority = 100,
    this.once = true,
    this.cooldownTurns = 0,
    this.chance = 1.0,
    this.condition,
    this.effects = const <Effect>[],
    this.scriptId,
    this.handler,
  });

  factory ConditionalEvent.fromJson(Map<String, dynamic> json) {
    final rawEffects = (json['effects'] as List<dynamic>?) ?? const <dynamic>[];
    return ConditionalEvent(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? (json['id'] as String),
      trigger: EngineLifecycleEventParser.parse(json['trigger'] as String?),
      priority: (json['priority'] as num?)?.toInt() ?? 100,
      once: (json['once'] as bool?) ?? true,
      cooldownTurns: (json['cooldownTurns'] as num?)?.toInt() ?? 0,
      chance: (json['chance'] as num?)?.toDouble() ?? 1.0,
      condition: json['condition'] is Map
          ? Condition.fromJson(Map<String, dynamic>.from(json['condition'] as Map))
          : null,
      effects: rawEffects
          .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      scriptId: json['scriptId'] as String?,
    );
  }
}

/// 条件事件调度器：在各生命周期时机按优先级扫描并触发满足条件的剧情或随机事件。
class EventDispatcher {
  final RuleEngine _rules;
  final Random _rng;
  bool _isDispatching = false;

  EventDispatcher({required RuleEngine rules, Random? rng})
      : _rules = rules,
        _rng = rng ?? Random();

  /// 扫描并执行匹配事件（默认每次触发最多执行 1 个高优先级剧情事件，防止连环刷屏）
  Future<List<ConditionalEvent>> dispatch({
    required EngineLifecycleEvent trigger,
    required List<ConditionalEvent> registeredEvents,
    required ScriptRunnerHost host,
    Map<String, dynamic> metadata = const <String, dynamic>{},
    int maxTriggersPerPass = 1,
  }) async {
    if (_isDispatching) return const <ConditionalEvent>[];
    _isDispatching = true;
    final executed = <ConditionalEvent>[];

    try {
      final state = host.state;
      final candidates = registeredEvents
          .where((e) => e.trigger == trigger)
          .toList()
        ..sort((a, b) => b.priority.compareTo(a.priority));

      for (final event in candidates) {
        if (executed.length >= maxTriggersPerPass) break;
        if (event.once && state.triggeredEvents.contains(event.id)) continue;
        if (state.isEventOnCooldown(event.id)) continue;
        if (!_rules.evaluate(event.condition, state)) continue;
        if (event.chance < 1.0 && _rng.nextDouble() > event.chance) continue;

        state.markEventTriggered(event.id, cooldownTurns: event.cooldownTurns);
        executed.add(event);

        host.buffer.printCallout(
          '触发事件：${event.title}',
          tone: CalloutTone.story,
        );

        if (event.effects.isNotEmpty) {
          await _rules.applyEffects(event.effects, host);
        }
        if (event.scriptId != null && event.scriptId!.isNotEmpty) {
          await host.runScriptById(event.scriptId!);
        }
        if (event.handler != null) {
          await event.handler!(
            LifecycleEventPayload(
              type: trigger,
              host: host,
              metadata: metadata,
            ),
          );
        }
      }
    } finally {
      _isDispatching = false;
    }

    return executed;
  }
}
