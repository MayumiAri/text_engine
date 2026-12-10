import 'check_system.dart';
import 'dialogue_log.dart';
import 'era_command.dart';
import 'era_node.dart';
import 'input_request.dart';
import 'text_buffer.dart';
import 'text_span.dart';

/// 节点树执行宿主协议（由 EraEngine 实现，解耦执行器与协调器）
abstract class NodeExecutionHost {
  EraContext get context;
  TextBuffer get buffer;
  CheckSystem get checks;

  Future<dynamic> waitInput({String? prompt});
  Future<InputResponse<T>> readInput<T extends Object>(InputRequest<T> request);
  Future<void> waitAnyKey({String prompt = '点击控制台或按回车继续...'});
  Future<void> waitDelay(Duration duration);

  Future<void> onAdvanceTime(int slots);
  Future<void> onAdvanceMinutes(int minutes);
  Future<void> onSetClock(int hour, int minute);
  Future<void> onChangeLocation(String locationId);

  EraStory? getStory(String storyId);
  Future<void> executeCommandById(int commandId);
  Future<void> pushScene(EraScene scene);
  Future<Object?> presentScene(EraScene scene);
  Never returnSceneResult(Object? result);
  Future<void> popScene({bool clearScreen = true});
  Future<void> replaceScene(EraScene scene);
  Future<void> startNewGame();
  Future<bool> loadFromSlot(String slotId);
  void openSaveDialogFromScene();
  void openLogDialogFromScene();
  void onBeforeRunStory(EraStory story);
  void recordDialogueLog({
    required LogEntryKind kind,
    required String text,
    String? speaker,
    EngineColor? speakerColor,
    String? detail,
  });
}

/// 一次场景渲染产生的按钮输入。键盘仍可以发送裸编号。
class SceneActionInput {
  final int id;
  final Object _scope;

  const SceneActionInput._(this.id, this._scope);
}

/// 场景渲染时自动收集到的按钮路由绑定项
class SceneActionBinding {
  final int inputId;
  final ActionButton button;

  const SceneActionBinding({
    required this.inputId,
    required this.button,
  });
}

/// 场景单次渲染产出的交互路由表与底部快捷栏数据
class SceneRenderSnapshot {
  final Map<int, SceneActionBinding> byId;
  final Map<String, SceneActionBinding> byLabel;
  final List<QuickActionItem> quickActions;
  final Object? _inputScope;

  const SceneRenderSnapshot({
    this.byId = const <int, SceneActionBinding>{},
    this.byLabel = const <String, SceneActionBinding>{},
    this.quickActions = const <QuickActionItem>[],
    Object? inputScope,
  }) : _inputScope = inputScope;

  bool ownsInput(SceneActionInput input) => identical(input._scope, _inputScope);

  SceneActionBinding? matchInput(dynamic input) {
    if (input is SceneActionInput) return ownsInput(input) ? byId[input.id] : null;
    final raw = input.toString().trim();
    final asInt = input is int ? input : int.tryParse(raw);
    if (asInt != null && byId.containsKey(asInt)) {
      return byId[asInt];
    }
    return byLabel[raw];
  }
}

/// 内部控制流信号：用于在 EraStory 图中跨节点跳转
class _JumpSignal {
  final String targetNodeId;
  const _JumpSignal(this.targetNodeId);
}

/// 统一的 Flutter 风格声明式 EraNode 执行与渲染内核。
/// 同一套树模型驱动场景渲染、指令逻辑、条件事件、物品效果与多分支剧情图。
class EraNodeRunner {
  const EraNodeRunner();

  /// 渲染一个声明式场景树至 TextBuffer，并自动为所有 ActionButton 分配编号、注册回调与生成快捷栏。
  SceneRenderSnapshot renderScene(EraScene scene, NodeExecutionHost host) {
    final byId = <int, SceneActionBinding>{};
    final byLabel = <String, SceneActionBinding>{};
    final quickActions = <QuickActionItem>[];
    final usedIds = <int>{};
    final inputScope = Object();
    int nextAutoId = 1;

    // 预扫描显式 commandId，避免自动编号与之冲突
    final rootNode = scene.build(host.context);
    _collectExplicitIds(rootNode, host.context, usedIds);

    int allocateId(int? explicit) {
      if (explicit != null) {
        usedIds.add(explicit);
        return explicit;
      }
      while (usedIds.contains(nextAutoId)) {
        nextAutoId++;
      }
      final allocated = nextAutoId;
      usedIds.add(allocated);
      nextAutoId++;
      return allocated;
    }

    if (scene.clearBeforeRender) {
      host.buffer.clear();
    }

    host.buffer.batch(() {
      _renderSceneNode(
        rootNode,
        host,
        inline: false,
        allocateId: allocateId,
        inputScope: inputScope,
        byId: byId,
        byLabel: byLabel,
        quickActions: quickActions,
      );
    });

    return SceneRenderSnapshot(
      byId: byId,
      byLabel: byLabel,
      quickActions: quickActions,
      inputScope: inputScope,
    );
  }

  void _collectExplicitIds(EraNode node, EraContext ctx, Set<int> out) {
    if (node is StatelessEraNode) {
      _collectExplicitIds(node.build(ctx), ctx, out);
    } else if (node is NodeBuilder) {
      _collectExplicitIds(node.builder(ctx), ctx, out);
    } else if (node is Sequence) {
      for (final child in node.children) {
        _collectExplicitIds(child, ctx, out);
      }
    } else if (node is InlineRow) {
      for (final child in node.children) {
        _collectExplicitIds(child, ctx, out);
      }
    } else if (node is ActionButton && node.commandId != null) {
      out.add(node.commandId!);
    }
  }

  void _renderSceneNode(
    EraNode node,
    NodeExecutionHost host, {
    required bool inline,
    required int Function(int? explicit) allocateId,
    required Object inputScope,
    required Map<int, SceneActionBinding> byId,
    required Map<String, SceneActionBinding> byLabel,
    required List<QuickActionItem> quickActions,
  }) {
    final ctx = host.context;
    final buffer = host.buffer;

    if (node is EmptyNode) return;
    if (node is StatelessEraNode) {
      _renderSceneNode(
        node.build(ctx),
        host,
        inline: inline,
        allocateId: allocateId,
        inputScope: inputScope,
        byId: byId,
        byLabel: byLabel,
        quickActions: quickActions,
      );
      return;
    }
    if (node is NodeBuilder) {
      _renderSceneNode(
        node.builder(ctx),
        host,
        inline: inline,
        allocateId: allocateId,
        inputScope: inputScope,
        byId: byId,
        byLabel: byLabel,
        quickActions: quickActions,
      );
      return;
    }
    if (node is Sequence) {
      for (final child in node.children) {
        _renderSceneNode(
          child,
          host,
          inline: inline,
          allocateId: allocateId,
          inputScope: inputScope,
          byId: byId,
          byLabel: byLabel,
          quickActions: quickActions,
        );
      }
      return;
    }
    if (node is InlineRow) {
      for (final child in node.children) {
        _renderSceneNode(
          child,
          host,
          inline: true,
          allocateId: allocateId,
          inputScope: inputScope,
          byId: byId,
          byLabel: byLabel,
          quickActions: quickActions,
        );
      }
      buffer.lineBreak();
      return;
    }
    if (node is ActionButton) {
      final assignedId = allocateId(node.commandId);
      final input = SceneActionInput._(assignedId, inputScope);
      final displayLabel = node.label.startsWith('[')
          ? node.label
          : '[$assignedId] ${node.label}';
      final binding = SceneActionBinding(inputId: assignedId, button: node);
      byId[assignedId] = binding;
      byLabel[node.label] = binding;

      if (inline || !node.newLine) {
        buffer.printButton(
          displayLabel,
          input,
          color: node.color ?? EngineColor.accent,
          bold: node.bold,
          enabled: node.enabled,
          tooltip: node.subtitle,
        );
      } else {
        buffer.printButtonL(
          displayLabel,
          input,
          color: node.color ?? EngineColor.accent,
          bold: node.bold,
          enabled: node.enabled,
          tooltip: node.subtitle,
        );
      }

      if (node.showInQuickBar) {
        quickActions.add(
          QuickActionItem(
            label: displayLabel,
            inputValue: input,
            category: node.category,
            subtitle: node.subtitle,
            enabled: node.enabled,
            isPrimary: node.isPrimary,
          ),
        );
      }
      return;
    }

    _renderOutputLeaf(node, buffer, inline: inline);
  }

  /// 执行任意交互式 EraNode 树（指令、条件事件、物品效果、剧情节点、按钮回调）
  Future<void> runNode(EraNode node, NodeExecutionHost host) async {
    await _executeNode(node, host, inline: false);
  }

  /// 执行具名 EraStory 多节点剧情图（支持 JumpTo 循环安全跳转）
  Future<void> runStory(EraStory story, NodeExecutionHost host) async {
    host.onBeforeRunStory(story);
    String? currentId = story.startNodeId;
    int safetySteps = 0;
    const maxSteps = 200;

    if (story.title.isNotEmpty) {
      host.recordDialogueLog(
        kind: LogEntryKind.chapter,
        text: '剧情 · ${story.title}',
      );
      host.buffer.drawLine(
        char: '─',
        title: '剧情 · ${story.title}',
        color: EngineColor.amber,
      );
    }

    while (currentId != null && safetySteps < maxSteps) {
      safetySteps++;
      final builder = story.nodes[currentId];
      if (builder == null) break;

      final signal =
          await _executeNode(builder(host.context), host, inline: false);
      currentId = signal?.targetNodeId;
    }

    host.buffer.drawLine(char: '─', color: EngineColor.divider);
  }

  Future<_JumpSignal?> _executeNode(
    EraNode node,
    NodeExecutionHost host, {
    required bool inline,
  }) async {
    final ctx = host.context;
    final buffer = host.buffer;

    if (node is EmptyNode) return null;

    if (node is StatelessEraNode) {
      return _executeNode(node.build(ctx), host, inline: inline);
    }

    if (node is NodeBuilder) {
      return _executeNode(node.builder(ctx), host, inline: inline);
    }

    if (node is Sequence) {
      for (final child in node.children) {
        final signal = await _executeNode(child, host, inline: inline);
        if (signal != null) return signal;
      }
      return null;
    }

    if (node is InlineRow) {
      for (final child in node.children) {
        final signal = await _executeNode(child, host, inline: true);
        if (signal != null) return signal;
      }
      buffer.lineBreak();
      return null;
    }

    if (node is ClearScreen) {
      buffer.clear();
      return null;
    }

    if (node is Mutate) {
      final tx = StateTx(ctx.state);
      node.updater(tx);

      for (final itemEntry in tx.pendingItemNotices) {
        final sep = itemEntry.lastIndexOf(':');
        final itemId = itemEntry.substring(0, sep);
        final count = itemEntry.substring(sep + 1);
        final noticeText = '获得物品: ${ctx.itemName(itemId)} ×$count';
        buffer.printL(noticeText, EngineColor.amber);
        host.recordDialogueLog(
          kind: LogEntryKind.notice,
          detail: '获得物品',
          text: '${ctx.itemName(itemId)} ×$count',
        );
      }

      for (final slots in tx.pendingTimeAdvances) {
        await host.onAdvanceTime(slots);
      }

      for (final mins in tx.pendingMinuteAdvances) {
        await host.onAdvanceMinutes(mins);
      }

      for (final clockSet in tx.pendingClockSets) {
        await host.onSetClock(clockSet.hour, clockSet.minute);
      }

      for (final locId in tx.pendingLocationMoves) {
        await host.onChangeLocation(locId);
      }
      return null;
    }

    if (node is CheckNode) {
      final result = host.checks.perform(ctx.state, node.request);
      if (node.printBreakdown) {
        host.checks.printResult(buffer, result);
      }
      final outcomeText = switch (result.outcome) {
        CheckOutcome.criticalSuccess => '大成功',
        CheckOutcome.success => '成功',
        CheckOutcome.failure => '失败',
        CheckOutcome.criticalFailure => '大失败',
      };
      host.recordDialogueLog(
        kind: LogEntryKind.check,
        detail: '${result.request.label} · $outcomeText',
        text:
            '总计 ${result.total} / 难度 ${result.request.difficulty}（掷骰 ${result.diceTotal}）',
      );
      return _executeNode(node.builder(host.context, result), host,
          inline: false);
    }

    if (node is Menu) {
      final visible = node.options.where((o) => o.when).toList();
      if (visible.isEmpty) return null;
      final group = Object();

      buffer.batch(() {
        if (node.title != null && node.title!.isNotEmpty) {
          buffer.printL(node.title!, EngineColor.brightText, true);
        }
        for (int i = 0; i < visible.length; i++) {
          final opt = visible[i];
          buffer.printBlock(
            ChoiceSpan(
              label: opt.label,
              index: i,
              group: group,
              color: opt.color,
            ),
          );
        }
      });

      MenuOption? picked;
      while (picked == null) {
        final raw = await host.waitInput(prompt: node.prompt);
        final idx = switch (raw) {
          ChoiceSpan choice =>
            identical(choice.group, group) ? choice.index : null,
          int value => value,
          _ => int.tryParse(raw.toString().trim()),
        };
        if (idx != null && idx >= 0 && idx < visible.length) {
          picked = visible[idx];
        } else {
          buffer.printL(
              '请输入有效的选项编号 (0 - ${visible.length - 1})。', EngineColor.crimson);
        }
      }

      // 将阅读锚点对齐到本次选择回显行，确保后续剧情与回复从顶部自然展开
      buffer.markAnchor();
      buffer.printL('▸ ${picked.label}', EngineColor.muted);
      host.recordDialogueLog(
        kind: LogEntryKind.choice,
        text: picked.label,
        detail: node.title,
      );
      return _executeNode(picked.next, host, inline: false);
    }

    if (node is Pause) {
      await host.waitAnyKey(prompt: node.prompt);
      buffer.markAnchor();
      return null;
    }

    if (node is Delay) {
      await host.waitDelay(node.duration);
      return null;
    }

    if (node is ReadInput) {
      buffer.printL(node.request.prompt, EngineColor.brightText, true);
      final next = await node.resolve(ctx, host.readInput);
      return _executeNode(next, host, inline: inline);
    }

    if (node is JumpTo) {
      return _JumpSignal(node.nodeId);
    }

    if (node is RunStory) {
      final story = host.getStory(node.storyId);
      if (story == null) {
        buffer.printL('未找到指定剧情：${node.storyId}', EngineColor.crimson);
        return null;
      }
      await runStory(story, host);
      return null;
    }

    if (node is ExecuteCommandNode) {
      await host.executeCommandById(node.commandId);
      return null;
    }

    if (node is PushScene) {
      await host.pushScene(node.scene);
      return null;
    }

    if (node is PresentScene) {
      final result = await host.presentScene(node.scene);
      return _executeNode(node.resume(ctx, result), host, inline: inline);
    }

    if (node is ReturnSceneResult) {
      host.returnSceneResult(node.result);
    }

    if (node is PopScene) {
      await host.popScene(clearScreen: node.clearScreen);
      return null;
    }

    if (node is ReplaceScene) {
      await host.replaceScene(node.scene);
      return null;
    }

    if (node is StartNewGameNode) {
      await host.startNewGame();
      return null;
    }

    if (node is LoadSlotNode) {
      final ok = await host.loadFromSlot(node.slotId);
      if (!ok) {
        buffer.printL('存档 [${node.slotId}] 读取失败或为空。', EngineColor.crimson);
      }
      return null;
    }

    if (node is OpenSaveDialogNode) {
      host.openSaveDialogFromScene();
      return null;
    }

    if (node is OpenLogDialogNode) {
      host.openLogDialogFromScene();
      return null;
    }

    _recordNarrativeLeaf(node, host);
    _renderOutputLeaf(node, buffer, inline: inline);
    return null;
  }

  /// 仅在执行叙事节点（而非渲染主场景/菜单场景）时记录结构化剧情回看日志。
  void _recordNarrativeLeaf(EraNode node, NodeExecutionHost host) {
    if (node is Say) {
      host.recordDialogueLog(
        kind: LogEntryKind.dialogue,
        speaker: node.speaker,
        speakerColor: node.speakerColor,
        text: node.text,
      );
    } else if (node is Narrate) {
      final trimmed = node.text.trim();
      if (trimmed.isNotEmpty && trimmed != '·') {
        host.recordDialogueLog(
          kind: LogEntryKind.narration,
          text: trimmed,
        );
      }
    } else if (node is Notice) {
      host.recordDialogueLog(
        kind: LogEntryKind.notice,
        detail: node.title,
        text: node.message,
      );
    }
  }

  void _renderOutputLeaf(EraNode node, TextBuffer buffer,
      {required bool inline}) {
    if (node is SpacerLine) {
      buffer.lineBreak();
    } else if (node is Narrate) {
      if (inline || !node.newLine) {
        buffer.print(
          node.text,
          color: node.color,
          bold: node.bold,
          italic: node.italic,
        );
      } else {
        buffer.printL(node.text, node.color, node.bold, node.italic);
      }
    } else if (node is Say) {
      buffer.printBlock(
        DialogueSpan(
          speaker: node.speaker,
          text: node.text,
          speakerColor: node.speakerColor,
          color: node.color,
          bold: node.bold,
        ),
      );
    } else if (node is Heading) {
      buffer.printHeader(node.title,
          subtitle: node.subtitle, color: node.color);
    } else if (node is RuleLine) {
      buffer.drawLine(
        char: node.char,
        count: node.count,
        color: node.color,
        title: node.title,
      );
    } else if (node is Notice) {
      buffer.printCallout(node.message, title: node.title, tone: node.tone);
    } else if (node is Meter) {
      buffer.printBarL(
        label: node.label,
        current: node.current,
        max: node.max,
        length: node.length,
        filledColor: node.filledColor,
        showValues: node.showValues,
      );
    }
  }
}
