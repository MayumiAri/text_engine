import 'package:text_engine/games/f8fq/feiba.dart';

import '../core/game_entry.dart';
import 'starport_chronicle/starport_chronicle.dart';
import 'starter_template/starter_template.dart';

export 'starport_chronicle/starport_chronicle.dart';
export 'starter_template/starter_template.dart';

/// 已装配到游戏库主页的全部游戏模块清单。
///
/// 接入新游戏只需两步：
/// 1. 在 `lib/games/<your_game>/` 下编写 `EraModule` 并导出一个 `const GameEntry`；
/// 2. 在此文件 `import` / `export` 并将该 `GameEntry` 添加到下方 `installedGames` 列表中。
final List<GameEntry> installedGames = <GameEntry>[
  starportChronicleGame,
  starterTemplateGame,
  feiBaFenQianGame,
];
