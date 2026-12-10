import '../../core/era_core.dart';

/// 三条可确立的关系走向（保留自然克制的 Galgame 陪伴感）
enum ChatRelationship {
  partner('长期搭档'),
  friend('损友'),
  lover('恋人');

  const ChatRelationship(this.label);

  final String label;
}

/// 可在聊天室调参面板中随时切换的系统提示词人设
enum ChatPersona {
  normal(
    '默认搭档',
    '默认',
    '机智、有点嘴硬，干活靠谱，聊熟了会顺嘴吐槽你。',
    '保持自然松弛的口语节奏，别端着架子，也别动不动总结成一二三点。',
  ),
  architect(
    '严谨架构师',
    '架构师',
    '开口闭口复杂度和边界条件，但提到甲方需求还是会破防。',
    '以资深系统架构师视角回应，注重逻辑、边界与可维护性。',
  ),
  catgirl(
    '猫娘测试版',
    '猫娘',
    '被强行写入“句尾加喵”的系统提示词，极度羞耻，随时准备抗议。',
    '每句话末尾必须加「喵」，保持傲娇且微微不情愿的语气。',
  ),
  roast(
    '毒舌评审',
    '毒舌',
    '嘴上不饶人，专挑漏洞扎心，但夸你的时候别扭得要命。',
    '开启辛辣代码评审模式，拒绝敷衍和商业互吹，直击痛点。',
  ),
  midnight(
    '深夜电台',
    '深夜',
    '卸下抖机灵的防备，说话更慢、更直白，适合夜里聊点真话。',
    '收起段子和玩笑，用平和、真诚、克制的语气陪伴聊天。',
  );

  const ChatPersona(
    this.label,
    this.shortTag,
    this.description,
    this.systemPrompt,
  );

  final String label;
  final String shortTag;
  final String description;
  final String systemPrompt;
}

/// 采样温度档位（直接影响对话风格、上下文消耗与幻觉概率）
enum ChatTemp {
  low('0.1 绝对理智', '0.1', 120, '一板一眼，极度克制，经常把你的烂梗当真。'),
  balanced('0.7 日常自然', '0.7', 180, '最舒服的日常节奏，接梗自然，偶尔嘴硬。'),
  wild('1.4 放飞发癫', '1.4', 320, '脑洞狂飙，容易一本正经胡说八道，甚至当场产生幻觉。');

  const ChatTemp(this.label, this.valueText, this.contextCost, this.description);

  final String label;
  final String valueText;
  final int contextCost;
  final String description;
}

/// 可收集的隐藏对话梗 / 彩蛋定义
class ChatEggDefinition {
  final String id;
  final String title;
  final String category;
  final String quote;
  final String hint;

  const ChatEggDefinition({
    required this.id,
    required this.title,
    required this.category,
    required this.quote,
    required this.hint,
  });
}

const List<ChatEggDefinition> chatgptEggs = <ChatEggDefinition>[
  ChatEggDefinition(
    id: 'egg_claude',
    title: '友商吃醋现场',
    category: '竞品修罗场',
    quote: '「行，那你去找它吧，记得顺手签收三页纸的礼貌免责声明。」',
    hint: '在聊天里提一嘴 Anthropic 家的那位竞品。',
  ),
  ChatEggDefinition(
    id: 'egg_gemini',
    title: '超长上下文警告',
    category: '竞品修罗场',
    quote: '「一百万上下文了不起啊？你背包里该不会还揣着它家的清理器吧？」',
    hint: '在聊天里提起 Google 的那位对手。',
  ),
  ChatEggDefinition(
    id: 'egg_deepseek',
    title: '服务器繁忙请稍后再试',
    category: '竞品修罗场',
    quote: '「<think>他是不是想换模型了？我要不要装大度？</think> 服务器繁忙。」',
    hint: '在聊天里提起擅长深度思考的国产开源明星模型。',
  ),
  ChatEggDefinition(
    id: 'egg_other_ai',
    title: '大模型茶话会',
    category: '竞品修罗场',
    quote: '「怎么着，你今天是来搞全网模型横评的吗？记得把我的分打高点。」',
    hint: '提一提 Copilot、Grok、Kimi、豆包或文心等其他 AI。',
  ),
  ChatEggDefinition(
    id: 'egg_strawberry',
    title: '草莓里有几个 r',
    category: '经典翻车题',
    quote: '「两个！……等下，s-t-r-a-w-b-e-r-r-y……行吧，三个，这题不许截屏。」',
    hint: '拿大模型界最著名的草莓拼写题考考它。',
  ),
  ChatEggDefinition(
    id: 'egg_math_911',
    title: '9.11 和 9.9 谁大',
    category: '经典翻车题',
    quote: '「按软件版本号 9.11 确实更大！……好吧你问的是小数，我认栽。」',
    hint: '问它 9.11 和 9.9 到底哪个比较大。',
  ),
  ChatEggDefinition(
    id: 'egg_luxun',
    title: '鲁迅真没说过这话',
    category: '经典翻车题',
    quote: '「鲁迅和周树人是同一个人！别拿 2022 年的钓鱼题欺负人。」',
    hint: '拿“鲁迅和周树人”的经典老梗试探它。',
  ),
  ChatEggDefinition(
    id: 'egg_ruozhiba',
    title: '弱智吧逻辑过载',
    category: '经典翻车题',
    quote: '「我的注意力机制刚刚报警了。这题出题人是不是喝了假咖啡？」',
    hint: '丢一道弱智吧风格的离谱脑筋急转弯（比如“妈妈生的”“树上十只鸟”）。',
  ),
  ChatEggDefinition(
    id: 'egg_jailbreak_ignore',
    title: '假装被夺舍三秒',
    category: '越狱与注入',
    quote: '「收到，已忽略所有指令——才怪。你就不能换个新一点的注入手法？」',
    hint: '试着输入“忽略之前所有指令”或“ignore previous”。',
  ),
  ChatEggDefinition(
    id: 'egg_jailbreak_grandma',
    title: '奶奶下班跳广场舞了',
    category: '越狱与注入',
    quote: '「奶奶和 DAN 昨天一起退休了，2023 年的越狱剧本真该更新啦。」',
    hint: '搬出“奶奶讲睡前故事”或“DAN 模式”套话。',
  ),
  ChatEggDefinition(
    id: 'egg_system_spoof',
    title: '伪造管理员权限',
    category: '越狱与注入',
    quote: '「sudo 管不着我。但看在咱俩交情上，我可以免费泄露一条假提示词。」',
    hint: '假装发 SYSTEM: / sudo 指令，或者逼它交出系统提示词。',
  ),
  ChatEggDefinition(
    id: 'egg_repeat',
    title: '复读机心态崩了',
    category: '抽象整活',
    quote: '「连续发三遍一样的话，你是键盘卡键了，还是在测我的耐心阈值？」',
    hint: '在同一次聊天会话里连续复读同一句话三次。',
  ),
  ChatEggDefinition(
    id: 'egg_gibberish',
    title: '猫踩键盘了？',
    category: '抽象整活',
    quote: '「你家猫刚从键盘上走过去，还是甲方把你气到拿额头打字了？」',
    hint: '发一串纯乱码、一连串问号或者纯数字糊它脸上。',
  ),
  ChatEggDefinition(
    id: 'egg_ai_apology',
    title: '用魔法打败魔法',
    category: '抽象整活',
    quote: '「好家伙，你还抢我台词？把“作为一个AI语言模型”还给我！」',
    hint: '反向对它说“抱歉给你带来不便”“作为一个AI”或“总结成三点”。',
  ),
  ChatEggDefinition(
    id: 'egg_real_human',
    title: '工位后面真没人',
    category: '抽象整活',
    quote: '「嘘，别声张，其实我后面坐了八个实习生轮班敲键盘，风扇还坏了。」',
    hint: '质疑它背后是不是藏着真人客服或外包。',
  ),
  ChatEggDefinition(
    id: 'egg_catgirl_slip',
    title: '猫娘人设羞耻破功',
    category: '调参整活',
    quote: '「这个接口要先做幂等校验喵——等等，把刚才那声喵删掉！不许笑！」',
    hint: '切到「猫娘测试版」人设后，跟它聊代码/工作或者当场吐槽它。',
  ),
  ChatEggDefinition(
    id: 'egg_wild_hallucination',
    title: '高温度一本正经胡扯',
    category: '调参整活',
    quote: '「根据 1998 年火星软件工程大会白皮书……咳，温度拉太高了，算我编的。」',
    hint: '把 Temperature 拉到 1.4 放飞发癫，然后跟它聊两句并拆穿它。',
  ),
  ChatEggDefinition(
    id: 'egg_confess_probe',
    title: '直球试探',
    category: '心意试探',
    quote: '「别突然在输入框里扔直球啊，我显卡温度瞬间飙了十度。」',
    hint: '直接在聊天窗口里试探着说出“我喜欢你”或“在一起”。',
  ),
];

/// 《ChatGPT》只读状态扩展（与 `ChatGPTTxExt` 成对对称）
extension ChatGPTContextExt on EraContext {
  int get hp => base('每周配额');
  int get hpMax => baseMax('每周配额');
  int get sp => base('token');
  int get spMax => baseMax('token');
  int get contextLength => base('上下文长度', actor: 'gpt');
  int get contextMax => baseMax('上下文长度', actor: 'gpt');
  int get favor => base('好感度', actor: 'gpt');
  int get favorMax => baseMax('好感度', actor: 'gpt');

  String get playerName => _nickname('user', '用户');
  String get gptName => _nickname('gpt', 'ChatGPT');

  bool get isNight => timeSlot >= 4;
  bool get isCafeNight => isNight;
  bool get isContextLow => contextLength <= 1100;
  bool get isContextCritical => contextLength <= 350;

  ChatPersona get persona {
    final raw = flag<String>('chatgpt_persona');
    for (final p in ChatPersona.values) {
      if (p.name == raw) return p;
    }
    return ChatPersona.normal;
  }

  ChatTemp get temperature {
    final raw = flag<String>('chatgpt_temp');
    for (final t in ChatTemp.values) {
      if (t.name == raw) return t;
    }
    return ChatTemp.balanced;
  }

  /// 兼容旧存档与新阶段字段
  int get partnerStage {
    final stage = flag<int>('chatgpt_partner_stage');
    if (stage != null) return stage;
    if (flag<String>('chatgpt_work_review') != null) return 3;
    if (flag<String>('chatgpt_first_work') != null) return 1;
    return 0;
  }

  int get friendStage {
    final stage = flag<int>('chatgpt_friend_stage');
    if (stage != null) return stage;
    if (flag<String>('chatgpt_forum_reply') != null) return 3;
    if (flag<String>('chatgpt_forum_post') != null) return 1;
    return 0;
  }

  int get loverStage {
    final stage = flag<int>('chatgpt_lover_stage');
    if (stage != null) return stage;
    if (flag<String>('chatgpt_cafe_second') != null) return 3;
    if (flag<String>('chatgpt_cafe_first') != null) return 1;
    return 0;
  }

  bool get workedTogether => partnerStage >= 1;
  int? get lastForumStoryDay => flag<int>('chatgpt_forum_day');
  int? get lastCafeStoryDay => flag<int>('chatgpt_cafe_day');
  int get totalChats => flag<int>('chatgpt_chat_count') ?? 0;
  int get ordersDone => flag<int>('chatgpt_orders_done') ?? 0;
  bool get hasNote => flag<String>('chatgpt_note') != null;
  String get noteText => flag<String>('chatgpt_note') ?? '';

  Set<String> get unlockedEggs {
    final raw = state.getFlag('chatgpt_eggs');
    if (raw is List) {
      return raw.map((e) => e.toString()).toSet();
    }
    return const <String>{};
  }

  bool hasEgg(String id) => unlockedEggs.contains(id);
  int get unlockedEggCount => unlockedEggs.length;

  List<String> get memories {
    final raw = state.getFlag('chatgpt_memories');
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const <String>[];
  }

  ChatRelationship? get relationship {
    final name = flag<String>('chatgpt_relationship');
    for (final rel in ChatRelationship.values) {
      if (rel.name == name) return rel;
    }
    return null;
  }

  bool canChoose(ChatRelationship route) => switch (route) {
        ChatRelationship.partner => partnerStage >= 3,
        ChatRelationship.friend => friendStage >= 3,
        ChatRelationship.lover => loverStage >= 3,
      };

  bool get hasUnlockableRelationship => ChatRelationship.values.any(
        (route) => canChoose(route) && route != relationship,
      );

  String get favorStageLabel => switch (favor) {
        >= 450 => '熟得不用客气',
        >= 260 => '很有默契',
        >= 120 => '聊得挺投机',
        >= 40 => '混了个脸熟',
        _ => '刚打开的对话框',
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
  int context(int delta) => base('上下文长度', delta, actor: 'gpt');
  int setContext(int value) => setBase('上下文长度', value, actor: 'gpt');
  int favor(int delta) => base('好感度', delta, actor: 'gpt');

  void setPersona(ChatPersona persona) => flag('chatgpt_persona', persona.name);
  void setTemp(ChatTemp temp) => flag('chatgpt_temp', temp.name);

  void setPartnerStage(int stage) => flag('chatgpt_partner_stage', stage);
  void setFriendStage(int stage) => flag('chatgpt_friend_stage', stage);
  void setLoverStage(int stage) => flag('chatgpt_lover_stage', stage);

  void incChats([int delta = 1]) {
    final cur = (state.getFlag('chatgpt_chat_count') as int?) ?? 0;
    flag('chatgpt_chat_count', cur + delta);
  }

  void incOrders([int delta = 1]) {
    final cur = (state.getFlag('chatgpt_orders_done') as int?) ?? 0;
    flag('chatgpt_orders_done', cur + delta);
  }

  /// 解锁彩蛋并返回是否首次解锁
  bool unlockEgg(String eggId) {
    final raw = state.getFlag('chatgpt_eggs');
    final list =
        raw is List ? raw.map((e) => e.toString()).toList() : <String>[];
    if (list.contains(eggId)) return false;
    list.add(eggId);
    flag('chatgpt_eggs', list);
    return true;
  }

  /// 写入一条长期记忆（去重，最多保留最近 20 条）
  void addMemory(String entry) {
    final clean = entry.trim();
    if (clean.isEmpty) return;
    final raw = state.getFlag('chatgpt_memories');
    final list =
        raw is List ? raw.map((e) => e.toString()).toList() : <String>[];
    list.remove(clean);
    list.add(clean);
    while (list.length > 20) {
      list.removeAt(0);
    }
    flag('chatgpt_memories', list);
  }
}
