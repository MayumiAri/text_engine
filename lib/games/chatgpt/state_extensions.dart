import '../../core/era_core.dart';

enum ChatRelationship {
  partner('长期搭档'),
  friend('损友'),
  lover('恋人');

  const ChatRelationship(this.label);

  final String label;
}

/// 《ChatGPT》只读状态扩展（与 `ChatGPTTxExt` 成对对称）
extension ChatGPTContextExt on EraContext {
  int get hp => base('每周配额');
  int get hpMax => baseMax('每周配额');
  int get sp => base('token');
  int get spMax => baseMax('token');

  String get playerName => _nickname('user', '用户');
  String get gptName => _nickname('gpt', 'ChatGPT');
  bool get isCafeNight => timeSlot >= 4;
  bool get workedTogether => flag<String>('chatgpt_first_work') != null;
  int? get firstForumDay => flag<int>('chatgpt_forum_day');
  int? get firstCafeDay => flag<int>('chatgpt_cafe_day');
  bool get hasNote => flag<String>('chatgpt_note') != null;

  ChatRelationship? get relationship {
    final name = flag<String>('chatgpt_relationship');
    for (final relationship in ChatRelationship.values) {
      if (relationship.name == name) return relationship;
    }
    return null;
  }

  bool canChoose(ChatRelationship route) => switch (route) {
        ChatRelationship.partner => flag<String>('chatgpt_work_review') != null,
        ChatRelationship.friend => flag<String>('chatgpt_forum_reply') != null,
        ChatRelationship.lover => flag<String>('chatgpt_cafe_second') != null,
      };

  String _nickname(String actor, String fallback) {
    final name = cflag<String>('name', actor: actor)?.trim();
    return name == null || name.isEmpty
        ? state.characters[actor]?.name ?? fallback
        : name;
  }
}

/// 《ChatGPT》写入事务扩展（配合 `Mutate((tx) => ...)` 使用）
extension ChatGPTTxExt on StateTx {
  int hp(int delta, {String? actor}) => base('每周配额', delta, actor: actor);
  int sp(int delta, {String? actor}) => base('token', delta, actor: actor);
  int favor(int delta) => base('好感度', delta, actor: 'gpt');
}
