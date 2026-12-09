import 'dart:convert';

import 'game_state.dart';

/// 存档槽位元数据（供存档管理器列表展示摘要）
class SaveSlotMeta {
  final String slotId;
  final String title;
  final String savedAtIso;
  final int day;
  final String timeSlotName;
  final String locationName;
  final String masterName;
  final int money;
  final int turnCount;
  final bool isAutoSave;

  const SaveSlotMeta({
    required this.slotId,
    required this.title,
    required this.savedAtIso,
    required this.day,
    required this.timeSlotName,
    required this.locationName,
    required this.masterName,
    required this.money,
    required this.turnCount,
    this.isAutoSave = false,
  });

  factory SaveSlotMeta.fromJson(Map<String, dynamic> json) {
    return SaveSlotMeta(
      slotId: (json['slotId'] as String?) ?? 'slot_1',
      title: (json['title'] as String?) ?? '未命名存档',
      savedAtIso: (json['savedAtIso'] as String?) ?? '',
      day: (json['day'] as num?)?.toInt() ?? 1,
      timeSlotName: (json['timeSlotName'] as String?) ?? '清晨',
      locationName: (json['locationName'] as String?) ?? '',
      masterName: (json['masterName'] as String?) ?? '主角',
      money: (json['money'] as num?)?.toInt() ?? 0,
      turnCount: (json['turnCount'] as num?)?.toInt() ?? 0,
      isAutoSave: (json['isAutoSave'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'slotId': slotId,
    'title': title,
    'savedAtIso': savedAtIso,
    'day': day,
    'timeSlotName': timeSlotName,
    'locationName': locationName,
    'masterName': masterName,
    'money': money,
    'turnCount': turnCount,
    'isAutoSave': isAutoSave,
  };
}

/// 完整存档记录（含协议版本、元信息与完整 GameState 快照）
class SaveRecord {
  static const int formatVersion = 1;

  final int version;
  final SaveSlotMeta meta;
  final Map<String, dynamic> stateJson;

  const SaveRecord({
    this.version = formatVersion,
    required this.meta,
    required this.stateJson,
  });

  factory SaveRecord.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['meta'];
    final rawState = json['state'];
    if (rawMeta is! Map || rawState is! Map) {
      throw const FormatException('存档结构无效：缺少 meta 或 state 字段。');
    }
    return SaveRecord(
      version: (json['version'] as num?)?.toInt() ?? 1,
      meta: SaveSlotMeta.fromJson(Map<String, dynamic>.from(rawMeta)),
      stateJson: Map<String, dynamic>.from(rawState),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'version': version,
    'meta': meta.toJson(),
    'state': stateJson,
  };
}

/// 可插拔持久化存储接口（默认提供跨平台零依赖内存存储；项目可轻松接入本地文件或 SharedPreferences）
abstract class SaveStorage {
  Future<List<SaveRecord>> listAll();
  Future<SaveRecord?> read(String slotId);
  Future<void> write(SaveRecord record);
  Future<void> delete(String slotId);
}

/// 跨平台默认内存存储实现（配合 JSON 导入/导出即可完整备份与迁移存档）
class InMemorySaveStorage implements SaveStorage {
  final Map<String, String> _rawStore = <String, String>{};

  @override
  Future<List<SaveRecord>> listAll() async {
    final result = <SaveRecord>[];
    for (final raw in _rawStore.values) {
      result.add(SaveRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    }
    result.sort((a, b) => b.meta.savedAtIso.compareTo(a.meta.savedAtIso));
    return result;
  }

  @override
  Future<SaveRecord?> read(String slotId) async {
    final raw = _rawStore[slotId];
    if (raw == null) return null;
    return SaveRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> write(SaveRecord record) async {
    _rawStore[record.meta.slotId] = jsonEncode(record.toJson());
  }

  @override
  Future<void> delete(String slotId) async {
    _rawStore.remove(slotId);
  }
}

/// 存档导入校验结果
class SaveImportResult {
  final bool ok;
  final String message;
  final SaveRecord? record;

  const SaveImportResult({required this.ok, required this.message, this.record});
}

/// 多槽位存档管理器（支持自动存档、手动多槽位、格式化 JSON 导出与校验导入）
class SaveManager {
  static const String autoSaveSlotId = 'auto';
  static const List<String> defaultManualSlots = <String>[
    'slot_1',
    'slot_2',
    'slot_3',
    'slot_4',
    'slot_5',
  ];

  final SaveStorage storage;

  SaveManager({SaveStorage? storage}) : storage = storage ?? InMemorySaveStorage();

  SaveRecord buildRecord({
    required String slotId,
    required GameState state,
    required String locationName,
    String? customTitle,
    bool isAutoSave = false,
  }) {
    final now = DateTime.now().toUtc().toIso8601String();
    final title = customTitle ??
        (isAutoSave
            ? '自动存档 · 第 ${state.day} 天 ${state.timeSlotName}'
            : '第 ${state.day} 天 ${state.timeSlotName} · $locationName');

    final meta = SaveSlotMeta(
      slotId: slotId,
      title: title,
      savedAtIso: now,
      day: state.day,
      timeSlotName: state.timeSlotName,
      locationName: locationName,
      masterName: state.master.name,
      money: state.money,
      turnCount: state.turnCount,
      isAutoSave: isAutoSave,
    );

    return SaveRecord(meta: meta, stateJson: state.toJson());
  }

  Future<SaveRecord> saveToSlot({
    required String slotId,
    required GameState state,
    required String locationName,
    String? customTitle,
    bool isAutoSave = false,
  }) async {
    final record = buildRecord(
      slotId: slotId,
      state: state,
      locationName: locationName,
      customTitle: customTitle,
      isAutoSave: isAutoSave,
    );
    await storage.write(record);
    return record;
  }

  Future<SaveRecord> autoSave({
    required GameState state,
    required String locationName,
  }) {
    return saveToSlot(
      slotId: autoSaveSlotId,
      state: state,
      locationName: locationName,
      isAutoSave: true,
    );
  }

  Future<SaveRecord?> loadSlot(String slotId) => storage.read(slotId);

  Future<void> deleteSlot(String slotId) => storage.delete(slotId);

  Future<Map<String, SaveRecord>> getSlotMap() async {
    final list = await storage.listAll();
    return <String, SaveRecord>{
      for (final r in list) r.meta.slotId: r,
    };
  }

  Future<bool> hasAnySave() async {
    final list = await storage.listAll();
    return list.isNotEmpty;
  }

  /// 将当前游戏状态直接导出为可读的缩进 JSON 字符串
  String exportStateToJsonString({
    required GameState state,
    required String locationName,
    String slotId = 'export',
  }) {
    final record = buildRecord(
      slotId: slotId,
      state: state,
      locationName: locationName,
    );
    return const JsonEncoder.withIndent('  ').convert(record.toJson());
  }

  /// 将指定槽位导出为 JSON 字符串
  Future<String?> exportSlotToJsonString(String slotId) async {
    final record = await storage.read(slotId);
    if (record == null) return null;
    return const JsonEncoder.withIndent('  ').convert(record.toJson());
  }

  /// 校验并解析外部 JSON 存档文本（兼容完整 SaveRecord 或纯 GameState JSON）
  SaveImportResult parseImportedJson(String rawJson, {String targetSlotId = 'slot_1'}) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const SaveImportResult(ok: false, message: '请输入有效的 JSON 存档内容。');
    }

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) {
        return const SaveImportResult(ok: false, message: 'JSON 根节点必须是对象（Map）。');
      }

      if (decoded.containsKey('meta') && decoded.containsKey('state')) {
        final parsed = SaveRecord.fromJson(decoded);
        // 试探性校验 state 可成功还原，防止损坏数据污染当前运行态
        final probe = GameState()..loadFromJson(parsed.stateJson);
        if (probe.characters.isEmpty) {
          return const SaveImportResult(ok: false, message: '存档中缺少角色数据，无法加载。');
        }
        final rebound = SaveRecord(
          version: parsed.version,
          meta: SaveSlotMeta(
            slotId: targetSlotId,
            title: parsed.meta.title,
            savedAtIso: DateTime.now().toUtc().toIso8601String(),
            day: probe.day,
            timeSlotName: probe.timeSlotName,
            locationName: parsed.meta.locationName,
            masterName: probe.master.name,
            money: probe.money,
            turnCount: probe.turnCount,
          ),
          stateJson: probe.toJson(),
        );
        return SaveImportResult(ok: true, message: '存档解析成功。', record: rebound);
      }

      if (decoded.containsKey('characters') && decoded.containsKey('day')) {
        final probe = GameState()..loadFromJson(decoded);
        final record = buildRecord(
          slotId: targetSlotId,
          state: probe,
          locationName: probe.currentLocationId,
          customTitle: '导入存档 · 第 ${probe.day} 天',
        );
        return SaveImportResult(ok: true, message: '已兼容解析原始状态存档。', record: record);
      }

      return const SaveImportResult(
        ok: false,
        message: '未识别的存档格式：缺少 meta/state 或 characters/day 字段。',
      );
    } on FormatException catch (e) {
      return SaveImportResult(ok: false, message: 'JSON 语法错误：${e.message}');
    } catch (e) {
      return SaveImportResult(ok: false, message: '存档解析失败：$e');
    }
  }
}
