import 'dart:math';

import 'game_state.dart';
import 'text_buffer.dart';
import 'text_span.dart';

/// 属性检定结果分级
enum CheckOutcome {
  criticalSuccess,
  success,
  failure,
  criticalFailure,
}

extension CheckOutcomeLabel on CheckOutcome {
  String get label {
    switch (this) {
      case CheckOutcome.criticalSuccess:
        return '大成功';
      case CheckOutcome.success:
        return '成功';
      case CheckOutcome.failure:
        return '失败';
      case CheckOutcome.criticalFailure:
        return '大失败';
    }
  }

  bool get isSuccess =>
      this == CheckOutcome.criticalSuccess || this == CheckOutcome.success;

  EngineColor get color {
    switch (this) {
      case CheckOutcome.criticalSuccess:
        return EngineColor.amber;
      case CheckOutcome.success:
        return EngineColor.emerald;
      case CheckOutcome.failure:
        return EngineColor.muted;
      case CheckOutcome.criticalFailure:
        return EngineColor.crimson;
    }
  }
}

/// 属性检定请求（计算公式：`NdM + (能力等级 + 装备加成) × abilityMultiplier + 命中特质加值 + flatModifier`）。
class CheckRequest {
  /// 检定展示名称（如 `'遗迹搜寻'`、`'星图破译'`）。
  final String label;

  /// 执行检定的角色标识：`'master'`、`'target'` 或角色 ID。
  final String actor;

  /// 参与检定的能力键名（对应角色 `abilities` 字典）；为空字符串表示纯掷骰检定。
  final String abilityKey;

  /// 检定难度目标值（DC），总计 `>= difficulty` 视为成功。
  final int difficulty;

  /// 掷骰颗数（默认 `1`）。
  final int diceCount;

  /// 单颗骰子面数（默认 `20`，即 `1d20`）。
  final int diceSides;

  /// 能力等级倍率（默认 `2`）。
  final int abilityMultiplier;

  /// 额外固定修正值（可为负，默认 `0`）。
  final int flatModifier;

  /// 特质修正映射表：当角色拥有对应特质时累加其修正值。
  final Map<String, int> talentBonuses;

  const CheckRequest({
    required this.label,
    required this.abilityKey,
    required this.difficulty,
    this.actor = 'master',
    this.diceCount = 1,
    this.diceSides = 20,
    this.abilityMultiplier = 2,
    this.flatModifier = 0,
    this.talentBonuses = const <String, int>{},
  });
}

/// 属性检定详细结果（保留透明公式明细，便于控制台展示与确定性单元测试断言）。
class CheckResult {
  final CheckRequest request;
  final String actorName;
  final List<int> rolls;
  final int diceTotal;
  final int abilityLevel;
  final int equipmentBonus;
  final int talentBonus;
  final List<String> triggeredTalents;
  final int flatModifier;
  final int total;
  final CheckOutcome outcome;

  const CheckResult({
    required this.request,
    required this.actorName,
    required this.rolls,
    required this.diceTotal,
    required this.abilityLevel,
    required this.equipmentBonus,
    required this.talentBonus,
    required this.triggeredTalents,
    required this.flatModifier,
    required this.total,
    required this.outcome,
  });

  bool get isSuccess => outcome.isSuccess;

  String get breakdownText {
    final parts = <String>[
      '${request.diceCount}d${request.diceSides}(${rolls.join('+')})=$diceTotal',
    ];
    final effectiveAbl = abilityLevel + equipmentBonus;
    if (request.abilityKey.isNotEmpty) {
      final equipSuffix = equipmentBonus != 0 ? '(含装备+$equipmentBonus)' : '';
      parts.add(
        '${request.abilityKey}$effectiveAbl$equipSuffix×${request.abilityMultiplier}=${effectiveAbl * request.abilityMultiplier}',
      );
    }
    if (talentBonus != 0) {
      final sign = talentBonus > 0 ? '+' : '';
      parts.add('特质(${triggeredTalents.join('/')}):$sign$talentBonus');
    }
    if (flatModifier != 0) {
      final sign = flatModifier > 0 ? '+' : '';
      parts.add('修正:$sign$flatModifier');
    }
    return '${parts.join(' + ')} = $total / DC ${request.difficulty}';
  }
}

/// 装备能力加成提供器签名（避免与物品系统产生循环依赖）
typedef EquipmentBonusProvider = int Function(Character character, String abilityKey);

/// 掷骰与属性检定系统（支持注入固定种子 Random 便于确定性测试）
class CheckSystem {
  final Random _rng;
  EquipmentBonusProvider? equipmentBonusProvider;

  CheckSystem({Random? rng, this.equipmentBonusProvider}) : _rng = rng ?? Random();

  Character? _resolveActor(GameState state, String actor) {
    if (actor == 'master') return state.master;
    if (actor == 'target') return state.target;
    return state.characters[actor];
  }

  /// 执行检定并返回透明明细
  CheckResult perform(GameState state, CheckRequest request) {
    final character = _resolveActor(state, request.actor) ?? state.master;
    final count = request.diceCount < 1 ? 1 : request.diceCount;
    final sides = request.diceSides < 2 ? 2 : request.diceSides;

    final rolls = List<int>.generate(count, (_) => _rng.nextInt(sides) + 1);
    final diceTotal = rolls.fold<int>(0, (sum, r) => sum + r);

    final abilityLevel = request.abilityKey.isEmpty ? 0 : character.getAbl(request.abilityKey);
    final equipmentBonus =
        (request.abilityKey.isEmpty || equipmentBonusProvider == null)
            ? 0
            : equipmentBonusProvider!(character, request.abilityKey);
    final abilityContribution = (abilityLevel + equipmentBonus) * request.abilityMultiplier;

    int talentBonus = 0;
    final triggeredTalents = <String>[];
    request.talentBonuses.forEach((talentKey, bonus) {
      if (character.hasTalent(talentKey)) {
        talentBonus += bonus;
        triggeredTalents.add(talentKey);
      }
    });

    final total = diceTotal + abilityContribution + talentBonus + request.flatModifier;

    final maxPossibleDice = count * sides;
    final minPossibleDice = count;

    final CheckOutcome outcome;
    if (diceTotal == maxPossibleDice && total >= request.difficulty) {
      outcome = CheckOutcome.criticalSuccess;
    } else if (diceTotal == minPossibleDice && total < request.difficulty) {
      outcome = CheckOutcome.criticalFailure;
    } else if (total >= request.difficulty) {
      outcome = CheckOutcome.success;
    } else {
      outcome = CheckOutcome.failure;
    }

    return CheckResult(
      request: request,
      actorName: character.name,
      rolls: rolls,
      diceTotal: diceTotal,
      abilityLevel: abilityLevel,
      equipmentBonus: equipmentBonus,
      talentBonus: talentBonus,
      triggeredTalents: triggeredTalents,
      flatModifier: request.flatModifier,
      total: total,
      outcome: outcome,
    );
  }

  /// 将检定明细格式化打印至控制台缓冲区
  void printResult(TextBuffer buffer, CheckResult result) {
    buffer.batch(() {
      buffer.print(
        '【检定 · ${result.request.label}】 ',
        color: EngineColor.sky,
        bold: true,
      );
      buffer.print(
        '[${result.outcome.label}] ',
        color: result.outcome.color,
        bold: true,
      );
      buffer.printL(result.breakdownText, EngineColor.muted);
    });
  }
}
