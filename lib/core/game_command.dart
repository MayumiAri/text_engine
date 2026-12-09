import 'game_state.dart';
import 'text_buffer.dart';

/// 游戏行动/指令定义 (类似 ERA 的 COM)
abstract class GameCommand {
  final int id;
  final String name;
  final String category;

  const GameCommand({
    required this.id,
    required this.name,
    this.category = '日常',
  });

  /// 能否显示/执行（前置条件判定）
  bool isAvailable(GameState state);

  /// 执行指令逻辑
  Future<void> execute(GameState state, TextBuffer buffer);
}

