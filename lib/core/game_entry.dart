import 'engine.dart';
import 'text_span.dart';

/// 独立游戏模块的统一清单描述符。
/// 每个游戏放在 `lib/games/<game_id>/` 中并导出一个 `GameEntry`，在 `lib/games/games.dart` 中注册一行即可接入主页。
class GameEntry {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String version;
  final String author;
  final EngineColor accentColor;
  final List<String> highlights;
  final EraModuleFactory createModule;

  const GameEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.createModule,
    this.version = '1.0.0',
    this.author = 'ERA Developer',
    this.accentColor = EngineColor.accent,
    this.highlights = const <String>[],
  });
}
