import 'check_system.dart';
import 'game_state.dart';
import 'text_buffer.dart';
import 'text_span.dart';

/// 规则执行宿主接口（解耦 RuleEngine 与 EraEngine 之间的双向依赖）
abstract class RuleExecutionHost {
  GameState get state;
  TextBuffer get buffer;
  CheckSystem get checks;

  String resolveLocationName(String locationId);
  String resolveItemName(String itemId);
  Future<void> onAdvanceTime(int slots);
  Future<void> onChangeLocation(String locationId);
  Future<void> runScriptById(String scriptId);
}

/// 声明式条件（支持 JSON 配置：all / any / not 组合与多种原子判定）
class Condition {
  final String type;
  final Map<String, dynamic> params;
  final List<Condition> children;

  const Condition({
    required this.type,
    this.params = const <String, dynamic>{},
    this.children = const <Condition>[],
  });

  factory Condition.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] as String?) ?? 'always';
    final rawChildren = (json['conditions'] as List<dynamic>?) ??
        (json['children'] as List<dynamic>?) ??
        const <dynamic>[];
    final children = rawChildren
        .map((c) => Condition.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList();

    if (json['condition'] is Map) {
      children.add(
        Condition.fromJson(Map<String, dynamic>.from(json['condition'] as Map)),
      );
    }

    return Condition(
      type: type,
      params: Map<String, dynamic>.from(json),
      children: children,
    );
  }

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(params);
}

/// 声明式效果动作（支持 JSON 配置：修改数值、增减资金/物品、时间推进、输出、检定分支、启动剧本）
class Effect {
  final String type;
  final Map<String, dynamic> params;

  const Effect({
    required this.type,
    this.params = const <String, dynamic>{},
  });

  factory Effect.fromJson(Map<String, dynamic> json) {
    return Effect(
      type: (json['type'] as String?) ?? 'noop',
      params: Map<String, dynamic>.from(json),
    );
  }

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(params);
}

/// 声明式条件求值与效果执行器，同时提供模板变量插值（如 `{master.name}`）。
class RuleEngine {
  const RuleEngine();

  Character? _resolveActor(GameState state, String? actor) {
    final key = actor ?? 'master';
    if (key == 'master') return state.master;
    if (key == 'target') return state.target;
    return state.characters[key];
  }

  bool _compare(dynamic actual, String op, dynamic expected) {
    if (actual is num && expected is num) {
      switch (op) {
        case '==':
          return actual == expected;
        case '!=':
          return actual != expected;
        case '>=':
          return actual >= expected;
        case '<=':
          return actual <= expected;
        case '>':
          return actual > expected;
        case '<':
          return actual < expected;
      }
    }
    switch (op) {
      case '==':
        return actual == expected;
      case '!=':
        return actual != expected;
      default:
        return false;
    }
  }

  /// 计算条件表达式在当前状态下的布尔值
  bool evaluate(Condition? condition, GameState state) {
    if (condition == null) return true;
    final p = condition.params;
    final op = (p['op'] as String?) ?? '>=';

    switch (condition.type) {
      case 'always':
        return true;
      case 'never':
        return false;
      case 'all':
        return condition.children.every((c) => evaluate(c, state));
      case 'any':
        return condition.children.any((c) => evaluate(c, state));
      case 'not':
        if (condition.children.isEmpty) return true;
        return !evaluate(condition.children.first, state);
      case 'hasTarget':
        return state.target != null;
      case 'targetIs':
        return state.targetId == p['characterId'];
      case 'location':
        final expected = p['locationId'] ?? p['value'];
        if (expected is List) {
          return expected.map((e) => e.toString()).contains(state.currentLocationId);
        }
        return state.currentLocationId == expected;
      case 'timeSlot':
        final expected = p['value'];
        if (expected is List) {
          return expected.map((e) => (e as num).toInt()).contains(state.timeSlot);
        }
        return _compare(state.timeSlot, (p['op'] as String?) ?? '==', expected);
      case 'day':
        return _compare(state.day, op, p['value']);
      case 'money':
        return _compare(state.money, op, p['value']);
      case 'hasItem':
        final itemId = p['itemId'] as String?;
        if (itemId == null) return false;
        final minCount = (p['count'] as num?)?.toInt() ?? 1;
        return state.hasItem(itemId, minCount);
      case 'eventTriggered':
        final eventId = p['eventId'] as String?;
        final expected = (p['value'] as bool?) ?? true;
        if (eventId == null) return false;
        return state.triggeredEvents.contains(eventId) == expected;
      case 'flag':
        final key = p['key'] as String?;
        if (key == null) return false;
        final actual = state.getFlag(key);
        if (p.containsKey('value')) {
          return _compare(actual, (p['op'] as String?) ?? '==', p['value']);
        }
        return actual != null && actual != false && actual != 0;
      case 'base':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        if (actor == null || key == null) return false;
        final val = actor.hasBase(key) ? actor.getBase(key).current : 0;
        return _compare(val, op, p['value']);
      case 'abl':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        if (actor == null || key == null) return false;
        return _compare(actor.getAbl(key), op, p['value']);
      case 'exp':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        if (actor == null || key == null) return false;
        return _compare(actor.getExp(key), op, p['value']);
      case 'talent':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        if (actor == null || key == null) return false;
        final expected = (p['value'] as bool?) ?? true;
        return actor.hasTalent(key) == expected;
      case 'cflag':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        if (actor == null || key == null) return false;
        final actual = actor.getCFlag(key);
        if (p.containsKey('value')) {
          return _compare(actual, (p['op'] as String?) ?? '==', p['value']);
        }
        return actual != null && actual != false && actual != 0;
      default:
        return false;
    }
  }

  /// 模板文本插值：支持 `{master.name}` `{target.name}` `{day}` `{timeSlot}` `{money}` `{location.name}` 等
  String interpolate(
    String template,
    RuleExecutionHost host, {
    Map<String, String> extraVars = const <String, String>{},
  }) {
    final state = host.state;
    var result = template;
    final vars = <String, String>{
      'master.name': state.master.name,
      'master.callName': state.master.callName,
      'target.name': state.target?.name ?? '同伴',
      'target.callName': state.target?.callName ?? '同伴',
      'day': state.day.toString(),
      'timeSlot': state.timeSlotName,
      'money': state.money.toString(),
      'location.id': state.currentLocationId,
      'location.name': host.resolveLocationName(state.currentLocationId),
      ...extraVars,
    };

    vars.forEach((k, v) {
      result = result.replaceAll('{$k}', v);
    });
    return result;
  }

  /// 顺序执行一组声明式效果
  Future<void> applyEffects(
    List<Effect> effects,
    RuleExecutionHost host, {
    Map<String, String> extraVars = const <String, String>{},
  }) async {
    for (final effect in effects) {
      await applySingle(effect, host, extraVars: extraVars);
    }
  }

  /// 执行单条声明式效果
  Future<void> applySingle(
    Effect effect,
    RuleExecutionHost host, {
    Map<String, String> extraVars = const <String, String>{},
  }) async {
    final state = host.state;
    final p = effect.params;

    switch (effect.type) {
      case 'noop':
        return;
      case 'print':
        final rawText = (p['text'] as String?) ?? '';
        final text = interpolate(rawText, host, extraVars: extraVars);
        final color = EngineColor.parse(p['color'] as String?);
        final bold = (p['bold'] as bool?) ?? false;
        final italic = (p['italic'] as bool?) ?? false;
        host.buffer.printL(text, color, bold, italic);
        return;
      case 'callout':
        final message = interpolate(
          (p['message'] as String?) ?? (p['text'] as String?) ?? '',
          host,
          extraVars: extraVars,
        );
        final rawTitle = p['title'] as String?;
        final title = rawTitle == null
            ? null
            : interpolate(rawTitle, host, extraVars: extraVars);
        final tone = _parseTone(p['tone'] as String?);
        host.buffer.printCallout(message, title: title, tone: tone);
        return;
      case 'modifyBase':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        final delta = (p['delta'] as num?)?.toInt() ?? 0;
        if (actor != null && key != null) {
          actor.getBase(key).modify(delta);
          state.touch();
        }
        return;
      case 'addAbl':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        final delta = (p['delta'] as num?)?.toInt() ?? 1;
        if (actor != null && key != null) {
          actor.addAbl(key, delta);
          state.touch();
        }
        return;
      case 'addExp':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        final delta = (p['delta'] as num?)?.toInt() ?? 1;
        if (actor != null && key != null) {
          actor.addExp(key, delta);
          state.touch();
        }
        return;
      case 'setTalent':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        if (actor != null && key != null) {
          actor.setTalent(key, p['value'] ?? true);
          state.touch();
        }
        return;
      case 'setCFlag':
        final actor = _resolveActor(state, p['actor'] as String?);
        final key = p['key'] as String?;
        if (actor != null && key != null) {
          actor.setCFlag(key, p['value']);
          state.touch();
        }
        return;
      case 'setFlag':
        final key = p['key'] as String?;
        if (key != null) {
          state.setFlag(key, p['value']);
        }
        return;
      case 'addMoney':
        final delta = (p['delta'] as num?)?.toInt() ?? 0;
        state.addMoney(delta);
        return;
      case 'addItem':
        final itemId = p['itemId'] as String?;
        final count = (p['count'] as num?)?.toInt() ?? 1;
        if (itemId != null && count > 0) {
          state.addItem(itemId, count);
          if ((p['silent'] as bool?) != true) {
            host.buffer.printL(
              '获得物品: ${host.resolveItemName(itemId)} ×$count',
              EngineColor.amber,
            );
          }
        }
        return;
      case 'removeItem':
        final itemId = p['itemId'] as String?;
        final count = (p['count'] as num?)?.toInt() ?? 1;
        if (itemId != null && count > 0) {
          state.removeItem(itemId, count);
        }
        return;
      case 'advanceTime':
        final slots = (p['slots'] as num?)?.toInt() ?? 1;
        await host.onAdvanceTime(slots);
        return;
      case 'setLocation':
        final locId = p['locationId'] as String?;
        if (locId != null) {
          await host.onChangeLocation(locId);
        }
        return;
      case 'setTarget':
        state.setTarget(p['characterId'] as String?);
        return;
      case 'if':
        final condMap = p['condition'];
        final cond = condMap is Map
            ? Condition.fromJson(Map<String, dynamic>.from(condMap))
            : null;
        final branchKey = evaluate(cond, state) ? 'then' : 'else';
        final branchList = (p[branchKey] as List<dynamic>?) ?? const <dynamic>[];
        final nested = branchList
            .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        await applyEffects(nested, host, extraVars: extraVars);
        return;
      case 'check':
        final reqJson = p['check'] is Map
            ? Map<String, dynamic>.from(p['check'] as Map)
            : p;
        final request = CheckRequest.fromJson(reqJson);
        final result = host.checks.perform(state, request);
        host.checks.printResult(host.buffer, result);
        final branchKey = result.isSuccess ? 'onSuccess' : 'onFailure';
        final branchList = (p[branchKey] as List<dynamic>?) ?? const <dynamic>[];
        final nested = branchList
            .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        await applyEffects(
          nested,
          host,
          extraVars: <String, String>{
            ...extraVars,
            'check.total': result.total.toString(),
            'check.outcome': result.outcome.label,
          },
        );
        return;
      case 'startScript':
        final scriptId = p['scriptId'] as String?;
        if (scriptId != null) {
          await host.runScriptById(scriptId);
        }
        return;
    }
  }

  CalloutTone _parseTone(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'success':
        return CalloutTone.success;
      case 'warning':
        return CalloutTone.warning;
      case 'danger':
      case 'error':
        return CalloutTone.danger;
      case 'story':
        return CalloutTone.story;
      default:
        return CalloutTone.info;
    }
  }
}
