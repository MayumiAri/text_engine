import 'dart:async';

import 'package:flutter/material.dart';

import '../core/era_core.dart';
import '../games/games.dart';
import '../storage/prefs_save_storage.dart';
import 'game_shell.dart';

/// 单个游戏模块的运行会话宿主：
/// - 负责创建按 `entry.id` 隔离持久化存档的 `EraEngine`；
/// - 覆写 Flutter `reassemble()`，在帧后安全阶段自动同步最新 `GameEntry` 工厂、执行无损热重载并触发整页重绘；
/// - 支持从标题页启动或直接恢复自动存档。
class GameSessionPage extends StatefulWidget {
  final GameEntry entry;
  final bool resumeAutoSave;
  final SaveStorage Function(String gameId)? storageBuilder;
  final LauncherPreferences? launcherPrefs;
  final GameEntry? Function(String gameId)? entryResolver;
  final VoidCallback? onExitToLibrary;

  const GameSessionPage({
    super.key,
    required this.entry,
    this.resumeAutoSave = false,
    this.storageBuilder,
    this.launcherPrefs,
    this.entryResolver,
    this.onExitToLibrary,
  });

  @override
  State<GameSessionPage> createState() => _GameSessionPageState();
}

class _GameSessionPageState extends State<GameSessionPage> {
  late final EraEngine _engine;
  bool _pendingHotReload = false;

  @override
  void initState() {
    super.initState();
    final storage = (widget.storageBuilder ??
        (String id) => SharedPreferencesSaveStorage(gameId: id))(widget.entry.id);

    _engine = EraEngine(saveStorage: storage);
    _engine.registerModuleFactory(widget.entry.createModule);

    final prefs = widget.launcherPrefs ?? const LauncherPreferences();
    unawaited(prefs.setLastPlayedGameId(widget.entry.id));

    if (widget.resumeAutoSave) {
      unawaited(_engine.startFromSlot(SaveManager.autoSaveSlotId));
    } else {
      unawaited(_engine.start(skipTitle: false));
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    // 关键：避免在 reassemble 构建期直接调用 notifyListeners/setState 导致丢帧或断言异常，
    // 统一在当前帧结束后立刻执行全自动热同步，确保顶栏/控制台/侧边栏/快捷栏 100% 稳定刷新。
    if (_pendingHotReload) return;
    _pendingHotReload = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingHotReload = false;
      if (!mounted) return;
      _performHotReload();
    });
  }

  void _performHotReload() {
    final latestEntry = (widget.entryResolver ?? findInstalledGame)(widget.entry.id);
    if (latestEntry != null) {
      _engine.updatePrimaryModuleFactory(latestEntry.createModule);
    }
    _engine.hotReload();
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GameShell(
      engine: _engine,
      onExitToLibrary: widget.onExitToLibrary,
      onManualHotReload: _performHotReload,
    );
  }
}
