import '../../core/era_core.dart';

/// 《飞爸坟前》只读状态扩展（与 `FeibaTxExt` 成对对称）
extension FeibaContextExt on EraContext {
  String get name => master.name;
  int get hp => base('体力');
  int get hpMax => baseMax('体力');
  int get sp => base('气力');
  int get spMax => baseMax('气力');
  int get favor => targetBase('好感度');
}

/// 《飞爸坟前》写入事务扩展（配合 `Mutate((tx) => ...)` 使用）
extension FeibaTxExt on StateTx {
  int hp(int delta, {String? actor}) => base('体力', delta, actor: actor);
  int sp(int delta, {String? actor}) => base('气力', delta, actor: actor);
  int favor(int delta, {String actor = 'target'}) =>
      base('好感度', delta, actor: actor);
}
