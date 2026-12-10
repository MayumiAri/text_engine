import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/engine.dart';
import 'console_view.dart';
import 'dev_debug_toolbar.dart';
import 'dialogue_log_dialog.dart';
import 'fluent_motion.dart';
import 'save_load_dialog.dart';
import 'status_sidebar.dart';
import 'theme.dart';

enum _MobileMenuAction {
  library,
  title,
  log,
  save,
  toggleDev,
}

/// 现代文字游戏响应式工作台外壳：
/// - 桌面宽屏（>= 900px）：三段式顶栏 + 可折叠开发调试条 + 中央终端 + 右侧常驻状态栏
/// - 中屏平板（640–899px）：精简顶栏 + 右侧滑出状态抽屉
/// - 移动窄屏（< 640px）：零溢出紧凑顶栏 + 右缘滑出状态抽屉 + 底部拇指优先交互区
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

  /// null 表示按屏幕宽度自适应：桌面默认展开，移动端默认收起（可在菜单中手动切换）。
  bool? _devToolbarOverride;
  bool _showDesktopSidebar = true;

  @override
  void initState() {
    super.initState();
    widget.engine.addListener(_refresh);
    widget.engine.state.addListener(_refresh);
    widget.engine.onRequestOpenSaveDialog = _openSaveDialog;
    widget.engine.onRequestOpenLogDialog = _openLogDialog;
  }

  @override
  void dispose() {
    if (widget.engine.onRequestOpenSaveDialog == _openSaveDialog) {
      widget.engine.onRequestOpenSaveDialog = null;
    }
    if (widget.engine.onRequestOpenLogDialog == _openLogDialog) {
      widget.engine.onRequestOpenLogDialog = null;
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

  void _openLogDialog() {
    if (!mounted) return;
    if (!widget.engine.registry.uiConfig.enableLog) return;
    DialogueLogDialog.show(context, widget.engine);
  }

  void _openStatusDrawer() {
    _scaffoldKey.currentState?.openEndDrawer();
  }

  void _handleManualHotReload() {
    if (widget.onManualHotReload != null) {
      widget.onManualHotReload!();
    } else {
      widget.engine.hotReload();
    }
  }

  bool _isDevToolbarVisible(bool isCompact) {
    if (!kDebugMode) return false;
    return _devToolbarOverride ?? !isCompact;
  }

  void _toggleDevToolbar(bool isCompact) {
    final current = _isDevToolbarVisible(isCompact);
    setState(() => _devToolbarOverride = !current);
  }

  void _handleMobileMenu(_MobileMenuAction action, bool isCompact) {
    switch (action) {
      case _MobileMenuAction.library:
        widget.onExitToLibrary?.call();
      case _MobileMenuAction.title:
        widget.engine.start(skipTitle: false);
      case _MobileMenuAction.log:
        _openLogDialog();
      case _MobileMenuAction.save:
        _openSaveDialog();
      case _MobileMenuAction.toggleDev:
        _toggleDevToolbar(isCompact);
    }
  }

  bool _isTextInputFocused() {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText ||
        ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  @override
  Widget build(BuildContext context) {
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 640;
        final isWide = constraints.maxWidth >= 900;
        final showDevBar = _isDevToolbarVisible(isCompact);
        final drawerWidth = math.min(320.0, constraints.maxWidth * 0.86);
        final sidebarWidth = (constraints.maxWidth * 0.22).clamp(288.0, 384.0);

        final state = widget.engine.state;
        final meta = widget.engine.registry.meta;
        final ui = widget.engine.registry.uiConfig;
        final cal = widget.engine.calendar;
        final locationName = widget.engine.locationName;
        final sceneTitle = widget.engine.currentScene?.title ?? '';
        final moneySegment =
            ui.showCurrency ? ' · ${ui.formatMoney(state.money)}' : '';
        final holidaySegment =
            cal.isHoliday ? ' · ${cal.holidayNames.first}' : '';

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.transparent,
          endDrawerEnableOpenDragGesture: !isWide,
          drawerEdgeDragWidth: isCompact ? 64 : 48,
          endDrawer: isWide
              ? null
              : Drawer(
                  width: drawerWidth,
                  backgroundColor: ConsolePalette.panel,
                  child: SafeArea(
                    child: StatusSidebar(
                      engine: widget.engine,
                      width: drawerWidth,
                      onTargetSelected: () =>
                          _scaffoldKey.currentState?.closeEndDrawer(),
                    ),
                  ),
                ),
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(isCompact ? 58 : 64),
            child: Container(
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: ConsolePalette.border),
                ),
              ),
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 14 : 20),
              child: SafeArea(
                bottom: false,
                child: isCompact
                    ? _buildCompactAppBar(
                        title: meta.title,
                        subtitle: state.characters.isNotEmpty
                            ? '${cal.dateLabel} · ${cal.timeLabel} · $locationName$moneySegment'
                            : meta.subtitle,
                        showDevBar: showDevBar,
                        enableLog: ui.enableLog,
                        enableSave: ui.enableSave,
                      )
                    : _buildDesktopAppBar(
                        title: meta.title,
                        summary: state.characters.isNotEmpty
                            ? '${cal.dateLabel} · ${cal.timeLabel}$holidaySegment · $locationName$moneySegment${sceneTitle.isEmpty ? '' : ' · $sceneTitle'}'
                            : meta.subtitle,
                        hasSession: state.characters.isNotEmpty,
                        isWide: isWide,
                        showDevBar: showDevBar,
                        enableLog: ui.enableLog,
                        enableSave: ui.enableSave,
                      ),
              ),
            ),
          ),
          body: Column(
            children: [
              if (showDevBar)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      isWide ? 16 : 0, 8, isWide ? 16 : 0, 0),
                  child: _workspacePane(
                    framed: isWide,
                    child: DevDebugToolbar(
                      engine: widget.engine,
                      onManualHotReload: _handleManualHotReload,
                    ),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: isWide
                      ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
                      : EdgeInsets.zero,
                  child: TextFieldTapRegion(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _workspacePane(
                            framed: isWide,
                            child: ConsoleView(
                              engine: widget.engine,
                              isCompact: isCompact,
                              onOpenStatusDrawer:
                                  !isWide ? _openStatusDrawer : null,
                              onOpenSaveDialog: isCompact && ui.enableSave
                                  ? _openSaveDialog
                                  : null,
                              onOpenLogDialog: isCompact && ui.enableLog
                                  ? _openLogDialog
                                  : null,
                            ),
                          ),
                        ),
                        if (isWide) _buildDesktopSidebar(sidebarWidth),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    // 全局快捷键：L 唤起剧情回看（输入法/文本框聚焦时放行），开发期支持 F5 热刷新 / F6 断点重放
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        if (kDebugMode) ...{
          const SingleActivator(LogicalKeyboardKey.f5): _handleManualHotReload,
          const SingleActivator(LogicalKeyboardKey.f6): () =>
              unawaited(widget.engine.replayLastAction()),
        },
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (_, event) {
          final keyboard = HardwareKeyboard.instance;
          if (event is! KeyDownEvent ||
              event.logicalKey != LogicalKeyboardKey.keyL ||
              _isTextInputFocused() ||
              keyboard.isControlPressed ||
              keyboard.isAltPressed ||
              keyboard.isMetaPressed ||
              !widget.engine.registry.uiConfig.enableLog) {
            return KeyEventResult.ignored;
          }
          _openLogDialog();
          return KeyEventResult.handled;
        },
        child: DecoratedBox(
          decoration:
              const BoxDecoration(gradient: ConsolePalette.workspaceBackdrop),
          child: content,
        ),
      ),
    );
  }

  Widget _workspacePane({required bool framed, required Widget child}) {
    return Material(
      color: ConsolePalette.panel,
      elevation: framed ? 2 : 0,
      shadowColor: const Color(0x55000000),
      clipBehavior: framed ? Clip.antiAlias : Clip.none,
      shape: framed
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              side: BorderSide(color: ConsolePalette.border),
            )
          : null,
      child: child,
    );
  }

  Widget _buildDesktopSidebar(double sidebarWidth) {
    final paneWidth = sidebarWidth + 12;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _showDesktopSidebar ? 1.0 : 0.0),
      duration: FluentMotion.durationOf(context, FluentMotion.panel),
      curve: FluentMotion.enterCurve,
      child: ExcludeSemantics(
        excluding: !_showDesktopSidebar,
        child: ExcludeFocus(
          excluding: !_showDesktopSidebar,
          child: IgnorePointer(
            ignoring: !_showDesktopSidebar,
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: _workspacePane(
                framed: true,
                child:
                    StatusSidebar(engine: widget.engine, width: sidebarWidth),
              ),
            ),
          ),
        ),
      ),
      builder: (context, progress, child) => SizedBox(
        width: paneWidth * progress,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerRight,
            minWidth: paneWidth,
            maxWidth: paneWidth,
            child: child,
          ),
        ),
      ),
    );
  }

  /// 移动端精简顶栏：左侧标题+单行状态摘要，右侧仅保留更多菜单与状态抽屉入口，杜绝横向溢出。
  Widget _buildCompactAppBar({
    required String title,
    required String subtitle,
    required bool showDevBar,
    required bool enableLog,
    required bool enableSave,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ConsolePalette.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ConsolePalette.textMuted,
                  fontSize: 11.5,
                  height: 1.2,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        PopupMenuButton<_MobileMenuAction>(
          tooltip: '更多操作',
          icon: const Icon(
            Icons.more_horiz,
            size: 20,
            color: ConsolePalette.textBody,
          ),
          onSelected: (action) => _handleMobileMenu(action, true),
          itemBuilder: (context) => <PopupMenuEntry<_MobileMenuAction>>[
            if (widget.onExitToLibrary != null)
              const PopupMenuItem<_MobileMenuAction>(
                value: _MobileMenuAction.library,
                child: Text('返回游戏库'),
              ),
            const PopupMenuItem<_MobileMenuAction>(
              value: _MobileMenuAction.title,
              child: Text('回到标题'),
            ),
            if (enableLog)
              const PopupMenuItem<_MobileMenuAction>(
                value: _MobileMenuAction.log,
                child: Text('剧情回看'),
              ),
            if (enableSave)
              const PopupMenuItem<_MobileMenuAction>(
                value: _MobileMenuAction.save,
                child: Text('存档管理'),
              ),
            if (kDebugMode)
              PopupMenuItem<_MobileMenuAction>(
                value: _MobileMenuAction.toggleDev,
                child: Text(showDevBar ? '隐藏调试栏' : '显示调试栏'),
              ),
          ],
        ),
        IconButton(
          tooltip: '打开状态与背包（也可从右缘左滑）',
          icon: const Icon(Icons.menu_open, size: 20),
          color: ConsolePalette.accent,
          onPressed: _openStatusDrawer,
        ),
      ],
    );
  }

  Widget _buildDesktopAppBar({
    required String title,
    required String summary,
    required bool hasSession,
    required bool isWide,
    required bool showDevBar,
    required bool enableLog,
    required bool enableSave,
  }) {
    Widget label(String text, IconData icon) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isWide) ...[Icon(icon, size: 17), const SizedBox(width: 7)],
            Text(text),
          ],
        );

    return Row(
      children: [
        if (isWide) ...[
          const DecoratedBox(
            decoration: BoxDecoration(
              color: ConsolePalette.accentSurface,
              borderRadius: BorderRadius.all(Radius.circular(9)),
            ),
            child: Padding(
              padding: EdgeInsets.all(9),
              child: Icon(
                Icons.auto_stories_outlined,
                size: 20,
                color: ConsolePalette.accent,
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ConsolePalette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ConsolePalette.textMuted,
                  fontSize: 12,
                  fontFeatures:
                      hasSession ? const [FontFeature.tabularFigures()] : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (widget.onExitToLibrary != null)
          TextButton(
            onPressed: widget.onExitToLibrary,
            child: label('游戏库', Icons.grid_view_outlined),
          ),
        TextButton(
          onPressed: () => widget.engine.start(skipTitle: false),
          child: label('标题', Icons.home_outlined),
        ),
        if (enableLog)
          TextButton(
            onPressed: _openLogDialog,
            child: label('回看', Icons.history),
          ),
        if (kDebugMode)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: showDevBar ? ConsolePalette.accent : null,
              backgroundColor: showDevBar ? ConsolePalette.accentSurface : null,
            ),
            onPressed: () => _toggleDevToolbar(false),
            child: label('调试', Icons.tune),
          ),
        if (enableSave) ...[
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _openSaveDialog,
            child: label('存档管理', Icons.save_outlined),
          ),
        ],
        if (isWide) ...[
          const SizedBox(width: 6),
          IconButton(
            tooltip: _showDesktopSidebar ? '隐藏状态栏' : '显示状态栏',
            icon: Icon(
              _showDesktopSidebar
                  ? Icons.view_sidebar
                  : Icons.view_sidebar_outlined,
              size: 20,
            ),
            isSelected: _showDesktopSidebar,
            onPressed: () =>
                setState(() => _showDesktopSidebar = !_showDesktopSidebar),
          ),
        ] else
          IconButton(
            tooltip: '打开状态与背包栏',
            icon: const Icon(Icons.menu_open, size: 20),
            onPressed: _openStatusDrawer,
          ),
      ],
    );
  }
}
