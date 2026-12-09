import 'observable.dart';

/// 地点定义（用于地图切换、场景描述与地点限定指令/事件）
class LocationDefinition {
  final String id;
  final String name;
  final String description;
  final List<String> connectedIds;
  final int travelTimeCost;
  final List<String> tags;

  const LocationDefinition({
    required this.id,
    required this.name,
    required this.description,
    this.connectedIds = const <String>[],
    this.travelTimeCost = 0,
    this.tags = const <String>[],
  });

  factory LocationDefinition.fromJson(Map<String, dynamic> json) {
    return LocationDefinition(
      id: json['id'] as String,
      name: json['name'] as String,
      description: (json['description'] as String?) ?? '',
      connectedIds: ((json['connectedIds'] as List<dynamic>?) ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      travelTimeCost: (json['travelTimeCost'] as num?)?.toInt() ?? 0,
      tags: ((json['tags'] as List<dynamic>?) ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'description': description,
    'connectedIds': connectedIds,
    'travelTimeCost': travelTimeCost,
    'tags': tags,
  };
}

/// 基础数值（带上限，如体力 BASE / MAXBASE）
class CharacterBase {
  int current;
  int max;

  CharacterBase({required this.current, required this.max});

  void modify(int delta) {
    current = (current + delta).clamp(0, max);
  }

  void setValues({int? current, int? max}) {
    if (max != null && max >= 0) {
      this.max = max;
    }
    if (current != null) {
      this.current = current.clamp(0, this.max);
    } else {
      this.current = this.current.clamp(0, this.max);
    }
  }

  double get ratio => max > 0 ? (current / max).clamp(0.0, 1.0) : 0.0;

  CharacterBase clone() => CharacterBase(current: current, max: max);

  factory CharacterBase.fromJson(Map<String, dynamic> json) {
    final max = (json['max'] as num?)?.toInt() ?? 1000;
    final current = (json['current'] as num?)?.toInt() ?? max;
    return CharacterBase(current: current.clamp(0, max), max: max);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'current': current,
    'max': max,
  };
}

/// 角色模型（对应 ERA 的 MASTER / TARGET / ASSI）
class Character {
  final String id;
  String name;
  String callName;
  String title;
  String description;
  String? locationId;

  /// 基础数值 (BASE: 体力、气力、理智、好感度等)
  final Map<String, CharacterBase> bases;

  /// 能力等级 (ABL: 交涉、洞察、体术、厨艺等)
  final Map<String, int> abilities;

  /// 经验值 (EXP)
  final Map<String, int> experiences;

  /// 素质/特质 (TALENT: 冷静、博学、傲娇等，可为 bool / int / String)
  final Map<String, dynamic> talents;

  /// 装备槽位 (slotName -> itemId)
  final Map<String, String> equipment;

  /// 角色标志位 (CFLAG)
  final Map<String, dynamic> flags;

  Character({
    required this.id,
    required this.name,
    String? callName,
    this.title = '',
    this.description = '',
    this.locationId,
    Map<String, CharacterBase>? bases,
    Map<String, int>? abilities,
    Map<String, int>? experiences,
    Map<String, dynamic>? talents,
    Map<String, String>? equipment,
    Map<String, dynamic>? flags,
  }) : callName = callName ?? name,
       bases = bases ?? <String, CharacterBase>{},
       abilities = abilities ?? <String, int>{},
       experiences = experiences ?? <String, int>{},
       talents = talents ?? <String, dynamic>{},
       equipment = equipment ?? <String, String>{},
       flags = flags ?? <String, dynamic>{};

  CharacterBase getBase(String key, {int defaultMax = 1000, int? defaultCurrent}) {
    return bases.putIfAbsent(
      key,
      () => CharacterBase(current: defaultCurrent ?? defaultMax, max: defaultMax),
    );
  }

  bool hasBase(String key) => bases.containsKey(key);

  int getAbl(String key) => abilities[key] ?? 0;

  void addAbl(String key, int amount) {
    final next = getAbl(key) + amount;
    abilities[key] = next < 0 ? 0 : next;
  }

  void setAbl(String key, int value) {
    abilities[key] = value < 0 ? 0 : value;
  }

  int getExp(String key) => experiences[key] ?? 0;

  void addExp(String key, int amount) {
    final next = getExp(key) + amount;
    experiences[key] = next < 0 ? 0 : next;
  }

  dynamic getTalent(String key) => talents[key];

  bool hasTalent(String key) {
    final val = talents[key];
    if (val == null) return false;
    if (val is bool) return val;
    if (val is num) return val != 0;
    if (val is String) return val.isNotEmpty;
    return true;
  }

  void setTalent(String key, dynamic val) {
    if (val == null || val == false || val == 0) {
      talents.remove(key);
    } else {
      talents[key] = val;
    }
  }

  dynamic getCFlag(String key, [dynamic defaultVal]) => flags[key] ?? defaultVal;

  void setCFlag(String key, dynamic val) {
    if (val == null) {
      flags.remove(key);
    } else {
      flags[key] = val;
    }
  }

  Character clone() {
    return Character(
      id: id,
      name: name,
      callName: callName,
      title: title,
      description: description,
      locationId: locationId,
      bases: bases.map((k, v) => MapEntry(k, v.clone())),
      abilities: Map<String, int>.from(abilities),
      experiences: Map<String, int>.from(experiences),
      talents: Map<String, dynamic>.from(talents),
      equipment: Map<String, String>.from(equipment),
      flags: Map<String, dynamic>.from(flags),
    );
  }

  factory Character.fromJson(Map<String, dynamic> json) {
    final rawBases = (json['bases'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final rawAbilities = (json['abilities'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final rawExperiences = (json['experiences'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final rawTalents = (json['talents'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final rawEquipment = (json['equipment'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final rawFlags = (json['flags'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

    return Character(
      id: json['id'] as String,
      name: json['name'] as String,
      callName: json['callName'] as String?,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      locationId: json['locationId'] as String?,
      bases: rawBases.map(
        (k, v) => MapEntry(k, CharacterBase.fromJson(Map<String, dynamic>.from(v as Map))),
      ),
      abilities: rawAbilities.map((k, v) => MapEntry(k, (v as num).toInt())),
      experiences: rawExperiences.map((k, v) => MapEntry(k, (v as num).toInt())),
      talents: Map<String, dynamic>.from(rawTalents),
      equipment: rawEquipment.map((k, v) => MapEntry(k, v.toString())),
      flags: Map<String, dynamic>.from(rawFlags),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'callName': callName,
    'title': title,
    'description': description,
    'locationId': locationId,
    'bases': bases.map((k, v) => MapEntry(k, v.toJson())),
    'abilities': abilities,
    'experiences': experiences,
    'talents': talents,
    'equipment': equipment,
    'flags': flags,
  };
}

/// 全局游戏状态（日期、时段、资金、地点、人物、背包、全局标志与事件进度）。
/// 完整支持深拷贝与 JSON 序列化/反序列化，用于存档与读档恢复。
class GameState with EngineObservable {
  static const int currentSchemaVersion = 2;

  int schemaVersion = currentSchemaVersion;
  int day = 1;
  int timeSlot = 0;
  List<String> timeSlotNames = <String>['清晨', '午后', '黄昏', '深夜'];
  int money = 500;
  int turnCount = 0;
  String currentLocationId = 'start';

  /// 全局标志 FLAG
  final Map<String, dynamic> flags = <String, dynamic>{};

  /// 全部角色表
  final Map<String, Character> characters = <String, Character>{};

  /// 玩家背包 (itemId -> count)
  final Map<String, int> inventory = <String, int>{};

  /// 已触发的一次性事件 ID
  final Set<String> triggeredEvents = <String>{};

  /// 事件冷却记录 (eventId -> 下次允许触发的 turnCount)
  final Map<String, int> eventCooldowns = <String, int>{};

  /// 当前主角 (MASTER) & 当前交互目标 (TARGET)
  String masterId = 'player';
  String? targetId;

  Character get master {
    final found = characters[masterId];
    if (found != null) return found;
    if (characters.isNotEmpty) return characters.values.first;
    final fallback = Character(id: masterId, name: '冒险者');
    characters[masterId] = fallback;
    return fallback;
  }

  Character? get target => targetId != null ? characters[targetId] : null;

  /// 获取除主角外的其他角色列表
  List<Character> get companions =>
      characters.values.where((c) => c.id != masterId).toList();

  /// 获取当前地点内的同伴列表（若角色未指定地点则视为随行/全局可见）
  List<Character> get companionsAtCurrentLocation => characters.values
      .where(
        (c) =>
            c.id != masterId &&
            (c.locationId == null || c.locationId == currentLocationId),
      )
      .toList();

  String get timeSlotName {
    if (timeSlotNames.isEmpty) return '时段$timeSlot';
    return timeSlotNames[timeSlot % timeSlotNames.length];
  }

  /// 推进时间并反馈是否跨天
  bool advanceTime([int slots = 1]) {
    if (slots <= 0) return false;
    final slotsPerDay = timeSlotNames.isEmpty ? 4 : timeSlotNames.length;
    final previousDay = day;
    timeSlot += slots;
    while (timeSlot >= slotsPerDay) {
      timeSlot -= slotsPerDay;
      day += 1;
    }
    notifyListeners();
    return day > previousDay;
  }

  void incrementTurn() {
    turnCount += 1;
    notifyListeners();
  }

  void addMoney(int delta) {
    money = (money + delta).clamp(0, 999999999);
    notifyListeners();
  }

  bool spendMoney(int cost) {
    if (cost < 0 || money < cost) return false;
    money -= cost;
    notifyListeners();
    return true;
  }

  void setLocation(String locationId) {
    currentLocationId = locationId;
    notifyListeners();
  }

  void setTarget(String? characterId) {
    if (characterId == null || characters.containsKey(characterId)) {
      targetId = characterId;
      notifyListeners();
    }
  }

  int getItemCount(String itemId) => inventory[itemId] ?? 0;

  bool hasItem(String itemId, [int minCount = 1]) => getItemCount(itemId) >= minCount;

  void addItem(String itemId, [int count = 1]) {
    if (count <= 0) return;
    inventory[itemId] = getItemCount(itemId) + count;
    notifyListeners();
  }

  bool removeItem(String itemId, [int count = 1]) {
    if (count <= 0) return true;
    final current = getItemCount(itemId);
    if (current < count) return false;
    final remaining = current - count;
    if (remaining == 0) {
      inventory.remove(itemId);
    } else {
      inventory[itemId] = remaining;
    }
    notifyListeners();
    return true;
  }

  dynamic getFlag(String key, [dynamic defaultVal]) => flags[key] ?? defaultVal;

  void setFlag(String key, dynamic val) {
    if (val == null) {
      flags.remove(key);
    } else {
      flags[key] = val;
    }
    notifyListeners();
  }

  void markEventTriggered(String eventId, {int cooldownTurns = 0}) {
    triggeredEvents.add(eventId);
    if (cooldownTurns > 0) {
      eventCooldowns[eventId] = turnCount + cooldownTurns;
    }
    notifyListeners();
  }

  bool isEventOnCooldown(String eventId) {
    final readyTurn = eventCooldowns[eventId];
    return readyTurn != null && turnCount < readyTurn;
  }

  void touch() => notifyListeners();

  /// 清空状态以便初始化新游戏或载入存档
  void clearAll() {
    schemaVersion = currentSchemaVersion;
    day = 1;
    timeSlot = 0;
    timeSlotNames = <String>['清晨', '午后', '黄昏', '深夜'];
    money = 500;
    turnCount = 0;
    currentLocationId = 'start';
    flags.clear();
    characters.clear();
    inventory.clear();
    triggeredEvents.clear();
    eventCooldowns.clear();
    masterId = 'player';
    targetId = null;
    notifyListeners();
  }

  /// 将 JSON 快照还原到当前状态对象
  void loadFromJson(Map<String, dynamic> json) {
    clearAll();
    schemaVersion = (json['schemaVersion'] as num?)?.toInt() ?? 1;
    day = (json['day'] as num?)?.toInt() ?? 1;
    timeSlot = (json['timeSlot'] as num?)?.toInt() ?? 0;
    final rawSlots = json['timeSlotNames'] as List<dynamic>?;
    if (rawSlots != null && rawSlots.isNotEmpty) {
      timeSlotNames = rawSlots.map((e) => e.toString()).toList();
    }
    money = (json['money'] as num?)?.toInt() ?? 0;
    turnCount = (json['turnCount'] as num?)?.toInt() ?? 0;
    currentLocationId = (json['currentLocationId'] as String?) ?? 'start';
    masterId = (json['masterId'] as String?) ?? 'player';
    targetId = json['targetId'] as String?;

    final rawFlags = (json['flags'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    flags.addAll(Map<String, dynamic>.from(rawFlags));

    final rawChars = (json['characters'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    rawChars.forEach((key, val) {
      characters[key] = Character.fromJson(Map<String, dynamic>.from(val as Map));
    });

    final rawInv = (json['inventory'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    rawInv.forEach((key, val) {
      final count = (val as num).toInt();
      if (count > 0) inventory[key] = count;
    });

    final rawTriggered = (json['triggeredEvents'] as List<dynamic>?) ?? const <dynamic>[];
    for (final id in rawTriggered) {
      triggeredEvents.add(id.toString());
    }

    final rawCooldowns = (json['eventCooldowns'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    rawCooldowns.forEach((key, val) {
      eventCooldowns[key] = (val as num).toInt();
    });

    notifyListeners();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'schemaVersion': schemaVersion,
    'day': day,
    'timeSlot': timeSlot,
    'timeSlotNames': timeSlotNames,
    'money': money,
    'turnCount': turnCount,
    'currentLocationId': currentLocationId,
    'masterId': masterId,
    'targetId': targetId,
    'flags': Map<String, dynamic>.from(flags),
    'characters': characters.map((k, v) => MapEntry(k, v.toJson())),
    'inventory': Map<String, int>.from(inventory),
    'triggeredEvents': triggeredEvents.toList(),
    'eventCooldowns': Map<String, int>.from(eventCooldowns),
  };
}
