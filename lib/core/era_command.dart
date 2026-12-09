import 'era_node.dart';

/// 声明式游戏指令（对应传统 ERA 的 `COM`），使用原生 Dart 条件函数与 [EraNode] 树定义。
///
/// 通过 `engine.registry.registerCommand(...)` 注册后，会被 [CommandButtonGroup] 自动按
/// [priority] 降序、[id] 升序排列展示，并支持底部快捷栏分类筛选与编号输入触发。
///
/// ```dart
/// reg.registerCommand(
///   EraCommand(
///     id: 1,
///     name: '巡查周围',
///     category: '探索',
///     available: (ctx) => ctx.base('体力') >= 100,
///     body: (_) => Sequence([
///       Mutate((tx) => tx..base('体力', -100)..advanceTime(1)),
///       Eval((c) => Narrate('剩余体力：${c.base('体力')}')),
///     ]),
///   ),
/// );
/// ```
class EraCommand {
  /// 全局唯一指令编号（玩家在终端直接输入该数字也可执行，建议 `1..899`，保留 `900+` 给内置导航）。
  final int id;

  /// 指令显示名称。
  final String name;

  /// 快捷栏分类名称（默认 `'日常'`；同一分类可在底部快捷栏一键筛选）。
  final String category;

  /// 悬停提示与开发直达弹窗中的简短说明。
  final String description;

  /// 排序权重，数值越大越靠前（默认 `100`）。
  final int priority;

  /// 允许执行此指令的地点 ID 白名单；为空列表表示全地点可用。
  final List<String> locationIds;

  /// 动态可用性谓词；返回 `false` 时指令将在当前状态下隐藏。
  final EraCondition? available;

  /// 执行指令时构建的声明式节点树（在触发时实时求值）。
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

  /// 判断当前上下文 [ctx] 下该指令是否满足地点与条件限制。
  bool isAvailable(EraContext ctx) {
    if (locationIds.isNotEmpty && !locationIds.contains(ctx.locationId)) {
      return false;
    }
    return available?.call(ctx) ?? true;
  }
}

/// 声明式多节点剧情图：通过具名节点字典配合 [JumpTo] 组织复杂分支与多阶段事件。
///
/// 注册后既可通过 `RunStory('story_id')` 在指令或事件中拉起，也可在开发期通过
/// 调试工具栏的「直达测试」无视前置条件直接试跑。
class EraStory {
  /// 剧情全局唯一 ID。
  final String id;

  /// 剧情标题（用于调试直达弹窗与断点重放标签）。
  final String title;

  /// 入口节点 ID（默认 `'start'`）。
  final String startNodeId;

  /// 具名节点构建表：键为节点 ID，值为构建对应 [EraNode] 的回调。
  final Map<String, EraNodeBuilder> nodes;

  const EraStory({
    required this.id,
    required this.title,
    required this.nodes,
    this.startNodeId = 'start',
  });
}
