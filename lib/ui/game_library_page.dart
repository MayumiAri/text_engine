import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/era_core.dart';
import '../storage/prefs_save_storage.dart';
import 'fluent_motion.dart';
import 'game_session_page.dart';
import 'theme.dart';

/// 独立游戏库主页：展示所有已装配的模块化游戏、跨端持久化存档摘要，并支持一键进入或续玩自动存档。
class GameLibraryPage extends StatefulWidget {
  final List<GameEntry>? games;
  final List<GameEntry> Function()? gamesProvider;
  final SaveStorage Function(String gameId)? storageBuilder;
  final LauncherPreferences? launcherPrefs;

  const GameLibraryPage({
    super.key,
    this.games,
    this.gamesProvider,
    this.storageBuilder,
    this.launcherPrefs,
  });

  @override
  State<GameLibraryPage> createState() => _GameLibraryPageState();
}

class _GameLibraryPageState extends State<GameLibraryPage> {
  Map<String, GameSaveOverview> _overviews = <String, GameSaveOverview>{};
  String? _lastPlayedGameId;
  bool _loading = true;

  List<GameEntry> get _activeGames =>
      widget.gamesProvider?.call() ?? widget.games ?? const <GameEntry>[];

  LauncherPreferences get _prefs =>
      widget.launcherPrefs ?? const LauncherPreferences();

  SaveStorage _storageFor(String gameId) => (widget.storageBuilder ??
      (String id) => SharedPreferencesSaveStorage(gameId: id))(gameId);

  @override
  void initState() {
    super.initState();
    unawaited(_loadOverviews());
  }

  @override
  void reassemble() {
    super.reassemble();
    // 帧后刷新：确保先读到热重载后的最新 installedGames 列表，再安全 setState 重绘卡片与存档摘要
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadOverviews());
    });
  }

  Future<void> _loadOverviews() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    final currentGames = _activeGames;
    final nextOverviews = <String, GameSaveOverview>{};
    for (final game in currentGames) {
      nextOverviews[game.id] = await GameSaveOverview.loadForGame(
        _storageFor(game.id),
      );
    }
    final lastId = await _prefs.getLastPlayedGameId();

    if (!mounted) return;
    setState(() {
      _overviews = nextOverviews;
      _lastPlayedGameId = lastId;
      _loading = false;
    });
  }

  Future<void> _openGame(GameEntry entry, {bool resumeAutoSave = false}) async {
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration:
            FluentMotion.durationOf(context, FluentMotion.navigation),
        reverseTransitionDuration:
            FluentMotion.durationOf(context, FluentMotion.retreat),
        pageBuilder: (routeContext, animation, secondaryAnimation) =>
            GameSessionPage(
          entry: entry,
          resumeAutoSave: resumeAutoSave,
          storageBuilder: widget.storageBuilder,
          launcherPrefs: _prefs,
          onExitToLibrary: () => Navigator.of(routeContext).pop(),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (MediaQuery.disableAnimationsOf(context)) return child;
          return FluentMotion.reveal(
            animation.drive(CurveTween(curve: FluentMotion.enterCurve)),
            child,
            verticalOffset: 0.022,
          );
        },
      ),
    );
    await _loadOverviews();
  }

  GameEntry? get _lastPlayedEntry {
    if (_lastPlayedGameId == null) return null;
    for (final g in _activeGames) {
      if (g.id == _lastPlayedGameId) return g;
    }
    return null;
  }

  String _formatSavedAt(String iso) {
    final parsed = DateTime.tryParse(iso)?.toLocal();
    if (parsed == null) return iso;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${parsed.year}-${two(parsed.month)}-${two(parsed.day)} '
        '${two(parsed.hour)}:${two(parsed.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final lastEntry = _lastPlayedEntry;
    final lastOverview = lastEntry == null ? null : _overviews[lastEntry.id];

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          decoration: const BoxDecoration(
            color: ConsolePalette.panel,
            border: Border(
              bottom: BorderSide(color: ConsolePalette.border),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompactBar = constraints.maxWidth < 520;
                if (isCompactBar) {
                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ERA 游戏库',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ConsolePalette.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_activeGames.length} 款已装配模块 · 本地持久化存档',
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
                      const SizedBox(width: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: ConsolePalette.textBody,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: _loadOverviews,
                        child: const Text('刷新', style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    const Text(
                      'ERA 游戏库',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Text(
                        '${_activeGames.length} 款已装配模块 · 本地持久化存档',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ConsolePalette.textMuted,
                          fontSize: 13,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: ConsolePalette.textBody,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: _loadOverviews,
                      child: const Text('刷新存档', style: TextStyle(fontSize: 13)),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;
          final horizontalPad = isWide ? 36.0 : 20.0;

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1060),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPad,
                  vertical: 28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 继续上次旅程横幅（仅当最近游玩游戏存在本地存档时展示）
                    if (lastEntry != null &&
                        lastOverview != null &&
                        lastOverview.hasProgress) ...[
                      _buildResumeBanner(lastEntry, lastOverview),
                      const SizedBox(height: 28),
                    ],

                    // 区块标题
                    Row(
                      children: [
                        const Text(
                          '已装配游戏',
                          style: TextStyle(
                            color: ConsolePalette.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            height: 1,
                            color: ConsolePalette.border,
                          ),
                        ),
                        if (_loading) ...[
                          const SizedBox(width: 12),
                          const Text(
                            '读取存档中...',
                            style: TextStyle(
                              color: ConsolePalette.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 模块化游戏卡片列表
                    if (_activeGames.isEmpty)
                      _buildEmptyState()
                    else
                      LayoutBuilder(
                        builder: (context, inner) {
                          const spacing = 18.0;
                          final twoCols = inner.maxWidth >= 720;
                          final cardWidth = twoCols
                              ? (inner.maxWidth - spacing) / 2
                              : inner.maxWidth;

                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final entry in _activeGames)
                                SizedBox(
                                  width: cardWidth,
                                  child: _buildGameCard(
                                    entry,
                                    _overviews[entry.id],
                                  ),
                                ),
                            ],
                          );
                        },
                      ),

                    const SizedBox(height: 36),
                    Container(
                      padding: const EdgeInsets.only(top: 14),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: ConsolePalette.border),
                        ),
                      ),
                      child: const Text(
                        '模块化目录：lib/games/ · 在 lib/games/games.dart 注册 GameEntry 即可装配新游戏 · 开发期按 Flutter 热重载键（r）无损刷新逻辑与文案',
                        style: TextStyle(
                          color: ConsolePalette.textMuted,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildResumeBanner(GameEntry entry, GameSaveOverview overview) {
    final latest = overview.autoSave ?? overview.latestSave;
    final accent = ConsolePalette.fromEngineColor(
      entry.accentColor,
      fallback: ConsolePalette.accent,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: ConsolePalette.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ConsolePalette.border),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '继续上次旅程 · ${entry.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ConsolePalette.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (latest != null) ...[
                const SizedBox(height: 4),
                Text(
                  '第 ${latest.meta.day} 天 · ${latest.meta.timeSlotName} · '
                  '${latest.meta.locationName} · \$${latest.meta.money} · '
                  '${_formatSavedAt(latest.meta.savedAtIso)}',
                  style: const TextStyle(
                    color: ConsolePalette.textMuted,
                    fontSize: 12.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ConsolePalette.accent,
              foregroundColor: ConsolePalette.canvas,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              minimumSize: const Size(0, 36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            onPressed: () => _openGame(
              entry,
              resumeAutoSave: overview.autoSave != null,
            ),
            child: Text(
              overview.autoSave != null ? '继续自动存档' : '进入游戏',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameCard(GameEntry entry, GameSaveOverview? overview) {
    final accent = ConsolePalette.fromEngineColor(
      entry.accentColor,
      fallback: ConsolePalette.accent,
    );
    final saveCount = overview?.totalSaves ?? 0;
    final latest = overview?.latestSave;
    final hasAutoSave = overview?.autoSave != null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ConsolePalette.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ConsolePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题与模块元数据（零胶囊标签，纯文本 · 分隔）
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ConsolePalette.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'v${entry.version} · ${entry.author} · '
            '${saveCount > 0 ? '$saveCount 个存档' : '暂无存档'}',
            style: const TextStyle(
              color: ConsolePalette.textMuted,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            entry.subtitle,
            style: TextStyle(
              color: accent,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            entry.description,
            style: const TextStyle(
              color: ConsolePalette.textBody,
              fontSize: 13.5,
              height: 1.55,
            ),
          ),
          if (entry.highlights.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              entry.highlights.join(' · '),
              style: const TextStyle(
                color: ConsolePalette.textMuted,
                fontSize: 12,
              ),
            ),
          ],

          const SizedBox(height: 16),
          Container(height: 1, color: ConsolePalette.border),
          const SizedBox(height: 12),

          // 最近存档状态
          Text(
            latest != null
                ? '最近进度：第 ${latest.meta.day} 天 · ${latest.meta.timeSlotName} · '
                    '${latest.meta.locationName} · ${_formatSavedAt(latest.meta.savedAtIso)}'
                : '尚未开始旅程',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ConsolePalette.textMuted,
              fontSize: 12,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),

          // 操作按钮组
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: ConsolePalette.canvas,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 38),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () => _openGame(entry, resumeAutoSave: false),
                child: const Text(
                  '进入游戏',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              if (hasAutoSave)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ConsolePalette.textPrimary,
                    side: const BorderSide(color: ConsolePalette.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  onPressed: () => _openGame(entry, resumeAutoSave: true),
                  child: const Text('继续自动存档', style: TextStyle(fontSize: 13)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: ConsolePalette.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ConsolePalette.border),
      ),
      child: const Text(
        '尚未注册任何游戏模块。请在 lib/games/games.dart 的 installedGames 中添加 GameEntry。',
        style: TextStyle(color: ConsolePalette.textMuted, fontSize: 13.5),
      ),
    );
  }
}
