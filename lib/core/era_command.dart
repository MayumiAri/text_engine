import 'era_node.dart';

/// 可选的行动成本，可供界面预览和引擎结算复用。
class CommandCost {
  final String label;
  final EraCondition canPay;
  final void Function(StateTx tx) pay;

  const CommandCost({
    required this.label,
    required this.canPay,
    required this.pay,
  });

  factory CommandCost.base(String key, int amount, {String? actor}) {
    if (amount <= 0) throw ArgumentError.value(amount, 'amount', '必须大于零');
    return CommandCost(
      label: '$key $amount',
      canPay: (ctx) => ctx.base(key, actor: actor) >= amount,
      pay: (tx) => tx.base(key, -amount, actor: actor),
    );
  }
}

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

  /// 地点之外的展示条件，例如剧情解锁或互动对象是否在场。
  final EraCondition? visibleWhen;

  /// 执行条件。失败时可通过 [disabledReason] 保留灰色选项。
  final EraCondition? available;

  /// 执行条件失败时向玩家说明原因。返回空字符串或 null 时隐藏指令。
  final String? Function(EraContext ctx)? disabledReason;
  final CommandCost? cost;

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
    this.visibleWhen,
    this.available,
    this.disabledReason,
    this.cost,
  });

  String get preview => [
        if (description.isNotEmpty) description,
        if (cost != null) '消耗 ${cost!.label}',
      ].join(' · ');

  /// null 表示隐藏，空字符串表示可执行，其他值是暂不可用的原因。
  String? availability(EraContext ctx) {
    if ((locationIds.isNotEmpty && !locationIds.contains(ctx.locationId)) ||
        visibleWhen?.call(ctx) == false) {
      return null;
    }
    if (available?.call(ctx) == false) {
      final reason = disabledReason?.call(ctx)?.trim();
      return reason == null || reason.isEmpty ? null : reason;
    }
    final commandCost = cost;
    if (commandCost != null && !commandCost.canPay(ctx)) {
      return '需要 ${commandCost.label}';
    }
    return '';
  }

  bool isAvailable(EraContext ctx) => availability(ctx) == '';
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
