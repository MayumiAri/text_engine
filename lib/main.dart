import 'package:flutter/material.dart';

import 'core/era_core.dart';
import 'games/games.dart';
import 'storage/prefs_save_storage.dart';
import 'ui/game_library_page.dart';
import 'ui/game_session_page.dart';
import 'ui/theme.dart';

void main() {
  // 默认以「游戏合集主页」启动；
  // 若希望打包为单款独立游戏分发，只需传入 initialGame，例如：
  // runApp(const EraGameApp(initialGame: starportChronicleGame));
  runApp(const EraGameApp());
}

class EraGameApp extends StatelessWidget {
  final List<GameEntry>? games;
  final GameEntry? initialGame;
  final SaveStorage Function(String gameId)? storageBuilder;
  final LauncherPreferences? launcherPrefs;

  const EraGameApp({
    super.key,
    this.games,
    this.initialGame,
    this.storageBuilder,
    this.launcherPrefs,
  });

  @override
  Widget build(BuildContext context) {
    final targetGame = initialGame;

    return MaterialApp(
      title: targetGame != null ? targetGame.title : 'ERA 游戏库 · 声明式文字游戏引擎',
      debugShowCheckedModeBanner: false,
      theme: buildConsoleTheme(),
      home: targetGame != null
          ? GameSessionPage(
              entry: targetGame,
              storageBuilder: storageBuilder,
              launcherPrefs: launcherPrefs,
            )
          : GameLibraryPage(
              games: games,
              gamesProvider: games == null ? () => installedGames : null,
              storageBuilder: storageBuilder,
              launcherPrefs: launcherPrefs,
            ),
    );
  }
}
