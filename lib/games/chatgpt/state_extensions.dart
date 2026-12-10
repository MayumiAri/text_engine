import '../../core/era_core.dart';

/// 《ChatGPT》只读状态扩展（与 `ChatGPTTxExt` 成对对称）
extension ChatGPTContextExt on EraContext {
  int get hp => base('每周配额');
  int get hpMax => baseMax('每周配额');
  int get sp => base('token');
  int get spMax => baseMax('token');
  int get favor => targetBase('好感度');
}

/// 《ChatGPT》写入事务扩展（配合 `Mutate((tx) => ...)` 使用）
extension ChatGPTTxExt on StateTx {
  int hp(int delta, {String? actor}) => base('每周配额', delta, actor: actor);
  int sp(int delta, {String? actor}) => base('token', delta, actor: actor);
  int favor(int delta, {String actor = 'target'}) =>
      base('好感度', delta, actor: actor);
}
