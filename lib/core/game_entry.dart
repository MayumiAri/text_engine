import 'engine.dart';
import 'text_span.dart';

/// 独立游戏模块的统一清单描述符。
///
/// 每款游戏以独立子目录部署在 `lib/games/<game_id>/` 下，在入口文件导出一个 `GameEntry`，
/// 再于 `lib/games/games.dart` 的 `installedGames` 列表中追加一行即可接入游戏库主页；
/// 或直接传给 `EraGameApp(initialGame: myGame)` 以单款游戏模式独立打包分发。
class GameEntry {
  /// 游戏全局唯一标识符，同时用作本地 `shared_preferences` 存档的隔离命名空间前缀。
  final String id;

  /// 游戏库卡片与窗口展示的主标题。
  final String title;

  /// 副标题或一句话卖点。
  final String subtitle;

  /// 游戏库卡片展示的详细介绍文案。
  final String description;

  /// 语义化版本号（如 `'1.0.0'`）。
  final String version;

  /// 作者或团队署名。
  final String author;

  /// 卡片强调色（作用于按钮主色与标识点）。
  final EngineColor accentColor;

  /// 展示在卡片底部的精简亮点标签（以 `·` 分隔呈现）。
  final List<String> highlights;

  /// 模组工厂函数：每次启动会话或触发 Flutter 热重载时构造最新 [EraModule] 实例。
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
