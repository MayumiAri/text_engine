import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/engine.dart';
import '../core/save_system.dart';
import 'theme.dart';

/// 多槽位存档管理与 JSON 导入/导出弹窗
class SaveLoadDialog extends StatefulWidget {
  final EraEngine engine;

  const SaveLoadDialog({super.key, required this.engine});

  static Future<void> show(BuildContext context, EraEngine engine) {
    return showDialog<void>(
      context: context,
      builder: (_) => SaveLoadDialog(engine: engine),
    );
  }

  @override
  State<SaveLoadDialog> createState() => _SaveLoadDialogState();
}

class _SaveLoadDialogState extends State<SaveLoadDialog> {
  int _tab = 0; // 0: 槽位管理, 1: JSON 导入导出
  Map<String, SaveRecord> _slots = <String, SaveRecord>{};
  bool _loading = true;
  String? _statusMessage;
  bool _statusIsError = false;

  final TextEditingController _jsonController = TextEditingController();
  String _importTargetSlot = SaveManager.defaultManualSlots.first;

  @override
  void initState() {
    super.initState();
    _reloadSlots();
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _reloadSlots() async {
    setState(() => _loading = true);
    final map = await widget.engine.saveManager.getSlotMap();
    if (!mounted) return;
    setState(() {
      _slots = map;
      _loading = false;
    });
  }

  void _setFeedback(String message, {bool isError = false}) {
    setState(() {
      _statusMessage = message;
      _statusIsError = isError;
    });
  }

  Future<void> _handleSave(String slotId) async {
    if (widget.engine.state.characters.isEmpty) {
      _setFeedback('请先开始游戏后再保存存档。', isError: true);
      return;
    }
    await widget.engine.saveManager.saveToSlot(
      slotId: slotId,
      state: widget.engine.state,
      locationName: widget.engine.locationName,
    );
    await _reloadSlots();
    _setFeedback('已保存至槽位 [$slotId]。');
  }

  Future<void> _handleLoad(String slotId) async {
    final ok = await widget.engine.loadFromSlot(slotId);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      _setFeedback('槽位 [$slotId] 读取失败或为空。', isError: true);
    }
  }

  Future<void> _handleDelete(String slotId) async {
    await widget.engine.saveManager.deleteSlot(slotId);
    await _reloadSlots();
    _setFeedback('已清空槽位 [$slotId]。');
  }

  void _exportCurrentToText() {
    if (widget.engine.state.characters.isEmpty) {
      _setFeedback('当前尚未开局，无法导出状态。', isError: true);
      return;
    }
    final exported = widget.engine.saveManager.exportStateToJsonString(
      state: widget.engine.state,
      locationName: widget.engine.locationName,
    );
    _jsonController.text = exported;
    _setFeedback('已生成当前进度的 JSON 存档文本，可直接复制备份。');
  }

  Future<void> _exportSlotToText(String slotId) async {
    final exported =
        await widget.engine.saveManager.exportSlotToJsonString(slotId);
    if (!mounted) return;
    if (exported == null) {
      _setFeedback('该槽位为空，无法导出。', isError: true);
      return;
    }
    setState(() {
      _tab = 1;
      _jsonController.text = exported;
    });
    _setFeedback('已将槽位 [$slotId] 导出至下方文本框。');
  }

  Future<void> _copyJson() async {
    if (_jsonController.text.trim().isEmpty) {
      _setFeedback('文本框为空，请先点击「导出当前进度」。', isError: true);
      return;
    }
    await Clipboard.setData(ClipboardData(text: _jsonController.text));
    if (!mounted) return;
    _setFeedback('已复制 JSON 存档到剪贴板。');
  }

  Future<void> _importAndLoad() async {
    final parsed = widget.engine.saveManager.parseImportedJson(
      _jsonController.text,
      targetSlotId: _importTargetSlot,
    );
    if (!parsed.ok || parsed.record == null) {
      _setFeedback(parsed.message, isError: true);
      return;
    }
    await widget.engine.saveManager.storage.write(parsed.record!);
    await widget.engine.loadFromRecord(parsed.record!);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final canSaveCurrent = widget.engine.state.characters.isNotEmpty;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 580),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 顶部标题与关闭
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '存档管理与导入导出',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    color: ConsolePalette.textMuted,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 分段页签
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: ConsolePalette.canvas,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: ConsolePalette.border),
                ),
                child: Row(
                  children: [
                    _buildTabButton(0, '多槽位存档'),
                    _buildTabButton(1, 'JSON 导入 / 导出'),
                  ],
                ),
              ),

              if (_statusMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: ConsolePalette.canvas,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _statusIsError
                          ? ConsolePalette.crimson
                          : ConsolePalette.emerald,
                    ),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _statusIsError
                          ? ConsolePalette.crimson
                          : ConsolePalette.emerald,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),
              Expanded(
                child: _tab == 0
                    ? _buildSlotsView(canSaveCurrent)
                    : _buildJsonView(canSaveCurrent),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(int index, String title) {
    final active = _tab == index;
    return Expanded(
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: () => setState(() => _tab = index),
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? ConsolePalette.panelElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? ConsolePalette.accent : ConsolePalette.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlotsView(bool canSaveCurrent) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final slotIds = <String>[
      SaveManager.autoSaveSlotId,
      ...SaveManager.defaultManualSlots,
    ];

    final ui = widget.engine.registry.uiConfig;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackActions = constraints.maxWidth < 460;

        return ListView.separated(
          itemCount: slotIds.length,
          separatorBuilder: (context, index) =>
              const Divider(height: 1, color: ConsolePalette.border),
          itemBuilder: (context, index) {
            final slotId = slotIds[index];
            final isAuto = slotId == SaveManager.autoSaveSlotId;
            final record = _slots[slotId];
            final label = isAuto ? '自动存档' : '槽位 $index';
            final moneyText = (record != null && ui.showCurrency)
                ? ' · ${ui.formatMoneyWithLabel(record.meta.money)}'
                : '';

            final info = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record != null
                      ? '$label · ${record.meta.title}'
                      : '$label · 空槽位',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: record != null
                        ? ConsolePalette.textPrimary
                        : ConsolePalette.textMuted,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  record != null
                      ? '${record.meta.masterName} · 第 ${record.meta.day} 天 ${record.meta.timeSlotName}$moneyText · 回合 ${record.meta.turnCount}'
                      : (stackActions ? '点击下方「保存」写入当前进度' : '点击右侧「保存」写入当前进度'),
                  style: const TextStyle(
                    color: ConsolePalette.textMuted,
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            );

            final actions = Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (!isAuto)
                  OutlinedButton(
                    style: _compactButtonStyle(accent: true),
                    onPressed:
                        canSaveCurrent ? () => _handleSave(slotId) : null,
                    child: const Text('保存'),
                  ),
                if (record != null) ...[
                  OutlinedButton(
                    style: _compactButtonStyle(),
                    onPressed: () => _handleLoad(slotId),
                    child: const Text('读取'),
                  ),
                  OutlinedButton(
                    style: _compactButtonStyle(),
                    onPressed: () => _exportSlotToText(slotId),
                    child: const Text('导出'),
                  ),
                  OutlinedButton(
                    style: _compactButtonStyle(danger: true),
                    onPressed: () => _handleDelete(slotId),
                    child: const Text('删除'),
                  ),
                ],
              ],
            );

            if (stackActions) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    info,
                    const SizedBox(height: 10),
                    actions,
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 8),
                  actions,
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildJsonView(bool canSaveCurrent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton(
              style: _compactButtonStyle(accent: true),
              onPressed: canSaveCurrent ? _exportCurrentToText : null,
              child: const Text('导出当前进度'),
            ),
            OutlinedButton(
              style: _compactButtonStyle(),
              onPressed: _copyJson,
              child: const Text('复制 JSON'),
            ),
            OutlinedButton(
              style: _compactButtonStyle(),
              onPressed: () => _jsonController.clear(),
              child: const Text('清空文本框'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: TextField(
            controller: _jsonController,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(
              color: ConsolePalette.textPrimary,
              fontFamily: 'monospace',
              fontSize: 12,
              height: 1.45,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: ConsolePalette.canvas,
              hintText: '在此粘贴导出的 JSON 存档文本，然后点击下方「校验并载入」...',
              hintStyle: const TextStyle(
                  color: ConsolePalette.textMuted, fontSize: 12.5),
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: ConsolePalette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: ConsolePalette.border),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '写入槽位：',
                    style: TextStyle(
                      color: ConsolePalette.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 6),
                  DropdownButton<String>(
                    value: _importTargetSlot,
                    dropdownColor: ConsolePalette.panelElevated,
                    style: const TextStyle(
                      color: ConsolePalette.textPrimary,
                      fontSize: 12.5,
                    ),
                    underline: Container(height: 1, color: ConsolePalette.border),
                    items: SaveManager.defaultManualSlots
                        .map(
                          (id) => DropdownMenuItem<String>(
                            value: id,
                            child: Text(id),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _importTargetSlot = val);
                    },
                  ),
                ],
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ConsolePalette.accent,
                  foregroundColor: ConsolePalette.canvas,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: _importAndLoad,
                child: const Text('校验并载入存档'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  ButtonStyle _compactButtonStyle({bool accent = false, bool danger = false}) {
    final fg = danger
        ? ConsolePalette.crimson
        : (accent ? ConsolePalette.accent : ConsolePalette.textBody);
    return OutlinedButton.styleFrom(
      foregroundColor: fg,
      side: const BorderSide(color: ConsolePalette.border),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      minimumSize: const Size(0, 32),
      textStyle: const TextStyle(fontSize: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    );
  }
}
