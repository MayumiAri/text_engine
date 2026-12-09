import 'package:flutter/foundation.dart';

/// 基础数值（带上限，如体力 BASE / MAXBASE）
class CharacterBase {
  int current;
  int max;

  CharacterBase({required this.current, required this.max});

  void modify(int delta) {
    current = (current + delta).clamp(0, max);
  }

  double get ratio => max > 0 ? (current / max).clamp(0.0, 1.0) : 0.0;
}

/// 角色模型（类似 ERA 的 MASTER / TARGET / ASSI）
class Character {
  final String id;
  String name;
  String callName; // 称呼/爱称

  // 基础数值 (BASE: 体力、气力、理智等)
  final Map<String, CharacterBase> bases = {};

  // 能力等级 (ABL: 战斗、交涉、做饭等)
  final Map<String, int> abilities = {};

  // 经验值 (EXP)
  final Map<String, int> experiences = {};

  // 素质/特质 (TALENT: 胆小、傲娇、抖S等，0或1，或级别)
  final Map<String, dynamic> talents = {};

  // 标志位 (CFLAG: 好感度、服从度、日常状态等)
  final Map<String, dynamic> flags = {};

  Character({
    required this.id,
    required this.name,
    String? callName,
  }) : callName = callName ?? name;

  CharacterBase getBase(String key, {int defaultMax = 1000}) {
    return bases.putIfAbsent(key, () => CharacterBase(current: defaultMax, max: defaultMax));
  }

  int getAbl(String key) => abilities[key] ?? 0;
  void addAbl(String key, int amount) => abilities[key] = getAbl(key) + amount;

  int getExp(String key) => experiences[key] ?? 0;
  void addExp(String key, int amount) => experiences[key] = getExp(key) + amount;

  dynamic getTalent(String key) => talents[key];
  void setTalent(String key, dynamic val) => talents[key] = val;

  dynamic getCFlag(String key, [dynamic defaultVal]) => flags[key] ?? defaultVal;
  void setCFlag(String key, dynamic val) => flags[key] = val;
}

/// 全局游戏状态（日期、时间带、全局标志 FLAG、当前人物指针等）
class GameState extends ChangeNotifier {
  int day = 1;
  // 0: 昼, 1: 夕, 2: 夜, 3: 深夜
  int timeSlot = 0;
  int money = 500;

  // 全局变量 FLAG
  final Map<String, dynamic> flags = {};

  // 角色列表
  final Map<String, Character> characters = {};

  // 当前主角 (MASTER) & 当前目标 (TARGET)
  String masterId = 'player';
  String? targetId;

  Character get master => characters[masterId]!;
  Character? get target => targetId != null ? characters[targetId] : null;

  String get timeSlotName {
    switch (timeSlot) {
      case 0:
        return '昼';
      case 1:
        return '夕';
      case 2:
        return '夜';
      default:
        return '深夜';
    }
  }

  void advanceTime([int slots = 1]) {
    timeSlot += slots;
    while (timeSlot >= 4) {
      timeSlot -= 4;
      day += 1;
    }
    notifyListeners();
  }

  dynamic getFlag(String key, [dynamic defaultVal]) => flags[key] ?? defaultVal;
  void setFlag(String key, dynamic val) {
    flags[key] = val;
    notifyListeners();
  }
}

