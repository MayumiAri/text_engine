import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/engine.dart';
import '../core/era_node.dart';
import '../core/text_buffer.dart';
import '../core/text_span.dart';
import '../core/ui_config.dart';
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

class _ConsoleViewState extends State<ConsoleView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final GlobalKey _anchorLineKey = GlobalKey();

  String _selectedCategory = '全部';
  bool _quickActionsExpanded = true;
  int _lastAppliedScrollRevision = -1;
  bool _showScrollToBottom = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollToBottomVisibility);
    widget.engine.buffer.addListener(_onBufferChanged);
    widget.engine.addListener(_onEngineChanged);
  }

  @override
  void didUpdateWidget(covariant ConsoleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.buffer.removeListener(_onBufferChanged);
      oldWidget.engine.removeListener(_onEngineChanged);
      widget.engine.buffer.addListener(_onBufferChanged);
      widget.engine.addListener(_onEngineChanged);
      _lastAppliedScrollRevision = -1;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollToBottomVisibility);
    widget.engine.buffer.removeListener(_onBufferChanged);
    widget.engine.removeListener(_onEngineChanged);
    _scrollController.dispose();
    _inputController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _updateScrollToBottomVisibility() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final shouldShow = pos.maxScrollExtent > 120 &&
        (pos.maxScrollExtent - pos.pixels) > 120;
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
              duration: const Duration(milliseconds: 160),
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
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
    );
  }

  void _submitInput(String raw) {
    final trimmed = raw.trim();
    if (widget.engine.isWaitingAnyKey) {
      _inputController.clear();
      widget.engine.sendInput('__continue__');
      if (!widget.isCompact) {
        _inputFocusNode.requestFocus();
      }
      return;
    }
    if (trimmed.isEmpty) return;
    _inputController.clear();
    final parsed = int.tryParse(trimmed);
    widget.engine.sendInput(parsed ?? trimmed);
    if (!widget.isCompact) {
      _inputFocusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.engine.buffer.lines;
    final quickActions = widget.engine.getCurrentQuickActions();
    final categories = _extractCategories(quickActions);
    final activeCategory = categories.contains(_selectedCategory)
        ? _selectedCategory
        : '全部';
    final filteredActions = activeCategory == '全部'
        ? quickActions
        : quickActions.where((a) => a.category == activeCategory).toList();

    final directive = widget.engine.buffer.scrollDirective;
    final anchorIndex = directive.mode == ScrollMode.anchor
        ? directive.anchorLineIndex
        : -1;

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
                      child: SelectionArea(
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: widget.isCompact ? 14 : 24,
                            vertical: widget.isCompact ? 14 : 20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < lines.length; i++)
                                i == anchorIndex
                                    ? KeyedSubtree(
                                        key: _anchorLineKey,
                                        child: _buildLine(lines[i]),
                                      )
                                    : _buildLine(lines[i]),
                            ],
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

          // 3. 分类快捷指令栏（底部拇指主交互区）
          if (!widget.engine.isWaitingAnyKey && quickActions.isNotEmpty)
            _buildQuickActionBar(categories, activeCategory, filteredActions),

          // 4. 底部命令行输入行与移动端拇指快捷按钮
          _buildBottomCommandBar(),
        ],
      ),
    );
  }

  Widget _buildBottomCommandBar() {
    final compact = widget.isCompact;
    final buttonHeight = compact ? 40.0 : 36.0;

    return Container(
      decoration: const BoxDecoration(
        color: ConsolePalette.panel,
        border: Border(
          top: BorderSide(color: ConsolePalette.border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 16,
            vertical: compact ? 8 : 8,
          ),
          child: Row(
            children: [
              const Text(
                '> ',
                style: TextStyle(
                  color: ConsolePalette.accent,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _inputController,
                  focusNode: _inputFocusNode,
                  style: const TextStyle(
                    color: ConsolePalette.textPrimary,
                    fontFamily: 'monospace',
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: compact ? '输入编号或指令...' : widget.engine.inputPrompt,
                    hintStyle: const TextStyle(
                      color: ConsolePalette.textMuted,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onSubmitted: _submitInput,
                ),
              ),
              const SizedBox(width: 6),
              if (compact && widget.onOpenStatusDrawer != null) ...[
                SizedBox(
                  height: buttonHeight,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ConsolePalette.textBody,
                      side: const BorderSide(color: ConsolePalette.border),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: Size(44, buttonHeight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: widget.onOpenStatusDrawer,
                    child: const Text('状态', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (compact && widget.onOpenSaveDialog != null) ...[
                SizedBox(
                  height: buttonHeight,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ConsolePalette.textBody,
                      side: const BorderSide(color: ConsolePalette.border),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: Size(44, buttonHeight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: widget.onOpenSaveDialog,
                    child: const Text('存档', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              SizedBox(
                height: buttonHeight,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ConsolePalette.accent,
                    side: const BorderSide(color: ConsolePalette.border),
                    padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 14),
                    minimumSize: Size(44, buttonHeight),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  onPressed: () => _submitInput(_inputController.text),
                  child: const Text('发送', style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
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

  Widget _buildQuickActionBar(
    List<String> categories,
    String activeCategory,
    List<QuickActionItem> filteredActions,
  ) {
    final compact = widget.isCompact;
    final showCategoryRow = categories.length > 2 || compact;

    final actionWrap = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: filteredActions.map((action) {
        final button = OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: action.isPrimary
                ? ConsolePalette.canvas
                : ConsolePalette.textPrimary,
            backgroundColor: action.isPrimary
                ? ConsolePalette.accent
                : ConsolePalette.panelElevated,
            side: BorderSide(
              color: action.isPrimary
                  ? ConsolePalette.accent
                  : ConsolePalette.border,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 12,
              vertical: compact ? 9 : 8,
            ),
            minimumSize: Size(0, compact ? 40 : 36),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          onPressed: action.enabled
              ? () => widget.engine.sendInput(action.inputValue)
              : null,
          child: Text(
            action.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w500,
            ),
          ),
        );

        if (action.subtitle != null && action.subtitle!.isNotEmpty) {
          return Tooltip(message: action.subtitle!, child: button);
        }
        return button;
      }).toList(),
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: ConsolePalette.panel,
        border: Border(
          top: BorderSide(color: ConsolePalette.border),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 16,
        compact ? 8 : 10,
        compact ? 12 : 16,
        compact ? 8 : 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showCategoryRow)
            Padding(
              padding: EdgeInsets.only(
                bottom: (!compact || _quickActionsExpanded) ? 8 : 0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: categories.length > 2
                        ? SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: categories.map((cat) {
                                final selected = cat == activeCategory;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: InkWell(
                                    mouseCursor: SystemMouseCursors.click,
                                    onTap: () => setState(() {
                                      _selectedCategory = cat;
                                      _quickActionsExpanded = true;
                                    }),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: compact ? 6 : 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? ConsolePalette.panelElevated
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: selected
                                              ? ConsolePalette.accent
                                              : Colors.transparent,
                                        ),
                                      ),
                                      child: Text(
                                        cat,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: selected
                                              ? ConsolePalette.accent
                                              : ConsolePalette.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          )
                        : Text(
                            '快捷操作 (${filteredActions.length})',
                            style: const TextStyle(
                              color: ConsolePalette.textMuted,
                              fontSize: 12,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                  ),
                  if (compact && widget.onOpenLogDialog != null) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      mouseCursor: SystemMouseCursors.click,
                      onTap: widget.onOpenLogDialog,
                      borderRadius: BorderRadius.circular(6),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        child: Text(
                          '回看',
                          style: TextStyle(
                            color: ConsolePalette.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (compact) ...[
                    const SizedBox(width: 4),
                    InkWell(
                      mouseCursor: SystemMouseCursors.click,
                      onTap: () => setState(
                        () => _quickActionsExpanded = !_quickActionsExpanded,
                      ),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        child: Text(
                          _quickActionsExpanded ? '收起' : '展开',
                          style: const TextStyle(
                            color: ConsolePalette.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (!compact)
            actionWrap
          else if (_quickActionsExpanded)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 152),
              child: SingleChildScrollView(
                child: SizedBox(
                  width: double.infinity,
                  child: actionWrap,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLine(List<EngineSpan> line) {
    if (line.isEmpty) {
      return const SizedBox(height: 10);
    }

    // 独占整行的片段直接按全宽渲染（分割线 / 提示块 / 数值进度条），避免窄屏下横向溢出
    if (line.length == 1 &&
        (line.first is DividerSpan ||
            line.first is CalloutSpan ||
            line.first is BarSpan)) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: line.first is BarSpan ? 3.5 : 6),
        child: _buildSpan(line.first),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        children: line.map(_buildSpan).toList(),
      ),
    );
  }

  Widget _buildSpan(EngineSpan span) {
    const defaultStyle = TextStyle(
      color: ConsolePalette.textBody,
      fontFamily: 'monospace',
      fontSize: 14,
      height: 1.6,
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
          fontSize: s?.fontSize ?? 14,
        ),
      );
    }

    if (span is ButtonSpan) {
      final fg = span.enabled
          ? ConsolePalette.fromEngineColor(
              span.style?.color,
              fallback: ConsolePalette.accent,
            )
          : ConsolePalette.textMuted;

      final btn = InkWell(
        mouseCursor: span.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onTap: span.enabled ? () => widget.engine.sendInput(span.value) : null,
        hoverColor: ConsolePalette.panelElevated,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCompact ? 10 : 8,
            vertical: widget.isCompact ? 6 : 3,
          ),
          margin: const EdgeInsets.only(right: 8, top: 2, bottom: 2),
          decoration: BoxDecoration(
            color: span.enabled
                ? ConsolePalette.panel
                : ConsolePalette.canvas,
            border: Border.all(
              color: span.enabled
                  ? ConsolePalette.border
                  : ConsolePalette.border.withValues(alpha: 0.45),
            ),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            span.text,
            style: defaultStyle.copyWith(
              color: fg,
              fontWeight: (span.style?.bold ?? false)
                  ? FontWeight.w600
                  : FontWeight.w500,
              height: 1.35,
            ),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                span.title!,
                style: defaultStyle.copyWith(
                  color: ConsolePalette.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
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

  /// 响应式数值进度条：
  /// 窄屏（< 460px）自动切换为弹性 LinearProgressIndicator，彻底消除固定 ASCII 字符宽度溢出；
  /// 宽屏保留经典终端方块进度条并受安全约束保护。
  Widget _buildBarSpan(BarSpan span, TextStyle defaultStyle) {
    final ratio = span.max > 0
        ? (span.current / span.max).clamp(0.0, 1.0)
        : 0.0;
    final filledColor = ConsolePalette.fromEngineColor(
      span.filledColor,
      fallback: ConsolePalette.emerald,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 600.0;
        final useResponsiveBar = widget.isCompact || maxW < 460;

        if (useResponsiveBar) {
          return Row(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: 72,
                  maxWidth: maxW < 340 ? 84 : 104,
                ),
                child: Text(
                  span.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: defaultStyle.copyWith(
                    color: ConsolePalette.textMuted,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: ConsolePalette.panelElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(filledColor),
                  ),
                ),
              ),
              if (span.showValues) ...[
                const SizedBox(width: 10),
                Text(
                  '${span.current}/${span.max}',
                  style: defaultStyle.copyWith(
                    color: ConsolePalette.textPrimary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          );
        }

        final filled = (ratio * span.length).round();
        final empty = span.length - filled;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 112,
              child: Text(
                span.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: defaultStyle.copyWith(color: ConsolePalette.textMuted),
              ),
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '[',
                      style: defaultStyle.copyWith(
                        color: ConsolePalette.textMuted,
                      ),
                    ),
                    Text(
                      '█' * filled,
                      style: defaultStyle.copyWith(color: filledColor),
                    ),
                    Text(
                      '░' * empty,
                      style: defaultStyle.copyWith(color: ConsolePalette.border),
                    ),
                    Text(
                      ']',
                      style: defaultStyle.copyWith(
                        color: ConsolePalette.textMuted,
                      ),
                    ),
                    if (span.showValues) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${span.current}/${span.max}',
                        style: defaultStyle.copyWith(
                          color: ConsolePalette.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
