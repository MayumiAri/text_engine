import 'event_system.dart';
import 'game_command.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'script_runner.dart';

/// 游戏包基础元信息（显示在标题画面与顶栏）
class GameMeta {
  final String id;
  final String title;
  final String subtitle;
  final String version;
  final String author;

  const GameMeta({
    this.id = 'era_engine',
    this.title = 'ERA 文字游戏引擎',
    this.subtitle = '模块化可扩展文字冒险框架',
    this.version = '1.0.0',
    this.author = 'ERA Engine',
  });

  factory GameMeta.fromJson(Map<String, dynamic> json) {
    return GameMeta(
      id: (json['id'] as String?) ?? 'era_game',
      title: (json['title'] as String?) ?? '未命名文字游戏',
      subtitle: (json['subtitle'] as String?) ?? '',
      version: (json['version'] as String?) ?? '1.0.0',
      author: (json['author'] as String?) ?? '',
    );
  }
}

/// 统一内容注册中心（管理所有地点、角色模板、指令、物品、商店、事件与剧本）
class EngineRegistry {
  GameMeta meta = const GameMeta();

  /// 新游戏初始化快照（可由 JSON 游戏包提供）
  Map<String, dynamic>? initialStateSeed;

  final Map<String, LocationDefinition> _locations = <String, LocationDefinition>{};
  final Map<String, Character> _characterTemplates = <String, Character>{};
  final Map<int, GameCommand> _commands = <int, GameCommand>{};
  final Map<String, ItemDefinition> _items = <String, ItemDefinition>{};
  final Map<String, ShopDefinition> _shops = <String, ShopDefinition>{};
  final Map<String, ConditionalEvent> _events = <String, ConditionalEvent>{};
  final Map<String, StoryScript> _scripts = <String, StoryScript>{};
  final List<String> _loadedModuleSummaries = <String>[];

  Map<String, LocationDefinition> get locations => Map.unmodifiable(_locations);
  Map<String, Character> get characterTemplates => Map.unmodifiable(_characterTemplates);
  Map<String, ItemDefinition> get items => Map.unmodifiable(_items);
  Map<String, ShopDefinition> get shops => Map.unmodifiable(_shops);
  List<ConditionalEvent> get events => List.unmodifiable(_events.values);
  Map<String, StoryScript> get scripts => Map.unmodifiable(_scripts);
  List<String> get loadedModuleSummaries => List.unmodifiable(_loadedModuleSummaries);

  /// 按 priority 降序、id 升序返回全部已注册指令
  List<GameCommand> get commands {
    final list = _commands.values.toList()
      ..sort((a, b) {
        final prio = b.priority.compareTo(a.priority);
        return prio != 0 ? prio : a.id.compareTo(b.id);
      });
    return list;
  }

  void registerLocation(LocationDefinition location) {
    _locations[location.id] = location;
  }

  LocationDefinition? getLocation(String id) => _locations[id];

  void registerCharacterTemplate(Character character) {
    _characterTemplates[character.id] = character.clone();
  }

  void registerCommand(GameCommand command) {
    _commands[command.id] = command;
  }

  GameCommand? getCommand(int id) => _commands[id];

  void registerItem(ItemDefinition item) {
    _items[item.id] = item;
  }

  ItemDefinition? getItem(String id) => _items[id];

  void registerShop(ShopDefinition shop) {
    _shops[shop.id] = shop;
  }

  ShopDefinition? getShop(String id) => _shops[id];

  /// 获取当前地点对应的商店（若无绑定则回退到全局商店）
  ShopDefinition? getShopForLocation(String locationId) {
    for (final shop in _shops.values) {
      if (shop.locationId == locationId) return shop;
    }
    for (final shop in _shops.values) {
      if (shop.locationId == null || shop.locationId!.isEmpty) return shop;
    }
    return null;
  }

  void registerEvent(ConditionalEvent event) {
    _events[event.id] = event;
  }

  void registerScript(StoryScript script) {
    _scripts[script.id] = script;
  }

  StoryScript? getScript(String id) => _scripts[id];

  void recordModuleSummary(String summary) {
    if (!_loadedModuleSummaries.contains(summary)) {
      _loadedModuleSummaries.add(summary);
    }
  }

  /// 获取当前状态下所有可用指令
  List<GameCommand> getAvailableCommands(GameState state, {String? category}) {
    return commands.where((cmd) {
      if (category != null && category != '全部' && cmd.category != category) {
        return false;
      }
      return cmd.isAvailable(state);
    }).toList();
  }

  /// 获取当前可用指令的分类集合
  List<String> getAvailableCategories(GameState state) {
    final cats = <String>{'全部'};
    for (final cmd in commands) {
      if (cmd.isAvailable(state)) {
        cats.add(cmd.category);
      }
    }
    return cats.toList();
  }

  void clear() {
    meta = const GameMeta();
    initialStateSeed = null;
    _locations.clear();
    _characterTemplates.clear();
    _commands.clear();
    _items.clear();
    _shops.clear();
    _events.clear();
    _scripts.clear();
    _loadedModuleSummaries.clear();
  }
}
