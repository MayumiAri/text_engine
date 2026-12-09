import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/engine.dart';
import 'console_view.dart';
import 'dev_debug_toolbar.dart';
import 'save_load_dialog.dart';
import 'status_sidebar.dart';
import 'theme.dart';

/// 现代文字游戏响应式工作台外壳：
/// 单行三段式顶栏 + 可折叠开发调试条（仅 kDebugMode） + 中央富文本终端控制台 + 右侧固定/抽屉状态栏。
class GameShell extends StatefulWidget {
  final EraEngine engine;
  final VoidCallback? onExitToLibrary;
  final VoidCallback? onManualHotReload;

  const GameShell({
    super.key,
    required this.engine,
    this.onExitToLibrary,
    this.onManualHotReload,
  });

  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _showDevToolbar = kDebugMode;

  @override
  void initState() {
    super.initState();
    widget.engine.addListener(_refresh);
    widget.engine.state.addListener(_refresh);
    widget.engine.onRequestOpenSaveDialog = _openSaveDialog;
  }

  @override
  void dispose() {
    if (widget.engine.onRequestOpenSaveDialog == _openSaveDialog) {
      widget.engine.onRequestOpenSaveDialog = null;
    }
    widget.engine.removeListener(_refresh);
    widget.engine.state.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openSaveDialog() {
    if (!mounted) return;
    SaveLoadDialog.show(context, widget.engine);
  }

  void _handleManualHotReload() {
    if (widget.onManualHotReload != null) {
      widget.onManualHotReload!();
    } else {
      widget.engine.hotReload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final state = widget.engine.state;
        final meta = widget.engine.registry.meta;
        final locationName = widget.engine.locationName;
        final sceneTitle = widget.engine.currentScene?.title ?? '';

        return Scaffold(
          key: _scaffoldKey,
          endDrawer: isWide
              ? null
              : Drawer(
                  width: 320,
                  backgroundColor: ConsolePalette.panel,
                  child: SafeArea(
                    child: StatusSidebar(engine: widget.engine),
                  ),
                ),
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(54),
            child: Container(
              decoration: const BoxDecoration(
                color: ConsolePalette.panel,
                border: Border(
                  bottom: BorderSide(color: ConsolePalette.border),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    // Zone 1: 游戏标题
                    Text(
                      meta.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),

                    const SizedBox(width: 24),

                    // Zone 2: 简洁实时状态摘要（纯文本 · 分隔）
                    Expanded(
                      child: state.characters.isNotEmpty
                          ? Text(
                              '第 ${state.day} 天 · ${state.timeSlotName} · $locationName · \$${state.money}${sceneTitle.isEmpty ? '' : ' · $sceneTitle'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ConsolePalette.textMuted,
                                fontSize: 13,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            )
                          : Text(
                              meta.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ConsolePalette.textMuted,
                                fontSize: 13,
                              ),
                            ),
                    ),

                    const SizedBox(width: 16),

                    // Zone 3: 核心操作按钮
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.onExitToLibrary != null) ...[
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: ConsolePalette.textBody,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            onPressed: widget.onExitToLibrary,
                            child: const Text('游戏库', style: TextStyle(fontSize: 13)),
                          ),
                          const SizedBox(width: 2),
                        ],
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: ConsolePalette.textBody,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => widget.engine.start(skipTitle: false),
                          child: const Text('标题', style: TextStyle(fontSize: 13)),
                        ),
                        if (kDebugMode) ...[
                          const SizedBox(width: 2),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: _showDevToolbar
                                  ? ConsolePalette.accent
                                  : ConsolePalette.textMuted,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            onPressed: () =>
                                setState(() => _showDevToolbar = !_showDevToolbar),
                            child: const Text('调试', style: TextStyle(fontSize: 13)),
                          ),
                        ],
                        const SizedBox(width: 4),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ConsolePalette.accent,
                            side: const BorderSide(color: ConsolePalette.border),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 34),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          onPressed: _openSaveDialog,
                          child: const Text('存档管理', style: TextStyle(fontSize: 13)),
                        ),
                        if (!isWide) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: '打开状态与背包栏',
                            icon: const Icon(Icons.menu_open, size: 20),
                            color: ConsolePalette.textPrimary,
                            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              if (kDebugMode && _showDevToolbar)
                DevDebugToolbar(
                  engine: widget.engine,
                  onManualHotReload: _handleManualHotReload,
                ),
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: ConsoleView(engine: widget.engine)),
                    if (isWide) StatusSidebar(engine: widget.engine),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!kDebugMode) return content;

    // 桌面端开发期全局快捷键：F5 手动热刷新，F6 断点重放上一步
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.f5): _handleManualHotReload,
        const SingleActivator(LogicalKeyboardKey.f6): () =>
            unawaited(widget.engine.replayLastAction()),
      },
      child: Focus(
        autofocus: true,
        child: content,
      ),
    );
  }
}
