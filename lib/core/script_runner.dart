import 'check_system.dart';
import 'rule_engine.dart';
import 'text_span.dart';

/// 剧本选项定义
class StoryChoice {
  final String label;
  final String? nextNodeId;
  final Condition? condition;
  final List<Effect> effects;
  final EngineColor? color;

  const StoryChoice({
    required this.label,
    this.nextNodeId,
    this.condition,
    this.effects = const <Effect>[],
    this.color,
  });

  factory StoryChoice.fromJson(Map<String, dynamic> json) {
    final rawEffects = (json['effects'] as List<dynamic>?) ?? const <dynamic>[];
    return StoryChoice(
      label: json['label'] as String,
      nextNodeId: json['next'] as String? ?? json['nextNodeId'] as String?,
      condition: json['condition'] is Map
          ? Condition.fromJson(Map<String, dynamic>.from(json['condition'] as Map))
          : null,
      effects: rawEffects
          .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      color: EngineColor.parse(json['color'] as String?),
    );
  }
}

/// 剧本节点内的检定分支配置
class StoryNodeCheck {
  final CheckRequest request;
  final String? successNodeId;
  final String? failureNodeId;
  final List<Effect> onSuccessEffects;
  final List<Effect> onFailureEffects;

  const StoryNodeCheck({
    required this.request,
    this.successNodeId,
    this.failureNodeId,
    this.onSuccessEffects = const <Effect>[],
    this.onFailureEffects = const <Effect>[],
  });

  factory StoryNodeCheck.fromJson(Map<String, dynamic> json) {
    final rawSuccess = (json['onSuccess'] as List<dynamic>?) ?? const <dynamic>[];
    final rawFailure = (json['onFailure'] as List<dynamic>?) ?? const <dynamic>[];
    return StoryNodeCheck(
      request: CheckRequest.fromJson(json),
      successNodeId: json['successNode'] as String? ?? json['successNodeId'] as String?,
      failureNodeId: json['failureNode'] as String? ?? json['failureNodeId'] as String?,
      onSuccessEffects: rawSuccess
          .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      onFailureEffects: rawFailure
          .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

/// 剧本中的单条输出文本行
class StoryLine {
  final String text;
  final String? speaker;
  final EngineColor? color;
  final bool bold;

  const StoryLine({
    required this.text,
    this.speaker,
    this.color,
    this.bold = false,
  });

  factory StoryLine.fromDynamic(dynamic raw) {
    if (raw is String) {
      return StoryLine(text: raw);
    }
    final map = Map<String, dynamic>.from(raw as Map);
    return StoryLine(
      text: (map['text'] as String?) ?? '',
      speaker: map['speaker'] as String?,
      color: EngineColor.parse(map['color'] as String?),
      bold: (map['bold'] as bool?) ?? false,
    );
  }
}

/// 剧情剧本节点
class StoryNode {
  final String id;
  final String? title;
  final List<StoryLine> lines;
  final List<Effect> effects;
  final StoryNodeCheck? check;
  final List<StoryChoice> choices;
  final String? nextNodeId;
  final bool waitForKey;

  const StoryNode({
    required this.id,
    this.title,
    this.lines = const <StoryLine>[],
    this.effects = const <Effect>[],
    this.check,
    this.choices = const <StoryChoice>[],
    this.nextNodeId,
    this.waitForKey = false,
  });

  factory StoryNode.fromJson(Map<String, dynamic> json) {
    final rawLines = (json['lines'] as List<dynamic>?) ?? const <dynamic>[];
    final rawEffects = (json['effects'] as List<dynamic>?) ?? const <dynamic>[];
    final rawChoices = (json['choices'] as List<dynamic>?) ?? const <dynamic>[];

    return StoryNode(
      id: json['id'] as String,
      title: json['title'] as String?,
      lines: rawLines.map(StoryLine.fromDynamic).toList(),
      effects: rawEffects
          .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      check: json['check'] is Map
          ? StoryNodeCheck.fromJson(Map<String, dynamic>.from(json['check'] as Map))
          : null,
      choices: rawChoices
          .map((c) => StoryChoice.fromJson(Map<String, dynamic>.from(c as Map)))
          .toList(),
      nextNodeId: json['next'] as String? ?? json['nextNodeId'] as String?,
      waitForKey: (json['waitForKey'] as bool?) ?? false,
    );
  }
}

/// 分支剧情剧本（可完全由 JSON 定义并在任意指令或条件事件中调用）
class StoryScript {
  final String id;
  final String title;
  final String startNodeId;
  final Map<String, StoryNode> nodes;

  const StoryScript({
    required this.id,
    required this.title,
    required this.startNodeId,
    required this.nodes,
  });

  factory StoryScript.fromJson(Map<String, dynamic> json) {
    final rawNodes = (json['nodes'] as List<dynamic>?) ?? const <dynamic>[];
    final nodeMap = <String, StoryNode>{};
    for (final raw in rawNodes) {
      final node = StoryNode.fromJson(Map<String, dynamic>.from(raw as Map));
      nodeMap[node.id] = node;
    }
    final fallbackStart = nodeMap.isNotEmpty ? nodeMap.keys.first : 'start';
    return StoryScript(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? (json['id'] as String),
      startNodeId: (json['startNodeId'] as String?) ??
          (json['start'] as String?) ??
          fallbackStart,
      nodes: nodeMap,
    );
  }
}

/// 剧本交互宿主接口
abstract class ScriptRunnerHost implements RuleExecutionHost {
  Future<dynamic> waitInput({String? prompt});
  Future<void> waitAnyKey({String prompt = '点击或按回车继续...'});
}

/// 分支剧情执行器
class ScriptRunner {
  final RuleEngine _rules;

  const ScriptRunner(this._rules);

  /// 运行指定剧本直至结束节点（支持循环保护，避免死循环）
  Future<void> run(StoryScript script, ScriptRunnerHost host) async {
    String? currentId = script.startNodeId;
    int safetySteps = 0;
    const maxSteps = 200;

    if (script.title.isNotEmpty) {
      host.buffer.drawLine(char: '─', title: '剧情 · ${script.title}', color: EngineColor.amber);
    }

    while (currentId != null && safetySteps < maxSteps) {
      safetySteps++;
      final node = script.nodes[currentId];
      if (node == null) break;

      if (node.title != null && node.title!.isNotEmpty) {
        host.buffer.printL(
          _rules.interpolate(node.title!, host),
          EngineColor.amber,
          true,
        );
      }

      for (final line in node.lines) {
        final content = _rules.interpolate(line.text, host);
        if (line.speaker != null && line.speaker!.isNotEmpty) {
          final speaker = _rules.interpolate(line.speaker!, host);
          host.buffer.batch(() {
            host.buffer.print('「$speaker」 ', color: EngineColor.accent, bold: true);
            host.buffer.printL(content, line.color, line.bold);
          });
        } else {
          host.buffer.printL(content, line.color, line.bold);
        }
      }

      if (node.effects.isNotEmpty) {
        await _rules.applyEffects(node.effects, host);
      }

      // 优先处理属性检定分支
      if (node.check != null) {
        final checkSpec = node.check!;
        final result = host.checks.perform(host.state, checkSpec.request);
        host.checks.printResult(host.buffer, result);
        if (result.isSuccess) {
          await _rules.applyEffects(checkSpec.onSuccessEffects, host);
          currentId = checkSpec.successNodeId ?? node.nextNodeId;
        } else {
          await _rules.applyEffects(checkSpec.onFailureEffects, host);
          currentId = checkSpec.failureNodeId ?? node.nextNodeId;
        }
        continue;
      }

      // 处理交互分支选项
      final visibleChoices = node.choices
          .where((c) => _rules.evaluate(c.condition, host.state))
          .toList();

      if (visibleChoices.isNotEmpty) {
        host.buffer.lineBreak();
        host.buffer.batch(() {
          for (int i = 0; i < visibleChoices.length; i++) {
            final c = visibleChoices[i];
            final label = _rules.interpolate(c.label, host);
            host.buffer.printButtonL(
              '[$i] $label',
              i,
              color: c.color ?? EngineColor.accent,
            );
          }
        });

        StoryChoice? picked;
        while (picked == null) {
          final rawInput = await host.waitInput(prompt: '请选择剧情选项编号');
          final idx = rawInput is int ? rawInput : int.tryParse(rawInput.toString());
          if (idx != null && idx >= 0 && idx < visibleChoices.length) {
            picked = visibleChoices[idx];
          } else {
            host.buffer.printL('请输入有效的选项编号 (0 - ${visibleChoices.length - 1})。', EngineColor.crimson);
          }
        }

        host.buffer.printL(
          '▸ ${_rules.interpolate(picked.label, host)}',
          EngineColor.muted,
        );
        if (picked.effects.isNotEmpty) {
          await _rules.applyEffects(picked.effects, host);
        }
        currentId = picked.nextNodeId;
        continue;
      }

      if (node.waitForKey) {
        await host.waitAnyKey();
      }

      currentId = node.nextNodeId;
    }

    host.buffer.drawLine(char: '─', color: EngineColor.divider);
  }
}
