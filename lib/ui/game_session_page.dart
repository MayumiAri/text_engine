import 'dart:async';

import 'package:flutter/material.dart';

import '../core/era_core.dart';
import '../storage/prefs_save_storage.dart';
import 'game_shell.dart';

/// 单个游戏模块的运行会话宿主：
/// - 负责创建按 `entry.id` 隔离持久化存档的 `EraEngine`；
/// - 覆写 Flutter `reassemble()`，开发期触发 Hot Reload 时自动无损刷新全部游戏定义并重绘当前场景；
/// - 支持从标题页启动或直接恢复自动存档。
class GameSessionPage extends StatefulWidget {
  final GameEntry entry;
  final bool resumeAutoSave;
  final SaveStorage Function(String gameId)? storageBuilder;
  final LauncherPreferences? launcherPrefs;
  final VoidCallback? onExitToLibrary;

  const GameSessionPage({
    super.key,
    required this.entry,
    this.resumeAutoSave = false,
    this.storageBuilder,
    this.launcherPrefs,
    this.onExitToLibrary,
  });

  @override
  State<GameSessionPage> createState() => _GameSessionPageState();
}

class _GameSessionPageState extends State<GameSessionPage> {
  late final EraEngine _engine;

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
    // Flutter 热重载钩子：保留当前进度与场景栈，重新加载最新手写 Dart 模组代码并重绘当前场景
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
    );
  }
}
