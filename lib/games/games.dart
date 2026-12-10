import '../core/game_entry.dart';
import 'f8fq/feiba.dart';
import 'starport_chronicle/starport_chronicle.dart';
import 'starter_template/starter_template.dart';
import 'chatgpt/chat_gpt.dart';

export 'f8fq/feiba.dart';
export 'starport_chronicle/starport_chronicle.dart';
export 'starter_template/starter_template.dart';
export 'chatgpt/chat_gpt.dart';

/// 已装配到游戏库主页的全部游戏模块清单。
///
/// 采用顶层 getter 而非 `final` 变量，确保开发期触发 Flutter 热重载（r）时，
/// 新增游戏模块或修改 `GameEntry` 的标题/简介/标签能够立即在游戏库主页生效，无需 Hot Restart。
///
/// 接入新游戏只需两步：
/// 1. 在 `lib/games/<your_game>/` 下编写 `EraModule` 并导出一个 `GameEntry`；
/// 2. 在此文件 `import` / `export` 并将该 `GameEntry` 添加到下方 `installedGames` getter 列表中。
List<GameEntry> get installedGames => <GameEntry>[
  starportChronicleGame,
  starterTemplateGame,
  feiBaFenQianGame,
  chatGPTGame,
];

/// 根据游戏 ID 动态检索最新的 `GameEntry`（供运行中会话在热重载时同步最新工厂与元数据）
GameEntry? findInstalledGame(String gameId) {
  for (final game in installedGames) {
    if (game.id == gameId) return game;
  }
  return null;
}
