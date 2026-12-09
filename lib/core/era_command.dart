import 'era_node.dart';

/// 声明式游戏指令（对应 ERA 的 COM，使用原生 Dart 条件与 EraNode 树）
class EraCommand {
  final int id;
  final String name;
  final String category;
  final String description;
  final int priority;
  final List<String> locationIds;
  final EraCondition? available;
  final EraNodeBuilder body;

  const EraCommand({
    required this.id,
    required this.name,
    required this.body,
    this.category = '日常',
    this.description = '',
    this.priority = 100,
    this.locationIds = const <String>[],
    this.available,
  });

  bool isAvailable(EraContext ctx) {
    if (locationIds.isNotEmpty && !locationIds.contains(ctx.locationId)) {
      return false;
    }
    return available?.call(ctx) ?? true;
  }
}

/// 声明式多节点剧情图（通过 Map 组织具名节点，配合 JumpTo 实现复杂网状剧情）
class EraStory {
  final String id;
  final String title;
  final String startNodeId;
  final Map<String, EraNodeBuilder> nodes;

  const EraStory({
    required this.id,
    required this.title,
    required this.nodes,
    this.startNodeId = 'start',
  });
}
