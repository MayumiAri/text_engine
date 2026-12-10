import 'calendar_system.dart';
import 'era_command.dart';
import 'era_node.dart';
import 'event_system.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'ui_config.dart';

/// 游戏元信息
class GameMeta {
  final String id;
  final String title;
  final String subtitle;
  final String version;
  final String author;

  const GameMeta({
    this.id = 'era_engine',
    this.title = 'ERA 文字游戏引擎',
    this.subtitle = 'Flutter 风格纯 Dart 声明式文字游戏框架',
    this.version = '2.0.0',
    this.author = 'ERA Engine',
  });
}

/// 新游戏初始状态配置（纯 Dart 强类型，零 Map 字典拼写错误）
class InitialStateConfig {
  final int day;
  final int timeSlot;
  final List<String> timeSlotNames;

  /// 可选开局分钟数（若为 null，则按 `calendarConfig.clock.startMinuteForSlot(timeSlot, ...)` 自动推导）。
  final int? startMinuteOfDay;
  final int money;
  final String startLocationId;
  final String masterId;
  final String? targetId;
  final Map<String, int> inventory;
  final Map<String, dynamic> flags;

  const InitialStateConfig({
    this.day = 1,
    this.timeSlot = 0,
    this.timeSlotNames = const <String>['清晨', '午后', '黄昏', '深夜'],
    this.startMinuteOfDay,
    this.money = 500,
    this.startLocationId = 'start',
    this.masterId = 'player',
    this.targetId,
    this.inventory = const <String, int>{},
    this.flags = const <String, dynamic>{},
  });

  void applyTo(GameState state, {CalendarConfig? calendarConfig}) {
    state.day = day;
    state.timeSlot = timeSlot;
    state.timeSlotNames = List<String>.from(timeSlotNames);
    if (startMinuteOfDay != null) {
      state.minuteOfDay = startMinuteOfDay!;
    } else if (calendarConfig != null) {
      state.minuteOfDay = calendarConfig.clock.startMinuteForSlot(
        timeSlot,
        timeSlotNames.isEmpty ? 4 : timeSlotNames.length,
      );
    }
    state.money = money;
    state.currentLocationId = startLocationId;
    state.masterId = masterId;
    state.targetId = targetId;
    state.inventory
      ..clear()
      ..addAll(inventory);
    state.flags
      ..clear()
      ..addAll(flags);
  }
}

/// 统一内容注册中心：汇总单个游戏模组注册的元信息、初始状态、历法配置、UI 配置、地点、角色、指令、物品、商店、事件与剧情。
class EngineRegistry {
  GameMeta meta = const GameMeta();
  InitialStateConfig initialState = const InitialStateConfig();
  CalendarConfig calendarConfig = const CalendarConfig.dayCounter();
  GameUiConfig uiConfig = const GameUiConfig();

  final Map<String, LocationDefinition> _locations =
      <String, LocationDefinition>{};
  final Map<String, Character> _characterTemplates = <String, Character>{};
  final Map<String, CharacterLocationResolver> _characterLocations = {};
  final Map<int, EraCommand> _commands = <int, EraCommand>{};
  final Map<String, ItemDefinition> _items = <String, ItemDefinition>{};
  final Map<String, ShopDefinition> _shops = <String, ShopDefinition>{};
  final Map<String, EraEvent> _events = <String, EraEvent>{};
  final Map<String, EraStory> _stories = <String, EraStory>{};
  final List<String> _loadedModuleSummaries = <String>[];

  Map<String, LocationDefinition> get locations => Map.unmodifiable(_locations);
  Map<String, Character> get characterTemplates =>
      Map.unmodifiable(_characterTemplates);
  Map<String, ItemDefinition> get items => Map.unmodifiable(_items);
  Map<String, ShopDefinition> get shops => Map.unmodifiable(_shops);
  List<EraEvent> get events => List.unmodifiable(_events.values);
  Map<String, EraStory> get scripts => Map.unmodifiable(_stories);
  List<String> get loadedModuleSummaries =>
      List.unmodifiable(_loadedModuleSummaries);

  /// 按 priority 降序、id 升序返回全部已注册指令
  List<EraCommand> get commands {
    final list = _commands.values.toList()
      ..sort((a, b) {
        final prio = b.priority.compareTo(a.priority);
        return prio != 0 ? prio : a.id.compareTo(b.id);
      });
    return list;
  }

  void registerLocation(LocationDefinition location) =>
      _locations[location.id] = location;
  LocationDefinition? getLocation(String id) => _locations[id];

  void registerCharacter(Character character,
      {CharacterLocationResolver? location}) {
    _characterTemplates[character.id] = character.clone();
    if (location == null) {
      _characterLocations.remove(character.id);
    } else {
      _characterLocations[character.id] = location;
    }
  }

  CharacterLocationResolver? getCharacterLocation(String id) =>
      _characterLocations[id];

  void registerCommand(EraCommand command) => _commands[command.id] = command;
  EraCommand? getCommand(int id) => _commands[id];

  void registerItem(ItemDefinition item) => _items[item.id] = item;
  ItemDefinition? getItem(String id) => _items[id];

  void registerShop(ShopDefinition shop) => _shops[shop.id] = shop;
  ShopDefinition? getShop(String id) => _shops[id];

  ShopDefinition? getShopForLocation(String locationId) {
    for (final shop in _shops.values) {
      if (shop.locationId == locationId) return shop;
    }
    for (final shop in _shops.values) {
      if (shop.locationId == null || shop.locationId!.isEmpty) return shop;
    }
    return null;
  }

  void registerEvent(EraEvent event) => _events[event.id] = event;
  EraEvent? getEvent(String id) => _events[id];

  void registerStory(EraStory story) => _stories[story.id] = story;
  EraStory? getStory(String id) => _stories[id];

  void recordModuleSummary(String summary) {
    if (!_loadedModuleSummaries.contains(summary)) {
      _loadedModuleSummaries.add(summary);
    }
  }

  List<EraCommand> getAvailableCommands(EraContext ctx, {String? category}) {
    return commands.where((cmd) {
      if (category != null && category != '全部' && cmd.category != category) {
        return false;
      }
      return cmd.isAvailable(ctx);
    }).toList();
  }

  void clear() {
    meta = const GameMeta();
    initialState = const InitialStateConfig();
    calendarConfig = const CalendarConfig.dayCounter();
    uiConfig = const GameUiConfig();
    _locations.clear();
    _characterTemplates.clear();
    _characterLocations.clear();
    _commands.clear();
    _items.clear();
    _shops.clear();
    _events.clear();
    _stories.clear();
    _loadedModuleSummaries.clear();
  }
}
