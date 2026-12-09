import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/engine.dart';
import '../core/era_node.dart';
import '../core/text_span.dart';
import 'theme.dart';

/// 现代 ERA 文字控制台视图：
/// 顶部/主体为富文本终端流，下方集成分类快捷指令栏与经典命令行编号输入框。
class ConsoleView extends StatefulWidget {
  final EraEngine engine;

  const ConsoleView({super.key, required this.engine});

  @override
  State<ConsoleView> createState() => _ConsoleViewState();
}

class _ConsoleViewState extends State<ConsoleView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();

  String _selectedCategory = '全部';

  @override
  void initState() {
    super.initState();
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
    }
  }

  @override
  void dispose() {
    widget.engine.buffer.removeListener(_onBufferChanged);
    widget.engine.removeListener(_onEngineChanged);
    _scrollController.dispose();
    _inputController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _onBufferChanged() {
    if (!mounted) return;
    setState(() {});
    _autoScroll();
  }

  void _onEngineChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _autoScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _submitInput(String raw) {
    final trimmed = raw.trim();
    if (widget.engine.isWaitingAnyKey) {
      _inputController.clear();
      widget.engine.sendInput('__continue__');
      _inputFocusNode.requestFocus();
      return;
    }
    if (trimmed.isEmpty) return;
    _inputController.clear();
    final parsed = int.tryParse(trimmed);
    widget.engine.sendInput(parsed ?? trimmed);
    _inputFocusNode.requestFocus();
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

    return ColoredBox(
      color: ConsolePalette.canvas,
      child: Column(
        children: [
          // 1. 富文本终端滚动流
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: widget.engine.isWaitingAnyKey
                  ? () => widget.engine.sendInput('__continue__')
                  : null,
              child: SelectionArea(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  itemCount: lines.length,
                  itemBuilder: (context, index) => _buildLine(lines[index]),
                ),
              ),
            ),
          ),

          // 2. 等待按键继续提示条（仅在 waitAnyKey 模式下出现）
          if (widget.engine.isWaitingAnyKey)
            InkWell(
              onTap: () => widget.engine.sendInput('__continue__'),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: const BoxDecoration(
                  color: ConsolePalette.panelElevated,
                  border: Border(
                    top: BorderSide(color: ConsolePalette.border),
                  ),
                ),
                child: Text(
                  '${widget.engine.inputPrompt}（点击此处或按回车）',
                  style: const TextStyle(
                    color: ConsolePalette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

          // 3. 分类快捷指令栏（仅在非等待按键且有可用快捷动作时显示）
          if (!widget.engine.isWaitingAnyKey && quickActions.isNotEmpty)
            _buildQuickActionBar(categories, activeCategory, filteredActions),

          // 4. 经典底部命令行输入行
          Container(
            decoration: const BoxDecoration(
              color: ConsolePalette.panel,
              border: Border(
                top: BorderSide(color: ConsolePalette.border),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                      hintText: widget.engine.inputPrompt,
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
                const SizedBox(width: 8),
                SizedBox(
                  height: 36,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ConsolePalette.accent,
                      side: const BorderSide(color: ConsolePalette.border),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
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

  Widget _buildQuickActionBar(
    List<String> categories,
    String activeCategory,
    List<QuickActionItem> filteredActions,
  ) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: ConsolePalette.panel,
        border: Border(
          top: BorderSide(color: ConsolePalette.border),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (categories.length > 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((cat) {
                    final selected = cat == activeCategory;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        onTap: () => setState(() => _selectedCategory = cat),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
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
              ),
            ),
          Wrap(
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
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
          ),
        ],
      ),
    );
  }

  Widget _buildLine(List<EngineSpan> line) {
    if (line.isEmpty) {
      return const SizedBox(height: 10);
    }

    // 独占整行的片段直接渲染（分割线 / 提示块）
    if (line.length == 1 && (line.first is DividerSpan || line.first is CalloutSpan)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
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
        onTap: span.enabled ? () => widget.engine.sendInput(span.value) : null,
        hoverColor: ConsolePalette.panelElevated,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          margin: const EdgeInsets.only(right: 8, top: 1, bottom: 1),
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
      final ratio = span.max > 0
          ? (span.current / span.max).clamp(0.0, 1.0)
          : 0.0;
      final filled = (ratio * span.length).round();
      final empty = span.length - filled;
      final filledColor = ConsolePalette.fromEngineColor(
        span.filledColor,
        fallback: ConsolePalette.emerald,
      );

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              span.label,
              overflow: TextOverflow.ellipsis,
              style: defaultStyle.copyWith(color: ConsolePalette.textMuted),
            ),
          ),
          Text('[', style: defaultStyle.copyWith(color: ConsolePalette.textMuted)),
          Text(
            '█' * filled,
            style: defaultStyle.copyWith(color: filledColor),
          ),
          Text(
            '░' * empty,
            style: defaultStyle.copyWith(color: ConsolePalette.border),
          ),
          Text(']', style: defaultStyle.copyWith(color: ConsolePalette.textMuted)),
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
      );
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
}
