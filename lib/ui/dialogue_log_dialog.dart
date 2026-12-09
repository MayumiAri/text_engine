import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/dialogue_log.dart';
import '../core/engine.dart';
import 'theme.dart';

enum _LogFilter {
  all('全部'),
  dialogue('对话'),
  narration('旁白'),
  choice('选择'),
  check('检定');

  final String label;
  const _LogFilter(this.label);

  bool matches(LogEntry entry) {
    return switch (this) {
      _LogFilter.all => true,
      _LogFilter.dialogue => entry.kind == LogEntryKind.dialogue,
      _LogFilter.narration =>
        entry.kind == LogEntryKind.narration ||
            entry.kind == LogEntryKind.notice,
      _LogFilter.choice => entry.kind == LogEntryKind.choice,
      _LogFilter.check => entry.kind == LogEntryKind.check,
    };
  }
}

/// 剧情与对话历史回看弹窗：
/// 支持按类型筛选（对话/旁白/选择/检定）、实时关键词检索、时空地点分组与划词复制。
class DialogueLogDialog extends StatefulWidget {
  final EraEngine engine;

  const DialogueLogDialog({
    super.key,
    required this.engine,
  });

  static Future<void> show(BuildContext context, EraEngine engine) {
    return showDialog<void>(
      context: context,
      builder: (_) => DialogueLogDialog(engine: engine),
    );
  }

  @override
  State<DialogueLogDialog> createState() => _DialogueLogDialogState();
}

class _DialogueLogDialogState extends State<DialogueLogDialog> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  _LogFilter _filter = _LogFilter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToLatest(animate: false));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _jumpToLatest({bool animate = true}) {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (animate) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  List<LogEntry> _filteredEntries() {
    final all = widget.engine.state.dialogueLog.entries;
    final q = _query.trim().toLowerCase();
    return all.where((entry) {
      if (_filter != _LogFilter.all &&
          entry.kind != LogEntryKind.chapter &&
          !_filter.matches(entry)) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${entry.speaker ?? ''} ${entry.detail ?? ''} ${entry.text} ${entry.locationName}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  /// 在启用筛选或搜索时剔除没有下属内容的孤立章节分隔行
  List<LogEntry> _cleanChapters(List<LogEntry> raw) {
    if (_filter == _LogFilter.all && _query.trim().isEmpty) return raw;
    final out = <LogEntry>[];
    for (int i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item.kind == LogEntryKind.chapter) {
        final hasNextContent =
            i + 1 < raw.length && raw[i + 1].kind != LogEntryKind.chapter;
        if (hasNextContent) out.add(item);
      } else {
        out.add(item);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final log = widget.engine.state.dialogueLog;
    final entries = _cleanChapters(_filteredEntries());
    final screenSize = MediaQuery.sizeOf(context);
    final compact = screenSize.width < 640;

    return Dialog(
      backgroundColor: ConsolePalette.panel,
      insetPadding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 28,
        vertical: compact ? 16 : 28,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: ConsolePalette.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 740,
          maxHeight: screenSize.height * (compact ? 0.88 : 0.82),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 顶部标题行
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '剧情回看记录',
                          style: TextStyle(
                            color: ConsolePalette.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '已收录 ${log.length} / ${log.maxEntries} 条 · 随存档自动保留',
                          style: const TextStyle(
                            color: ConsolePalette.textMuted,
                            fontSize: 12,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (entries.isNotEmpty)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: ConsolePalette.accent,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => _jumpToLatest(animate: true),
                      child: const Text('跳至最新', style: TextStyle(fontSize: 12.5)),
                    ),
                  IconButton(
                    tooltip: '关闭',
                    icon: const Icon(
                      Icons.close,
                      size: 19,
                      color: ConsolePalette.textMuted,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // 筛选分段栏 + 关键词搜索
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _LogFilter.values.map((f) {
                        final selected = f == _filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            mouseCursor: SystemMouseCursors.click,
                            onTap: () {
                              setState(() => _filter = f);
                              WidgetsBinding.instance.addPostFrameCallback(
                                (_) => _jumpToLatest(animate: false),
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? ConsolePalette.panelElevated
                                    : ConsolePalette.canvas,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: selected
                                      ? ConsolePalette.accent
                                      : ConsolePalette.border,
                                ),
                              ),
                              child: Text(
                                f.label,
                                style: TextStyle(
                                  fontSize: 12.5,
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
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: ConsolePalette.canvas,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: ConsolePalette.border),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,
                          size: 16,
                          color: ConsolePalette.textMuted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (v) => setState(() => _query = v),
                            style: const TextStyle(
                              color: ConsolePalette.textPrimary,
                              fontSize: 13,
                            ),
                            decoration: const InputDecoration(
                              hintText: '搜索角色名、台词、选项或地点...',
                              hintStyle: TextStyle(
                                color: ConsolePalette.textMuted,
                                fontSize: 12.5,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 9),
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          InkWell(
                            mouseCursor: SystemMouseCursors.click,
                            onTap: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            borderRadius: BorderRadius.circular(4),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.close,
                                size: 15,
                                color: ConsolePalette.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: ConsolePalette.border),

            // 日志正文列表
            Expanded(
              child: entries.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          log.isEmpty
                              ? '当前尚未产生剧情或对话记录。\n执行任意行动或触发事件后，对话、旁白、选择与检定结果会自动收录于此。'
                              : '没有符合当前筛选条件的历史记录。',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ConsolePalette.textMuted,
                            fontSize: 13.5,
                            height: 1.6,
                          ),
                        ),
                      ),
                    )
                  : SelectionArea(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final prev = index > 0 ? entries[index - 1] : null;
                          final metaKey = _metaLine(entry);
                          final showMeta = prev == null ||
                              _metaLine(prev) != metaKey ||
                              entry.kind == LogEntryKind.chapter;
                          return _buildEntryItem(entry, showMeta, metaKey);
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _metaLine(LogEntry entry) {
    final parts = <String>[
      if (entry.dateLabel.isNotEmpty) entry.dateLabel else '第 ${entry.day} 天',
      if (entry.timeLabel.isNotEmpty) entry.timeLabel,
      if (entry.locationName.isNotEmpty) entry.locationName,
    ];
    return parts.join(' · ');
  }

  Widget _buildEntryItem(LogEntry entry, bool showMeta, String metaLine) {
    if (entry.kind == LogEntryKind.chapter) {
      return Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Divider(color: ConsolePalette.border, height: 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    entry.text,
                    style: const TextStyle(
                      color: ConsolePalette.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Expanded(
                  child: Divider(color: ConsolePalette.border, height: 1),
                ),
              ],
            ),
            if (metaLine.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Center(
                  child: Text(
                    metaLine,
                    style: const TextStyle(
                      color: ConsolePalette.textMuted,
                      fontSize: 11.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showMeta && metaLine.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text(
                metaLine,
                style: const TextStyle(
                  color: ConsolePalette.textMuted,
                  fontSize: 11.5,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          _buildEntryBody(entry),
        ],
      ),
    );
  }

  Widget _buildEntryBody(LogEntry entry) {
    switch (entry.kind) {
      case LogEntryKind.dialogue:
        final speakerColor = ConsolePalette.fromEngineColor(
          entry.speakerColor,
          fallback: ConsolePalette.accent,
        );
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '「${entry.speaker ?? '角色'}」 ',
                style: TextStyle(
                  color: speakerColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  height: 1.6,
                ),
              ),
              TextSpan(
                text: entry.text,
                style: const TextStyle(
                  color: ConsolePalette.textPrimary,
                  fontSize: 13.5,
                  height: 1.6,
                ),
              ),
            ],
          ),
        );

      case LogEntryKind.narration:
        return Text(
          entry.text,
          style: const TextStyle(
            color: ConsolePalette.textBody,
            fontSize: 13.5,
            height: 1.6,
          ),
        );

      case LogEntryKind.choice:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: ConsolePalette.canvas,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: ConsolePalette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (entry.detail != null && entry.detail!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    entry.detail!,
                    style: const TextStyle(
                      color: ConsolePalette.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              Text(
                '▸ ${entry.text}',
                style: const TextStyle(
                  color: ConsolePalette.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );

      case LogEntryKind.check:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: ConsolePalette.canvas,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: ConsolePalette.border),
          ),
          child: Row(
            children: [
              Text(
                entry.detail ?? '属性检定',
                style: const TextStyle(
                  color: ConsolePalette.amber,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Text(
                ' · ',
                style: TextStyle(color: ConsolePalette.textMuted, fontSize: 12),
              ),
              Expanded(
                child: Text(
                  entry.text,
                  style: const TextStyle(
                    color: ConsolePalette.textBody,
                    fontSize: 12.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );

      case LogEntryKind.notice:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: ConsolePalette.panelElevated,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: ConsolePalette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (entry.detail != null && entry.detail!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    entry.detail!,
                    style: const TextStyle(
                      color: ConsolePalette.sky,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Text(
                entry.text,
                style: const TextStyle(
                  color: ConsolePalette.textPrimary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );

      case LogEntryKind.chapter:
        return const SizedBox.shrink();
    }
  }
}
