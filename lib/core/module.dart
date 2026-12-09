import 'dart:convert';

import 'engine.dart';
import 'event_system.dart';
import 'game_command.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'registry.dart';
import 'script_runner.dart';

/// 代码插件模组接口（混合扩展模式的核心入口）。
/// 创作者可在 `onRegister` 中同时加载 JSON 数据包与注册自定义 Dart 指令、事件钩子。
abstract class GameModule {
  String get id;
  String get name;
  String get version => '1.0.0';
  String get description => '';

  /// 引擎装配阶段调用：加载 JSON 包、注册自定义指令、物品、事件与钩子
  void onRegister(EraEngine engine);

  /// 每次开始新游戏时调用：可做额外动态初始化
  void onInitNewGame(GameState state) {}
}

/// 声明式 JSON 游戏数据包加载器。
/// 支持一键将单个 JSON 配置中的元信息、初始状态、地点、角色、物品、商店、指令、事件与分支剧本注入引擎。
class GamePackLoader {
  const GamePackLoader._();

  static void loadFromJsonString(String jsonString, EraEngine engine) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('游戏数据包 JSON 根节点必须是对象（Map）。');
    }
    loadFromMap(decoded, engine);
  }

  static void loadFromMap(Map<String, dynamic> pack, EraEngine engine) {
    final reg = engine.registry;

    if (pack['meta'] is Map) {
      reg.meta = GameMeta.fromJson(Map<String, dynamic>.from(pack['meta'] as Map));
    }

    if (pack['initialState'] is Map) {
      reg.initialStateSeed = Map<String, dynamic>.from(pack['initialState'] as Map);
    }

    final rawLocations = (pack['locations'] as List<dynamic>?) ?? const <dynamic>[];
    for (final raw in rawLocations) {
      reg.registerLocation(
        LocationDefinition.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
    }

    final rawCharacters = (pack['characters'] as List<dynamic>?) ?? const <dynamic>[];
    for (final raw in rawCharacters) {
      reg.registerCharacterTemplate(
        Character.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
    }

    final rawItems = (pack['items'] as List<dynamic>?) ?? const <dynamic>[];
    for (final raw in rawItems) {
      reg.registerItem(
        ItemDefinition.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
    }

    final rawShops = (pack['shops'] as List<dynamic>?) ?? const <dynamic>[];
    for (final raw in rawShops) {
      reg.registerShop(
        ShopDefinition.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
    }

    final rawCommands = (pack['commands'] as List<dynamic>?) ?? const <dynamic>[];
    for (final raw in rawCommands) {
      reg.registerCommand(
        DataDrivenCommand.fromJson(
          Map<String, dynamic>.from(raw as Map),
          rules: engine.rules,
        ),
      );
    }

    final rawEvents = (pack['events'] as List<dynamic>?) ?? const <dynamic>[];
    for (final raw in rawEvents) {
      reg.registerEvent(
        ConditionalEvent.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
    }

    final rawScripts = (pack['scripts'] as List<dynamic>?) ?? const <dynamic>[];
    for (final raw in rawScripts) {
      reg.registerScript(
        StoryScript.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
    }
  }
}
