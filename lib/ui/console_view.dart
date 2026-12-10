import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/engine.dart';
import '../core/era_node.dart';
import '../core/input_request.dart';
import '../core/node_runner.dart';
import '../core/text_buffer.dart';
import '../core/text_span.dart';
import '../core/ui_config.dart';
import 'fluent_motion.dart';
import 'theme.dart';

/// 现代 ERA 文字控制台视图：
/// 顶部/主体为富文本终端流（支持语义阅读锚点精准对齐），下方集成分类快捷指令栏与经典命令行编号输入框。
/// 在移动窄屏模式下自动切换为拇指优先的底部交互区与自适应数值进度条，确保零横向溢出。
class ConsoleView extends StatefulWidget {
  final EraEngine engine;
  final bool isCompact;
  final VoidCallback? onOpenStatusDrawer;
  final VoidCallback? onOpenSaveDialog;
  final VoidCallback? onOpenLogDialog;

  const ConsoleView({
    super.key,
    required this.engine,
    this.isCompact = false,
    this.onOpenStatusDrawer,
    this.onOpenSaveDialog,
    this.onOpenLogDialog,
  });

  @override
  State<ConsoleView> createState() => _ConsoleViewState();
}

class _ConsoleViewState extends State<ConsoleView>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final GlobalKey _anchorLineKey = GlobalKey();
  late final AnimationController _sceneMotion;
  late final Animation<double> _sceneProgress;
  String? _sceneId;
  bool _disableMotion = false;
  InputPrompt? _shownTypedInput;

  String _selectedCategory = '全部';
  bool? _quickActionsExpanded;
  int _lastAppliedScrollRevision = -1;
  bool _showScrollToBottom = false;

  @override
  void initState() {
    super.initState();
    _sceneId = widget.engine.currentScene?.id;
    _shownTypedInput = widget.engine.activeInput;
    _sceneMotion = AnimationController(
      vsync: this,
      duration: FluentMotion.content,
      value: 1,
    );
    _sceneProgress =
        _sceneMotion.drive(CurveTween(curve: FluentMotion.enterCurve));
    _scrollController.addListener(_updateScrollToBottomVisibility);
    widget.engine.buffer.addListener(_onBufferChanged);
    widget.engine.addListener(_onEngineChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableMotion = MediaQuery.disableAnimationsOf(context);
    if (_disableMotion && _sceneMotion.isAnimating) _sceneMotion.value = 1;
  }

  @override
  void didUpdateWidget(covariant ConsoleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.buffer.removeListener(_onBufferChanged);
      oldWidget.engine.removeListener(_onEngineChanged);
      widget.engine.buffer.addListener(_onBufferChanged);
      widget.engine.addListener(_onEngineChanged);
      _sceneId = widget.engine.currentScene?.id;
      _shownTypedInput = widget.engine.activeInput;
      _sceneMotion.value = 1;
      _lastAppliedScrollRevision = -1;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollToBottomVisibility);
    widget.engine.buffer.removeListener(_onBufferChanged);
    widget.engine.removeListener(_onEngineChanged);
    _sceneMotion.dispose();
    _scrollController.dispose();
    _inputController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _updateScrollToBottomVisibility() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final shouldShow =
        pos.maxScrollExtent > 120 && (pos.maxScrollExtent - pos.pixels) > 120;
    if (shouldShow != _showScrollToBottom) {
      setState(() => _showScrollToBottom = shouldShow);
    }
  }

  void _onBufferChanged() {
    if (!mounted) return;
    setState(() {});
    _applySmartScroll();
  }

  void _onEngineChanged() {
    if (!mounted) return;
    final input = widget.engine.activeInput;
    if (!identical(input, _shownTypedInput)) {
      if (_shownTypedInput != null) _inputController.clear();
      _shownTypedInput = input;
    }
    final nextSceneId = widget.engine.currentScene?.id;
    if (nextSceneId != null && nextSceneId != _sceneId) {
      if (!_disableMotion) _sceneMotion.forward(from: 0);
      _sceneId = nextSceneId;
    }
    setState(() {});
  }

  void _applySmartScroll() {
    final policy = widget.engine.registry.uiConfig.scrollPolicy;
    final directive = widget.engine.buffer.scrollDirective;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      if (policy == ConsoleScrollPolicy.alwaysBottom) {
        _lastAppliedScrollRevision = directive.revision;
        _scrollToBottom();
        return;
      }

      // smartAnchor / pauseBeforeHub：仅在产生新的语义滚动指令时定位视口，
      // 防止随后追加的 MainHubScene 把刚触发的剧情/选项对话挤出可视区。
      if (directive.revision == _lastAppliedScrollRevision) {
        _updateScrollToBottomVisibility();
        return;
      }
      _lastAppliedScrollRevision = directive.revision;

      switch (directive.mode) {
        case ScrollMode.top:
          _scrollController.jumpTo(0.0);
        case ScrollMode.anchor:
          final anchorCtx = _anchorLineKey.currentContext;
          if (anchorCtx != null) {
            Scrollable.ensureVisible(
              anchorCtx,
              alignment: 0.04,
              duration: _disableMotion ? Duration.zero : FluentMotion.retreat,
              curve: Curves.easeOutCubic,
            );
          } else {
            _scrollController.jumpTo(0.0);
          }
        case ScrollMode.bottom:
          _scrollToBottom();
      }
      _updateScrollToBottomVisibility();
    });
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    final bottom = _scrollController.position.maxScrollExtent;
    if (_disableMotion) {
      _scrollController.jumpTo(bottom);
      return;
    }
    _scrollController.animateTo(
      bottom,
      duration: FluentMotion.retreat,
      curve: Curves.easeOutCubic,
    );
  }

  void _submitInput(String raw, InputPrompt? prompt) {
    if (prompt != null) {
      widget.engine.submitTypedInput(prompt, raw);
      return;
    }
    if (widget.engine.activeInput != null) return;
    final trimmed = raw.trim();
    if (widget.engine.isWaitingAnyKey) {
      _inputController.clear();
      widget.engine.sendInput('__continue__');
      return;
    }
    if (trimmed.isEmpty) return;
    _inputController.clear();
    final parsed = int.tryParse(trimmed);
    widget.engine.sendInput(parsed ?? trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.engine.buffer.lines;
    final engine = widget.engine;
    final quickActions = engine.isWaitingSceneInput
        ? engine.getCurrentQuickActions()
        : const <QuickActionItem>[];
    final activeChoiceGroup =
        engine.waitMode == InputWaitMode.choice && !engine.isWaitingSceneInput
            ? lines.reversed
                .expand((line) => line.reversed)
                .whereType<ChoiceSpan>()
                .firstOrNull
                ?.group
            : null;
    final categories = _extractCategories(quickActions);
    final activeCategory =
        categories.contains(_selectedCategory) ? _selectedCategory : '全部';
    final filteredActions = activeCategory == '全部'
        ? quickActions
        : quickActions.where((a) => a.category == activeCategory).toList();

    final directive = widget.engine.buffer.scrollDirective;
    final anchorIndex =
        directive.mode == ScrollMode.anchor ? directive.anchorLineIndex : -1;

    return ColoredBox(
      color: ConsolePalette.canvas,
      child: Column(
        children: [
          // 1. 富文本终端滚动流（支持像素级精准阅读锚点对齐与跨行文本复制）
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: MouseRegion(
                    cursor: widget.engine.isWaitingAnyKey
                        ? SystemMouseCursors.click
                        : MouseCursor.defer,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: widget.engine.isWaitingAnyKey
                          ? () => widget.engine.sendInput('__continue__')
                          : null,
                      child: FluentMotion.reveal(
                        _sceneProgress,
                        SelectionArea(
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            padding: EdgeInsets.symmetric(
                              horizontal: widget.isCompact ? 16 : 32,
                              vertical: widget.isCompact ? 18 : 28,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (int i = 0; i < lines.length; i++)
                                  i == anchorIndex
                                      ? KeyedSubtree(
                                          key: _anchorLineKey,
                                          child: _buildLine(
                                              lines[i], activeChoiceGroup),
                                        )
                                      : _buildLine(lines[i], activeChoiceGroup),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_showScrollToBottom)
                  Positioned(
                    right: widget.isCompact ? 12 : 20,
                    bottom: 12,
                    child: Material(
                      color: ConsolePalette.panelElevated,
                      borderRadius: BorderRadius.circular(6),
                      child: InkWell(
                        mouseCursor: SystemMouseCursors.click,
                        onTap: _scrollToBottom,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: ConsolePalette.border),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.south,
                                size: 13,
                                color: ConsolePalette.accent,
                              ),
                              SizedBox(width: 4),
                              Text(
                                '回到底部',
                                style: TextStyle(
                                  color: ConsolePalette.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 2. 等待按键继续提示条（仅在 waitAnyKey 模式下出现）
          if (widget.engine.isWaitingAnyKey)
            Material(
              color: ConsolePalette.panelElevated,
              child: InkWell(
                mouseCursor: SystemMouseCursors.click,
                onTap: () => widget.engine.sendInput('__continue__'),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isCompact ? 16 : 20,
                    vertical: widget.isCompact ? 13 : 10,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: ConsolePalette.border),
                    ),
                  ),
                  child: Text(
                    '${widget.engine.inputPrompt}（点击此处或按回车）',
                    style: const TextStyle(
                      color: ConsolePalette.accent,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),

          _buildCommandDock(
            prompt: engine.activeInput,
            hasChoices: activeChoiceGroup != null,
            quickActions: filteredActions,
            categories: categories,
            activeCategory: activeCategory,
          ),
        ],
      ),
    );
  }

  Widget _buildCommandDock({
    required InputPrompt? prompt,
    required bool hasChoices,
    required List<QuickActionItem> quickActions,
    required List<String> categories,
    required String activeCategory,
  }) {
    final engine = widget.engine;
    final compact = widget.isCompact;
    final hasActions = quickActions.isNotEmpty;
    final expanded = hasActions && (_quickActionsExpanded ?? compact);
    final hint = prompt?.text ??
        (engine.isWaitingAnyKey
            ? '按 Enter 继续'
            : hasChoices
                ? '输入选项编号'
                : '输入行动编号或指令');
    final utilityStyle = TextButton.styleFrom(
      foregroundColor: ConsolePalette.textBody,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, 40),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ConsolePalette.panel,
        border: Border(top: BorderSide(color: ConsolePalette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding:
              EdgeInsets.fromLTRB(compact ? 10 : 16, 6, compact ? 10 : 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (expanded)
                TweenAnimationBuilder<double>(
                  duration:
                      FluentMotion.durationOf(context, FluentMotion.content),
                  curve: FluentMotion.enterCurve,
                  tween: Tween(begin: 0, end: 1),
                  builder: (context, progress, child) => Opacity(
                    opacity: progress,
                    child: child,
                  ),
                  child: _buildQuickActions(
                      categories, activeCategory, quickActions),
                ),
              if (prompt != null) _buildInputTools(prompt),
              Row(
                children: [
                  if (hasActions)
                    IconButton(
                      style: IconButton.styleFrom(
                        foregroundColor: expanded
                            ? ConsolePalette.accent
                            : ConsolePalette.textMuted,
                        backgroundColor: expanded
                            ? ConsolePalette.accentSurface
                            : Colors.transparent,
                        minimumSize: Size(compact ? 36 : 40, 40),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      tooltip: expanded ? '收起快捷行动' : '展开快捷行动',
                      onPressed: () =>
                          setState(() => _quickActionsExpanded = !expanded),
                      icon: Icon(
                          expanded
                              ? Icons.grid_view_rounded
                              : Icons.grid_view_outlined,
                          size: 19),
                    ),
                  if (hasActions) const SizedBox(width: 6),
                  Expanded(
                    key: const ValueKey('command-composer'),
                    child: ListenableBuilder(
                      listenable: _inputFocusNode,
                      builder: (context, child) => DecoratedBox(
                        decoration: BoxDecoration(
                          color: ConsolePalette.canvas,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: _inputFocusNode.hasFocus
                                ? ConsolePalette.accent
                                : ConsolePalette.border,
                          ),
                        ),
                        child: child,
                      ),
                      child: Row(
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(left: 10),
                            child: Icon(Icons.chevron_right_rounded,
                                size: 18, color: ConsolePalette.accent),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _inputController,
                              focusNode: _inputFocusNode,
                              keyboardType: prompt?.kind == InputKind.integer
                                  ? const TextInputType.numberWithOptions(
                                      signed: true)
                                  : TextInputType.text,
                              textInputAction: TextInputAction.send,
                              style: const TextStyle(
                                color: ConsolePalette.textPrimary,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText: hint,
                                hintStyle: const TextStyle(
                                  color: ConsolePalette.textMuted,
                                  fontSize: 13,
                                ),
                                isDense: true,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding:
                                    const EdgeInsets.fromLTRB(4, 10, 4, 10),
                              ),
                              onEditingComplete: () {},
                              onSubmitted: (raw) => _submitInput(raw, prompt),
                            ),
                          ),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _inputController,
                            builder: (context, value, _) {
                              final canSend = engine.isWaitingInput &&
                                  (value.text.trim().isNotEmpty ||
                                      engine.isWaitingAnyKey ||
                                      prompt != null);
                              return Padding(
                                padding: const EdgeInsets.all(4),
                                child: Tooltip(
                                  message: 'Enter',
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      foregroundColor: ConsolePalette.canvas,
                                      backgroundColor: ConsolePalette.accent,
                                      disabledForegroundColor:
                                          ConsolePalette.textMuted,
                                      disabledBackgroundColor:
                                          ConsolePalette.panel,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                      minimumSize: const Size(34, 32),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                    onPressed: canSend
                                        ? () => _submitInput(
                                            _inputController.text, prompt)
                                        : null,
                                    child: const Text('发送',
                                        style: TextStyle(fontSize: 12)),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (compact && widget.onOpenStatusDrawer != null) ...[
                    const SizedBox(width: 4),
                    TextButton(
                      style: utilityStyle,
                      onPressed: widget.onOpenStatusDrawer,
                      child: const Text('状态'),
                    ),
                  ],
                  if (compact && widget.onOpenLogDialog != null)
                    TextButton(
                      style: utilityStyle,
                      onPressed: widget.onOpenLogDialog,
                      child: const Text('回看'),
                    ),
                  if (compact && widget.onOpenSaveDialog != null)
                    TextButton(
                      style: utilityStyle,
                      onPressed: widget.onOpenSaveDialog,
                      child: const Text('存档'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputTools(InputPrompt prompt) {
    final timeout = prompt.timeout;
    final fallback = prompt.defaultLabel;
    if (timeout == null && fallback == null && !prompt.allowCancel) {
      return const SizedBox.shrink();
    }
    return ColoredBox(
      color: ConsolePalette.panel,
      child: Column(
        children: [
          if (timeout != null)
            TweenAnimationBuilder<double>(
              key: ObjectKey(prompt),
              duration: timeout,
              tween: Tween(begin: 1, end: 0),
              builder: (context, progress, child) => LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                semanticsLabel: '输入剩余时间',
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 10, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      if (timeout != null)
                        '限时 ${timeout.inMilliseconds / 1000} 秒',
                      if (fallback != null) '直接回车使用默认值：$fallback',
                    ].join(' · '),
                    style: const TextStyle(
                        fontSize: 12, color: ConsolePalette.textMuted),
                  ),
                ),
                if (prompt.allowCancel)
                  TextButton(
                    onPressed: () => widget.engine.cancelTypedInput(prompt),
                    child: const Text('取消输入'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<String> _extractCategories(List<QuickActionItem> actions) {
    final set = <String>{'全部'};
    for (final a in actions) {
      if (a.category.isNotEmpty) set.add(a.category);
    }
    return set.toList();
  }

  Widget _buildQuickActions(
    List<String> categories,
    String activeCategory,
    List<QuickActionItem> filteredActions,
  ) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 4,
              children: [
                for (final category in categories)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: category == activeCategory
                          ? ConsolePalette.accent
                          : ConsolePalette.textMuted,
                      backgroundColor: category == activeCategory
                          ? ConsolePalette.accentSurface
                          : null,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () =>
                        setState(() => _selectedCategory = category),
                    child: Text(category, style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 102),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final action in filteredActions)
                      _quickActionButton(action),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActionButton(QuickActionItem action) {
    final button = OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: ConsolePalette.textPrimary,
        disabledForegroundColor: ConsolePalette.textMuted,
        disabledBackgroundColor: ConsolePalette.canvas,
        backgroundColor: action.isPrimary
            ? ConsolePalette.accentSurface
            : ConsolePalette.panelElevated,
        side: const BorderSide(color: ConsolePalette.border),
        minimumSize: Size(0, widget.isCompact ? 40 : 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: action.enabled
          ? () => widget.engine.sendInput(action.inputValue)
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!action.enabled) ...[
            const Icon(Icons.lock_outline_rounded, size: 13),
            const SizedBox(width: 5),
          ],
          Flexible(
              child: Text(action.label,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
    final subtitle = action.subtitle;
    return subtitle == null || subtitle.isEmpty
        ? button
        : Tooltip(message: subtitle, child: button);
  }

  Widget _buildLine(List<EngineSpan> line, Object? activeChoiceGroup) {
    if (line.isEmpty) {
      return const SizedBox(height: 10);
    }

    // 结构化片段独占整行，保留正文和操作之间的视觉层次。
    if (line.length == 1 &&
        (line.first is DividerSpan ||
            line.first is CalloutSpan ||
            line.first is BarSpan ||
            line.first is HeadingSpan ||
            line.first is DialogueSpan ||
            line.first is ChoiceSpan)) {
      return Padding(
        padding:
            EdgeInsets.symmetric(vertical: line.first is BarSpan ? 3.5 : 6),
        child: _buildSpan(line.first, activeChoiceGroup),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        children:
            line.map((span) => _buildSpan(span, activeChoiceGroup)).toList(),
      ),
    );
  }

  Widget _buildSpan(EngineSpan span, Object? activeChoiceGroup) {
    const defaultStyle = TextStyle(
      color: ConsolePalette.textBody,
      fontSize: 15,
      height: 1.7,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    if (span is PlainTextSpan) {
      final s = span.style;
      return Text(
        span.text,
        style: defaultStyle.copyWith(
          color: ConsolePalette.fromEngineColor(s?.color),
          backgroundColor: s?.backgroundColor != null
              ? ConsolePalette.fromEngineColor(s!.backgroundColor)
              : null,
          fontWeight: (s?.bold ?? false) ? FontWeight.w600 : FontWeight.w400,
          fontStyle: (s?.italic ?? false) ? FontStyle.italic : FontStyle.normal,
          fontSize: s?.fontSize,
        ),
      );
    }

    if (span is HeadingSpan) return _buildHeading(span);
    if (span is DialogueSpan) return _buildDialogue(span);
    if (span is ChoiceSpan) {
      return _buildChoice(span,
          active: identical(span.group, activeChoiceGroup));
    }

    if (span is ButtonSpan) {
      final value = span.value;
      final enabled = span.enabled &&
          activeChoiceGroup == null &&
          widget.engine.activeInput == null &&
          (value is! SceneActionInput ||
              widget.engine.canSubmitSceneAction(value));
      final fg = enabled
          ? ConsolePalette.fromEngineColor(
              span.style?.color,
              fallback: ConsolePalette.accent,
            )
          : ConsolePalette.textMuted;

      final btn = InkWell(
        mouseCursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onTap: enabled ? () => widget.engine.sendInput(span.value) : null,
        hoverColor: ConsolePalette.panelElevated,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCompact ? 10 : 8,
            vertical: widget.isCompact ? 6 : 3,
          ),
          margin: const EdgeInsets.only(right: 8, top: 2, bottom: 2),
          decoration: BoxDecoration(
            color: enabled ? ConsolePalette.panel : ConsolePalette.canvas,
            border: Border.all(
              color: enabled
                  ? ConsolePalette.border
                  : ConsolePalette.border.withValues(alpha: 0.45),
            ),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!span.enabled && span.tooltip?.isNotEmpty == true) ...[
                Icon(Icons.lock_outline_rounded, color: fg, size: 13),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  span.text,
                  style: defaultStyle.copyWith(
                    color: fg,
                    fontSize: 14,
                    fontWeight: (span.style?.bold ?? false)
                        ? FontWeight.w600
                        : FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      if (span.tooltip != null && span.tooltip!.isNotEmpty) {
        return Tooltip(message: span.tooltip!, child: btn);
      }
      return btn;
    }

    if (span is BarSpan) {
      return _buildBarSpan(span, defaultStyle);
    }

    if (span is DividerSpan) {
      final lineColor = ConsolePalette.fromEngineColor(
        span.color,
        fallback: ConsolePalette.border,
      );
      if (span.title != null && span.title!.isNotEmpty) {
        return Row(
          children: [
            Expanded(child: Divider(color: lineColor, thickness: 1, height: 1)),
            Flexible(
              flex: 8,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  span.title!,
                  textAlign: TextAlign.center,
                  style: defaultStyle.copyWith(
                    color: ConsolePalette.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            Expanded(child: Divider(color: lineColor, thickness: 1, height: 1)),
          ],
        );
      }
      return Divider(color: lineColor, thickness: 1, height: 1);
    }

    if (span is CalloutSpan) {
      final toneColor = ConsolePalette.calloutAccent(span.tone);
      final badgeLabel = span.title ?? ConsolePalette.calloutPrefix(span.tone);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: ConsolePalette.panel,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: ConsolePalette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              badgeLabel,
              style: defaultStyle.copyWith(
                color: toneColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              span.message,
              style: defaultStyle.copyWith(
                color: ConsolePalette.textPrimary,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    if (span is LineBreakSpan) {
      return const SizedBox(width: double.infinity, height: 4);
    }

    return const SizedBox.shrink();
  }

  Widget _buildHeading(HeadingSpan span) {
    final subtitle = span.subtitle;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              span.title,
              style: TextStyle(
                color: ConsolePalette.fromEngineColor(
                  span.color,
                  fallback: ConsolePalette.textPrimary,
                ),
                fontSize: widget.isCompact ? 23 : 28,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
            if (subtitle != null && subtitle.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: ConsolePalette.textMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDialogue(DialogueSpan span) {
    final speakerColor = ConsolePalette.fromEngineColor(
      span.speakerColor,
      fallback: ConsolePalette.accent,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          speakerColor.withValues(alpha: 0.06),
          ConsolePalette.panelElevated,
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: ConsolePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            span.speaker,
            style: TextStyle(
              color: speakerColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            span.text,
            style: TextStyle(
              color: ConsolePalette.fromEngineColor(span.color),
              fontSize: 16,
              height: 1.65,
              fontWeight: span.bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChoice(ChoiceSpan span, {required bool active}) {
    final accent = ConsolePalette.fromEngineColor(
      span.color,
      fallback: ConsolePalette.accent,
    );
    return OutlinedButton(
      onPressed: active ? () => widget.engine.sendInput(span) : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: ConsolePalette.textPrimary,
        disabledForegroundColor: ConsolePalette.textMuted,
        backgroundColor: ConsolePalette.panelElevated,
        disabledBackgroundColor: ConsolePalette.panel,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ).copyWith(
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return const BorderSide(color: ConsolePalette.accent, width: 2);
          }
          return const BorderSide(color: ConsolePalette.border);
        }),
      ),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color:
                  active ? ConsolePalette.accentSurface : ConsolePalette.canvas,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              child: Text(
                span.index.toString(),
                style: TextStyle(
                  color: active ? accent : ConsolePalette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              span.label,
              style: const TextStyle(fontSize: 14, height: 1.45),
            ),
          ),
          if (active) ...[
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 17, color: accent),
          ],
        ],
      ),
    );
  }

  Widget _buildBarSpan(BarSpan span, TextStyle defaultStyle) {
    final ratio =
        span.max > 0 ? (span.current / span.max).clamp(0.0, 1.0) : 0.0;
    final width = (200.0 + span.length * 14).clamp(280.0, 560.0);

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                span.label,
                style: defaultStyle.copyWith(
                  color: ConsolePalette.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                borderRadius: const BorderRadius.all(Radius.circular(4)),
                backgroundColor: ConsolePalette.panelElevated,
                color: ConsolePalette.fromEngineColor(span.filledColor),
                semanticsLabel: span.label,
              ),
            ),
            if (span.showValues) ...[
              const SizedBox(width: 12),
              Flexible(
                flex: 3,
                child: Text(
                  '${span.current}/${span.max}',
                  style: defaultStyle.copyWith(fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
