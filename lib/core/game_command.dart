import 'check_system.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'rule_engine.dart';
import 'script_runner.dart';
import 'text_buffer.dart';
import 'text_span.dart';

/// 指令执行上下文（把引擎所有扩展能力以统一、清晰的方式暴露给指令作者）
class CommandContext {
  final GameState state;
  final TextBuffer buffer;
  final CheckSystem checks;
  final RuleEngine rules;
  final InventoryService inventory;
  final ShopService shops;
  final ScriptRunnerHost host;

  const CommandContext({
    required this.state,
    required this.buffer,
    required this.checks,
    required this.rules,
    required this.inventory,
    required this.shops,
    required this.host,
  });

  /// 等待玩家输入（点击按钮或键入编号/文本）
  Future<dynamic> waitInput({String? prompt}) => host.waitInput(prompt: prompt);

  /// 暂停等待玩家点击或按回车继续
  Future<void> waitAnyKey({String prompt = '点击或按回车继续...'}) =>
      host.waitAnyKey(prompt: prompt);

  /// 在指令中快捷发起一次多项选择并返回选中索引
  Future<int> choose(List<String> options, {String? title}) async {
    if (title != null && title.isNotEmpty) {
      buffer.printL(title, EngineColor.brightText, true);
    }
    buffer.batch(() {
      for (int i = 0; i < options.length; i++) {
        buffer.printButtonL('[$i] ${options[i]}', i, color: EngineColor.accent);
      }
    });
    while (true) {
      final raw = await waitInput(prompt: '请选择编号');
      final idx = raw is int ? raw : int.tryParse(raw.toString());
      if (idx != null && idx >= 0 && idx < options.length) {
        return idx;
      }
      buffer.printL('无效选项，请输入 0 - ${options.length - 1}。', EngineColor.crimson);
    }
  }

  /// 执行属性检定并自动向控制台输出明细
  CheckResult performCheck(CheckRequest request, {bool printBreakdown = true}) {
    final result = checks.perform(state, request);
    if (printBreakdown) {
      checks.printResult(buffer, result);
    }
    return result;
  }

  /// 推进时间并触发引擎生命周期事件
  Future<void> advanceTime([int slots = 1]) => host.onAdvanceTime(slots);

  /// 切换所在地点并触发地点变更事件
  Future<void> moveTo(String locationId) => host.onChangeLocation(locationId);

  /// 运行已注册的剧情剧本
  Future<void> runScript(String scriptId) => host.runScriptById(scriptId);
}

/// 游戏行动/指令基类（对应 ERA 的 COM，既可由 Dart 继承，也可由 JSON 数据驱动生成）
abstract class GameCommand {
  final int id;
  final String name;
  final String category;
  final String description;
  final int priority;
  final List<String> locationIds;

  const GameCommand({
    required this.id,
    required this.name,
    this.category = '日常',
    this.description = '',
    this.priority = 100,
    this.locationIds = const <String>[],
  });

  /// 能否在当前地点与状态下显示/执行（默认自动校验 locationIds）
  bool isAvailable(GameState state) {
    if (locationIds.isNotEmpty && !locationIds.contains(state.currentLocationId)) {
      return false;
    }
    return true;
  }

  /// 执行指令逻辑
  Future<void> execute(CommandContext ctx);
}

/// 数据驱动指令：直接由 JSON 配置生成，无需编写 Dart 子类即可扩展新指令。
class DataDrivenCommand extends GameCommand {
  final Condition? availableWhen;
  final List<Effect> effects;
  final String? scriptId;
  final RuleEngine _rules;

  const DataDrivenCommand({
    required super.id,
    required super.name,
    super.category = '日常',
    super.description = '',
    super.priority = 100,
    super.locationIds = const <String>[],
    this.availableWhen,
    this.effects = const <Effect>[],
    this.scriptId,
    RuleEngine rules = const RuleEngine(),
  }) : _rules = rules;

  factory DataDrivenCommand.fromJson(
    Map<String, dynamic> json, {
    RuleEngine rules = const RuleEngine(),
  }) {
    final rawLocations = (json['locationIds'] as List<dynamic>?) ?? const <dynamic>[];
    final rawEffects = (json['effects'] as List<dynamic>?) ?? const <dynamic>[];
    return DataDrivenCommand(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      category: (json['category'] as String?) ?? '日常',
      description: (json['description'] as String?) ?? '',
      priority: (json['priority'] as num?)?.toInt() ?? 100,
      locationIds: rawLocations.map((e) => e.toString()).toList(),
      availableWhen: json['availableWhen'] is Map
          ? Condition.fromJson(Map<String, dynamic>.from(json['availableWhen'] as Map))
          : null,
      effects: rawEffects
          .map((e) => Effect.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      scriptId: json['scriptId'] as String?,
      rules: rules,
    );
  }

  @override
  bool isAvailable(GameState state) {
    if (!super.isAvailable(state)) return false;
    return _rules.evaluate(availableWhen, state);
  }

  @override
  Future<void> execute(CommandContext ctx) async {
    if (effects.isNotEmpty) {
      await ctx.rules.applyEffects(effects, ctx.host);
    }
    if (scriptId != null && scriptId!.isNotEmpty) {
      await ctx.runScript(scriptId!);
    }
  }
}
