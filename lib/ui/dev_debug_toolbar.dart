import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/era_core.dart';
import 'theme.dart';

/// 桌面端开发者热重载与调试工具栏（仅在 `kDebugMode` 下渲染，Release 打包零负担）。
/// 提供热重载实时反馈、手动热刷新（F5）、断点无损重放上一步（F6）、自动重放开关、
/// 剧情、指令、事件与地点直达测试，支持数值速调与一键重置本局。
class DevDebugToolbar extends StatefulWidget {
  final EraEngine engine;
  final VoidCallback? onManualHotReload;

  const DevDebugToolbar({
    super.key,
    required this.engine,
    this.onManualHotReload,
  });

  @override
  State<DevDebugToolbar> createState() => _DevDebugToolbarState();
}

class _DevDebugToolbarState extends State<DevDebugToolbar> {
  @override
  void initState() {
    super.initState();
    widget.engine.addListener(_refresh);
    widget.engine.state.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant DevDebugToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.removeListener(_refresh);
      oldWidget.engine.state.removeListener(_refresh);
      widget.engine.addListener(_refresh);
      widget.engine.state.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.engine.removeListener(_refresh);
    widget.engine.state.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  String _formatClock(DateTime dt) {
    final local = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }

  void _triggerHotReload() {
    if (widget.onManualHotReload != null) {
      widget.onManualHotReload!();
    } else {
      widget.engine.hotReload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = widget.engine;
    final report = engine.lastHotReloadReport;
    final cp = engine.lastActionCheckpoint;
    final autoReplay = engine.autoReplayOnHotReload;

    final statusText = report != null
        ? '热重载 #${report.sequence} · ${_formatClock(report.timestamp)} · ${report.summary}'
        : '开发热重载就绪 · 按 r 或 F5 同步最新代码';

    final replayLabel = cp != null ? '重放: ${cp.label} (F6)' : '重放上一步 (F6)';

    final actions = <Widget>[
      _DevChipButton(
        label: '热刷新 (F5)',
        onPressed: _triggerHotReload,
      ),
      _DevChipButton(
        label: replayLabel,
        enabled: engine.canReplayLastAction,
        accent: engine.canReplayLastAction,
        onPressed: () => unawaited(engine.replayLastAction()),
      ),
      _DevChipButton(
        label: autoReplay ? '自动重放: 开' : '自动重放: 关',
        active: autoReplay,
        onPressed: () {
          engine.autoReplayOnHotReload = !autoReplay;
        },
      ),
      _DevChipButton(
        label: '直达测试',
        onPressed: () => _DevJumpDialog.show(context, engine),
      ),
      _DevChipButton(
        label: '数值速调',
        onPressed: () => _DevStateTweakerDialog.show(context, engine),
      ),
      _DevChipButton(
        label: '重置本局',
        onPressed: () => unawaited(engine.startNewGame()),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 640;

        if (isCompact) {
          return Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF141820),
              border: Border(
                bottom: BorderSide(color: ConsolePalette.border),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text(
                    statusText,
                    style: TextStyle(
                      color: report != null
                          ? ConsolePalette.amber
                          : ConsolePalette.textMuted,
                      fontSize: 11.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 10),
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    actions[i],
                  ],
                ],
              ),
            ),
          );
        }

        return Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFF141820),
            border: Border(
              bottom: BorderSide(color: ConsolePalette.border),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // 左侧：静默热重载状态文本（零胶囊，tabular figures）
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: report != null
                        ? ConsolePalette.amber
                        : ConsolePalette.textMuted,
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),

              // 右侧：高频开发动作组
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: actions,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DevChipButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool active;
  final bool accent;

  const _DevChipButton({
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.active = false,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? ConsolePalette.textMuted.withValues(alpha: 0.5)
        : (active || accent)
            ? ConsolePalette.accent
            : ConsolePalette.textBody;

    final borderColor = !enabled
        ? ConsolePalette.border.withValues(alpha: 0.45)
        : active
            ? ConsolePalette.accent
            : ConsolePalette.border;

    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: active
            ? ConsolePalette.panelElevated
            : ConsolePalette.panel,
        side: BorderSide(color: borderColor),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        minimumSize: const Size(0, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
        ),
      ),
      onPressed: enabled ? onPressed : null,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// 开发者直达测试弹窗，支持直接试跑指令、剧情、事件与地点跳转。
class _DevJumpDialog extends StatefulWidget {
  final EraEngine engine;

  const _DevJumpDialog({required this.engine});

  static Future<void> show(BuildContext context, EraEngine engine) {
    return showDialog<void>(
      context: context,
      builder: (_) => _DevJumpDialog(engine: engine),
    );
  }

  @override
  State<_DevJumpDialog> createState() => _DevJumpDialogState();
}

class _DevJumpDialogState extends State<_DevJumpDialog> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final reg = widget.engine.registry;
    final commands = reg.commands;
    final stories = reg.scripts.values.toList();
    final events = reg.events;
    final locations = reg.locations.values.toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '开发直达测试',
                      style: TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('关闭', style: TextStyle(fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                '直接运行指令、剧情或事件，也可以瞬移至目标地点。按 F6 重放上一次试跑。',
                style: TextStyle(color: ConsolePalette.textMuted, fontSize: 12.5),
              ),
              const SizedBox(height: 14),

              // 分段切换
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: ConsolePalette.canvas,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: ConsolePalette.border),
                ),
                child: Row(
                  children: [
                    _buildTab(0, '指令 (${commands.length})'),
                    _buildTab(1, '剧情 (${stories.length})'),
                    _buildTab(2, '事件 (${events.length})'),
                    _buildTab(3, '地点 (${locations.length})'),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Expanded(
                child: switch (_tabIndex) {
                  0 => _buildCommandList(commands),
                  1 => _buildStoryList(stories),
                  2 => _buildEventList(events),
                  _ => _buildLocationList(locations),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(int idx, String label) {
    final selected = _tabIndex == idx;
    return Expanded(
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: () => setState(() => _tabIndex = idx),
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? ConsolePalette.panelElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? ConsolePalette.accent : ConsolePalette.textMuted,
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCommandList(List<EraCommand> commands) {
    if (commands.isEmpty) {
      return const Center(
        child: Text('当前游戏尚未注册指令。', style: TextStyle(color: ConsolePalette.textMuted)),
      );
    }
    return ListView.separated(
      itemCount: commands.length,
      separatorBuilder: (context, index) => const Divider(height: 1, color: ConsolePalette.border),
      itemBuilder: (context, index) {
        final cmd = commands[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[${cmd.id.toString().padLeft(3, '0')}] ${cmd.name}',
                      style: const TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${cmd.category}${cmd.description.isEmpty ? '' : ' · ${cmd.description}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ConsolePalette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: ConsolePalette.accent,
                  side: const BorderSide(color: ConsolePalette.border),
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  unawaited(widget.engine.debugExecuteCommand(cmd.id));
                },
                child: const Text('直接运行', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStoryList(List<EraStory> stories) {
    if (stories.isEmpty) {
      return const Center(
        child: Text('当前游戏尚未注册独立剧情（EraStory）。', style: TextStyle(color: ConsolePalette.textMuted)),
      );
    }
    return ListView.separated(
      itemCount: stories.length,
      separatorBuilder: (context, index) => const Divider(height: 1, color: ConsolePalette.border),
      itemBuilder: (context, index) {
        final story = stories[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.title.isNotEmpty ? story.title : story.id,
                      style: const TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'ID: ${story.id} · ${story.nodes.length} 个节点',
                      style: const TextStyle(
                        color: ConsolePalette.textMuted,
                        fontSize: 12,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: ConsolePalette.accent,
                  side: const BorderSide(color: ConsolePalette.border),
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  unawaited(widget.engine.debugTriggerStory(story.id));
                },
                child: const Text('拉起剧情', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEventList(List<EraEvent> events) {
    if (events.isEmpty) {
      return const Center(
        child: Text('当前游戏尚未注册事件。',
            style: TextStyle(color: ConsolePalette.textMuted)),
      );
    }
    return ListView.separated(
      itemCount: events.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: ConsolePalette.border),
      itemBuilder: (context, index) {
        final event = events[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(event.title.isEmpty ? event.id : event.title),
          subtitle: Text('${event.id} · ${event.trigger.name}'),
          trailing: OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              unawaited(widget.engine.debugTriggerEvent(event.id));
            },
            child: const Text('试跑事件'),
          ),
        );
      },
    );
  }

  Widget _buildLocationList(List<LocationDefinition> locations) {
    if (locations.isEmpty) {
      return const Center(
        child: Text('当前游戏尚未注册地点。', style: TextStyle(color: ConsolePalette.textMuted)),
      );
    }
    return ListView.separated(
      itemCount: locations.length,
      separatorBuilder: (context, index) => const Divider(height: 1, color: ConsolePalette.border),
      itemBuilder: (context, index) {
        final loc = locations[index];
        final isCurrent = widget.engine.locationId == loc.id;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCurrent ? '${loc.name}（当前）' : loc.name,
                      style: TextStyle(
                        color: isCurrent
                            ? ConsolePalette.accent
                            : ConsolePalette.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'ID: ${loc.id}${loc.description.isEmpty ? '' : ' · ${loc.description}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ConsolePalette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: ConsolePalette.sky,
                  side: const BorderSide(color: ConsolePalette.border),
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  unawaited(widget.engine.debugTeleport(loc.id));
                },
                child: const Text('瞬移前往', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 开发者数值速调弹窗：实时调整体力/气力、资金、时段、能力等级、好感度与一次性事件记录。
class _DevStateTweakerDialog extends StatefulWidget {
  final EraEngine engine;

  const _DevStateTweakerDialog({required this.engine});

  static Future<void> show(BuildContext context, EraEngine engine) {
    return showDialog<void>(
      context: context,
      builder: (_) => _DevStateTweakerDialog(engine: engine),
    );
  }

  @override
  State<_DevStateTweakerDialog> createState() => _DevStateTweakerDialogState();
}

class _DevStateTweakerDialogState extends State<_DevStateTweakerDialog> {
  void _applyAndRefresh(VoidCallback fn) {
    fn();
    widget.engine.refreshCurrentScene();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.engine.state;
    final ui = widget.engine.registry.uiConfig;
    final hasSession = state.characters.isNotEmpty;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '开发数值速调',
                      style: TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('完成', style: TextStyle(fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!hasSession)
                const Expanded(
                  child: Center(
                    child: Text(
                      '当前尚在标题画面，请先「开始新旅程」或读档后再调节运行态数值。',
                      style: TextStyle(color: ConsolePalette.textMuted, fontSize: 13),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView(
                    children: [
                      Text(
                        '${widget.engine.calendar.dateLabel} · ${widget.engine.calendar.timeLabel}${ui.showCurrency ? ' · ${ui.formatMoneyWithLabel(state.money)}' : ''} · 已触发事件 ${state.triggeredEvents.length}',
                        style: const TextStyle(
                          color: ConsolePalette.textMuted,
                          fontSize: 12.5,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 常用一键操作
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _DevChipButton(
                            label: '全员回满基础槽',
                            accent: true,
                            onPressed: () => _applyAndRefresh(() {
                              for (final c in state.characters.values) {
                                for (final b in c.bases.values) {
                                  b.current = b.max;
                                }
                              }
                            }),
                          ),
                          if (ui.showCurrency) ...[
                            _DevChipButton(
                              label: '${ui.currencyLabel} +${ui.formatMoney(1000)}',
                              onPressed: () => _applyAndRefresh(() {
                                state.addMoney(1000);
                              }),
                            ),
                            _DevChipButton(
                              label: '${ui.currencyLabel} -${ui.formatMoney(200)}',
                              onPressed: () => _applyAndRefresh(() {
                                state.addMoney(-200);
                              }),
                            ),
                          ],
                          _DevChipButton(
                            label: '推进 1 时段',
                            onPressed: () => _applyAndRefresh(() {
                              state.advanceTime(
                                1,
                                widget.engine.registry.calendarConfig.clock,
                              );
                            }),
                          ),
                          if (widget.engine.registry.calendarConfig.clock.enabled)
                            _DevChipButton(
                              label: '推进 30 分钟',
                              onPressed: () => _applyAndRefresh(() {
                                state.advanceMinutes(
                                  30,
                                  clock: widget
                                      .engine.registry.calendarConfig.clock,
                                );
                              }),
                            ),
                          _DevChipButton(
                            label: '清空一次性事件 (${state.triggeredEvents.length})',
                            onPressed: () {
                              widget.engine.debugClearTriggeredEvents();
                              setState(() {});
                            },
                          ),
                        ],
                      ),

                      if (state.master.abilities.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(height: 1, color: ConsolePalette.border),
                        ),
                        Text(
                          '主角能力 · ${state.master.name}',
                          style: const TextStyle(
                            color: ConsolePalette.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...state.master.abilities.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${entry.key}  Lv.${entry.value}',
                                    style: const TextStyle(
                                      color: ConsolePalette.textBody,
                                      fontSize: 13,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                                _DevChipButton(
                                  label: '-1',
                                  onPressed: () => _applyAndRefresh(() {
                                    state.master.addAbl(entry.key, -1);
                                  }),
                                ),
                                const SizedBox(width: 6),
                                _DevChipButton(
                                  label: '+1',
                                  onPressed: () => _applyAndRefresh(() {
                                    state.master.addAbl(entry.key, 1);
                                  }),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],

                      if (state.companions.any((c) => c.bases.isNotEmpty)) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(height: 1, color: ConsolePalette.border),
                        ),
                        const Text(
                          '同伴基础属性',
                          style: TextStyle(
                            color: ConsolePalette.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final npc in state.companions)
                          for (final entry in npc.bases.entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${npc.name} · ${entry.key}  ${entry.value.current} / ${entry.value.max}',
                                      style: const TextStyle(
                                        color: ConsolePalette.textBody,
                                        fontSize: 13,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                  _DevChipButton(
                                    label: '-25',
                                    onPressed: () => _applyAndRefresh(() {
                                      entry.value.modify(-25);
                                    }),
                                  ),
                                  const SizedBox(width: 6),
                                  _DevChipButton(
                                    label: '+25',
                                    onPressed: () => _applyAndRefresh(() {
                                      entry.value.modify(25);
                                    }),
                                  ),
                                  const SizedBox(width: 6),
                                  _DevChipButton(
                                    label: '+100',
                                    accent: true,
                                    onPressed: () => _applyAndRefresh(() {
                                      entry.value.modify(100);
                                    }),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
