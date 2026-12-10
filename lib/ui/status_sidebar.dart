import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/engine.dart';
import '../core/game_state.dart';
import '../core/item_system.dart';
import 'fluent_motion.dart';
import 'theme.dart';

/// 侧边角色状态与背包面板（宽屏固定右侧栏，窄屏复用为可展开抽屉）。
class StatusSidebar extends StatefulWidget {
  final EraEngine engine;
  final double width;
  final VoidCallback? onTargetSelected;

  const StatusSidebar({
    super.key,
    required this.engine,
    this.width = 320,
    this.onTargetSelected,
  });

  @override
  State<StatusSidebar> createState() => _StatusSidebarState();
}

class _StatusSidebarState extends State<StatusSidebar> {
  int _activeTab = 0; // 0: 角色与属性, 1: 背包与装备

  @override
  void initState() {
    super.initState();
    widget.engine.state.addListener(_refresh);
    widget.engine.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant StatusSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.state.removeListener(_refresh);
      oldWidget.engine.removeListener(_refresh);
      widget.engine.state.addListener(_refresh);
      widget.engine.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.engine.state.removeListener(_refresh);
    widget.engine.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.engine.state;
    final ui = widget.engine.registry.uiConfig;
    final cal = widget.engine.calendar;
    final hasCharacters = state.characters.isNotEmpty;
    final locationName = widget.engine.locationName;
    final effectiveTab = ui.enableInventory ? _activeTab : 0;
    final upcoming = cal.upcomingSchedules;
    final showCalBlock = ui.showCalendarDetails &&
        hasCharacters &&
        (cal.isHoliday || upcoming.isNotEmpty || cal.seasonName.isNotEmpty);

    return SizedBox(
      width: widget.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 世界状态概要（纯文本元数据，无冗余胶囊）
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.place_outlined,
                        size: 18, color: ConsolePalette.accent),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        locationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ConsolePalette.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${cal.dateLabel} · ${cal.timeLabel}${ui.showCurrency ? ' · ${ui.formatMoneyWithLabel(state.money)}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ConsolePalette.textMuted,
                    fontSize: 12.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                if (showCalBlock) ...[
                  const SizedBox(height: 6),
                  if (cal.seasonName.isNotEmpty || cal.isHoliday)
                    Text(
                      [
                        if (cal.seasonName.isNotEmpty)
                          '${cal.seasonName}季 · 第 ${cal.weekNumber} 周',
                        if (cal.isHoliday) '节日：${cal.holidayNames.join(' / ')}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cal.isHoliday
                            ? ConsolePalette.amber
                            : ConsolePalette.textMuted,
                        fontSize: 11.5,
                        fontWeight:
                            cal.isHoliday ? FontWeight.w600 : FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  for (final item in upcoming.take(2))
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.schedule.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ConsolePalette.textBody,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item.isToday ? '今日' : '余 ${item.daysRemaining} 天',
                            style: TextStyle(
                              color: item.isToday
                                  ? ConsolePalette.amber
                                  : ConsolePalette.accent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),

          // 分段页签切换（当游戏关闭背包子系统时自动收起分页栏）
          if (ui.enableInventory) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _buildSegmentTab(0, '角色与属性'),
                  _buildSegmentTab(1, '背包 (${state.inventory.length})'),
                ],
              ),
            ),
          ],
          const Divider(height: 1, color: ConsolePalette.border),

          Expanded(
            child: !hasCharacters
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        '开始新旅程或读取存档后，这里将实时展示角色状态与背包物品。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ConsolePalette.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                : AnimatedSwitcher(
                    duration:
                        FluentMotion.durationOf(context, FluentMotion.content),
                    switchInCurve: FluentMotion.enterCurve,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) =>
                        FluentMotion.reveal(animation, child),
                    layoutBuilder: (current, previous) => Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final child in previous)
                          ExcludeSemantics(
                            child: ExcludeFocus(
                                child: IgnorePointer(child: child)),
                          ),
                        if (current != null) current,
                      ],
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(effectiveTab),
                      child: effectiveTab == 0
                          ? _buildCharacterTab(state)
                          : _buildInventoryTab(state),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentTab(int index, String label) {
    final active = _activeTab == index;
    return Expanded(
      child: Semantics(
        selected: active,
        child: AnimatedContainer(
          duration: FluentMotion.durationOf(context, FluentMotion.content),
          curve: FluentMotion.enterCurve,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? ConsolePalette.accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: TextButton(
            onPressed: () => setState(() => _activeTab = index),
            style: TextButton.styleFrom(
              foregroundColor:
                  active ? ConsolePalette.accent : ConsolePalette.textMuted,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCharacterTab(GameState state) {
    final ui = widget.engine.registry.uiConfig;
    final master = state.master;
    final nearby = widget.engine.charactersHere;
    final target = nearby.where((npc) => npc.id == state.targetId).firstOrNull;
    final masterVisibleBases = master.bases.entries
        .where((e) => ui.isBaseVisible(widget.engine, master, e.key))
        .toList();
    final targetVisibleBases = target == null
        ? const <MapEntry<String, CharacterBase>>[]
        : target.bases.entries
            .where((e) => ui.isBaseVisible(widget.engine, target, e.key))
            .toList();

    return ListView(
      key: const PageStorageKey<String>('character-status'),
      padding: const EdgeInsets.all(16),
      children: [
        _characterCard([
          _buildSectionTitle('附近人物'),
          const SizedBox(height: 8),
          if (nearby.isEmpty)
            _buildSubLabel('这里没有可互动的人物')
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final npc in nearby)
                  Tooltip(
                    message: widget.engine.characterLocation(npc.id) == null
                        ? '随行'
                        : widget.engine.locationName,
                    child: ChoiceChip(
                      label: Text(npc.name),
                      visualDensity: VisualDensity.compact,
                      selected: npc.id == target?.id,
                      showCheckmark: true,
                      selectedColor: ConsolePalette.accentSurface,
                      checkmarkColor: ConsolePalette.accent,
                      labelStyle: TextStyle(
                        color: npc.id == target?.id
                            ? ConsolePalette.accent
                            : ConsolePalette.textBody,
                        fontSize: 12.5,
                      ),
                      side: BorderSide(
                        color: npc.id == target?.id
                            ? ConsolePalette.accent
                            : ConsolePalette.border,
                      ),
                      onSelected: widget.engine.isWaitingSceneInput
                          ? (selected) {
                              if (!selected) return;
                              widget.engine.switchTarget(npc.id);
                              widget.onTargetSelected?.call();
                            }
                          : null,
                    ),
                  ),
              ],
            ),
          if (target != null) ...[
            const SizedBox(height: 12),
            if (target.title.isNotEmpty || target.talents.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildSubLabel([
                  if (target.title.isNotEmpty) target.title,
                  if (target.talents.isNotEmpty)
                    target.talents.keys.join(' / '),
                ].join(' · ')),
              ),
            for (final entry in targetVisibleBases)
              _buildProgressRow(
                entry.key,
                entry.value.current,
                entry.value.max,
                _colorForBase(entry.key),
              ),
          ],
        ]),
        const SizedBox(height: 12),
        _characterCard([
          _buildSectionTitle(
              '${master.name}${master.title.isEmpty ? '' : ' · ${master.title}'}'),
          const SizedBox(height: 10),
          ...masterVisibleBases.map(
            (e) => _buildProgressRow(
              e.key,
              e.value.current,
              e.value.max,
              _colorForBase(e.key),
            ),
          ),
          if (master.abilities.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildSubLabel('能力等级'),
            const SizedBox(height: 6),
            ...master.abilities.entries.map((e) {
              final bonus = widget.engine.inventoryService
                  .getEquipmentBonus(master, e.key);
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        e.key,
                        style: const TextStyle(
                            color: ConsolePalette.textBody, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      bonus > 0 ? 'Lv.${e.value} (+$bonus)' : 'Lv.${e.value}',
                      style: const TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 13,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          if (master.talents.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildSubLabel('特质'),
            const SizedBox(height: 4),
            Text(
              master.talents.keys.join(' · '),
              style:
                  const TextStyle(color: ConsolePalette.violet, fontSize: 12.5),
            ),
          ],
        ]),
      ],
    );
  }

  Widget _characterCard(List<Widget> children) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ConsolePalette.panelElevated,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: ConsolePalette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );

  Widget _buildInventoryTab(GameState state) {
    final master = state.master;
    final itemIds = state.inventory.keys.toList();

    return ListView(
      key: const PageStorageKey<String>('inventory-status'),
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionTitle('已穿戴装备'),
        const SizedBox(height: 8),
        if (master.equipment.isEmpty)
          const Text(
            '暂无装备',
            style: TextStyle(color: ConsolePalette.textMuted, fontSize: 12.5),
          )
        else
          ...master.equipment.entries.map((entry) {
            final item = widget.engine.registry.getItem(entry.value);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key} · ${item?.name ?? entry.value}',
                          style: const TextStyle(
                            color: ConsolePalette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (item != null && item.statBonuses.isNotEmpty)
                          Text(
                            item.statBonuses.entries
                                .map((b) => '${b.key} +${b.value}')
                                .join(' · '),
                            style: const TextStyle(
                              color: ConsolePalette.emerald,
                              fontSize: 11.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final fb = widget.engine.inventoryService
                          .unequipSlot(entry.key, master, state);
                      widget.engine.buffer.printL(fb.message);
                    },
                    child: const Text('卸下', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            );
          }),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, color: ConsolePalette.border),
        ),
        _buildSectionTitle('随身物品'),
        const SizedBox(height: 8),
        if (itemIds.isEmpty)
          const Text(
            '背包为空，可前往市集商店选购补给或赠礼。',
            style: TextStyle(color: ConsolePalette.textMuted, fontSize: 12.5),
          )
        else
          ...itemIds.map((id) {
            final item = widget.engine.registry.getItem(id);
            final count = state.getItemCount(id);
            if (item == null) return const SizedBox.shrink();

            final canDirectAct = item.type == ItemType.consumable ||
                item.type == ItemType.equipment ||
                item.type == ItemType.gift;
            final actionLabel = switch (item.type) {
              ItemType.consumable => '使用',
              ItemType.equipment => '装备',
              ItemType.gift => '赠予',
              _ => '',
            };

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.name} ×$count',
                          style: const TextStyle(
                            color: ConsolePalette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (canDirectAct)
                        SizedBox(
                          height: 28,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: ConsolePalette.accent,
                              side: const BorderSide(
                                  color: ConsolePalette.border),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            onPressed: () =>
                                widget.engine.useItemFromUi(item.id),
                            child: Text(actionLabel,
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.type.label} · ${item.description}',
                    style: const TextStyle(
                      color: ConsolePalette.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: ConsolePalette.textPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildSubLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: ConsolePalette.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildProgressRow(String label, int current, int max, Color color) {
    final ratio = max > 0 ? (current / max).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                      color: ConsolePalette.textBody, fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$current / $max',
                style: const TextStyle(
                  color: ConsolePalette.textPrimary,
                  fontSize: 12,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: ConsolePalette.canvas,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForBase(String key) {
    final ui = widget.engine.registry.uiConfig;
    return ConsolePalette.fromEngineColor(ui.colorForBase(key));
  }
}
