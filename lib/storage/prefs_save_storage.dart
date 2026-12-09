import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/save_system.dart';

/// 基于官方 `shared_preferences` 的跨端持久化存档存储（支持 Android / iOS / macOS / Windows / Linux / Web）。
/// 按 `gameId` 命名空间彻底隔离，确保游戏合集中不同游戏的存档槽位互不干扰。
class SharedPreferencesSaveStorage implements SaveStorage {
  static const String _prefix = 'era_engine::v1';

  final String gameId;
  final Future<SharedPreferences> Function() _prefsProvider;

  SharedPreferencesSaveStorage({
    required this.gameId,
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  String get _indexKey => '$_prefix::$gameId::index';
  String _slotKey(String slotId) => '$_prefix::$gameId::slot::$slotId';

  @override
  Future<List<SaveRecord>> listAll() async {
    final prefs = await _prefsProvider();
    final slotIds = prefs.getStringList(_indexKey) ?? const <String>[];
    final records = <SaveRecord>[];

    for (final slotId in slotIds) {
      final raw = prefs.getString(_slotKey(slotId));
      if (raw == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          records.add(SaveRecord.fromJson(decoded));
        }
      } catch (_) {
        // 忽略单个损坏槽位，避免阻塞其余正常存档读取
      }
    }

    records.sort((a, b) => b.meta.savedAtIso.compareTo(a.meta.savedAtIso));
    return records;
  }

  @override
  Future<SaveRecord?> read(String slotId) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_slotKey(slotId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return SaveRecord.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<void> write(SaveRecord record) async {
    final prefs = await _prefsProvider();
    final slotId = record.meta.slotId;
    await prefs.setString(_slotKey(slotId), jsonEncode(record.toJson()));

    final currentIndex = List<String>.from(
      prefs.getStringList(_indexKey) ?? const <String>[],
    );
    if (!currentIndex.contains(slotId)) {
      currentIndex.add(slotId);
      await prefs.setStringList(_indexKey, currentIndex);
    }
  }

  @override
  Future<void> delete(String slotId) async {
    final prefs = await _prefsProvider();
    await prefs.remove(_slotKey(slotId));

    final currentIndex = List<String>.from(
      prefs.getStringList(_indexKey) ?? const <String>[],
    );
    if (currentIndex.remove(slotId)) {
      await prefs.setStringList(_indexKey, currentIndex);
    }
  }
}

/// 游戏库主页持久化偏好（记录最近游玩的游戏 ID，供主页「继续上次旅程」直达）
class LauncherPreferences {
  static const String _lastGameKey = 'era_engine::v1::launcher::last_game_id';

  final Future<SharedPreferences> Function() _prefsProvider;

  const LauncherPreferences({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  Future<String?> getLastPlayedGameId() async {
    final prefs = await _prefsProvider();
    return prefs.getString(_lastGameKey);
  }

  Future<void> setLastPlayedGameId(String gameId) async {
    final prefs = await _prefsProvider();
    await prefs.setString(_lastGameKey, gameId);
  }

  Future<void> clearLastPlayedGameId() async {
    final prefs = await _prefsProvider();
    await prefs.remove(_lastGameKey);
  }
}

/// 供游戏库主页展示的单款游戏持久化存档摘要
class GameSaveOverview {
  final int totalSaves;
  final SaveRecord? autoSave;
  final SaveRecord? latestSave;

  const GameSaveOverview({
    required this.totalSaves,
    this.autoSave,
    this.latestSave,
  });

  bool get hasProgress => totalSaves > 0;

  static Future<GameSaveOverview> loadForGame(SaveStorage storage) async {
    final records = await storage.listAll();
    SaveRecord? auto;
    for (final r in records) {
      if (r.meta.slotId == SaveManager.autoSaveSlotId || r.meta.isAutoSave) {
        auto = r;
        break;
      }
    }
    return GameSaveOverview(
      totalSaves: records.length,
      autoSave: auto,
      latestSave: records.isEmpty ? null : records.first,
    );
  }
}
