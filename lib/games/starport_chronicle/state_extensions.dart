import '../../core/era_core.dart';

/// 《星港纪事》只读状态扩展（与下方 `StarportTxExt` 严格成对对称）
extension StarportContextExt on EraContext {
  int get hp => base('体力');
  int get hpMax => baseMax('体力');
  int get sp => base('气力');
  int get spMax => baseMax('气力');
  int get sanity => base('理智');

  int get favor => targetBase('好感度');
  int favorOf(String actorId) => base('好感度', actor: actorId);

  bool get astrolabeDecoded => flag<bool>('astrolabe_decoded') == true;
}

/// 《星港纪事》写入事务扩展（配合 `Mutate((tx) => ...)` 使用）
extension StarportTxExt on StateTx {
  int hp(int delta, {String? actor}) => base('体力', delta, actor: actor);
  int sp(int delta, {String? actor}) => base('气力', delta, actor: actor);
  int sanity(int delta, {String? actor}) => base('理智', delta, actor: actor);
  int favor(int delta, {String actor = 'target'}) =>
      base('好感度', delta, actor: actor);
}
