import 'package:flutter/material.dart';

import 'core/era_core.dart';
import 'games/games.dart';
import 'storage/prefs_save_storage.dart';
import 'ui/desktop_window.dart';
import 'ui/game_library_page.dart';
import 'ui/game_session_page.dart';
import 'ui/theme.dart';

Future<void> main() => runEraGame();

Future<void> runEraGame({GameEntry? initialGame}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final desktopFrame = await configureWindowsFrame(
    initialGame?.title ?? EraGameApp.libraryTitle,
  );
  runApp(EraGameApp(initialGame: initialGame, desktopFrame: desktopFrame));
}

class EraGameApp extends StatelessWidget {
  static const libraryTitle = 'ERA 文字游戏';

  final List<GameEntry>? games;
  final GameEntry? initialGame;
  final SaveStorage Function(String gameId)? storageBuilder;
  final LauncherPreferences? launcherPrefs;
  final bool desktopFrame;

  const EraGameApp({
    super.key,
    this.games,
    this.initialGame,
    this.storageBuilder,
    this.launcherPrefs,
    this.desktopFrame = false,
  });

  @override
  Widget build(BuildContext context) {
    final targetGame = initialGame;
    final title = targetGame?.title ?? libraryTitle;

    return MaterialApp(
      title: title,
      debugShowCheckedModeBanner: false,
      theme: buildConsoleTheme(),
      builder: desktopFrame
          ? (context, child) => DesktopWindowFrame(title: title, child: child!)
          : null,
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
