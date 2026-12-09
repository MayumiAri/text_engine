import 'game_command.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'registry.dart';
import 'save_system.dart';
import 'script_runner.dart';
import 'text_span.dart';

/// 底部快捷栏动作按钮模型（供现代控制台 UI 渲染快捷操作）
class QuickActionItem {
  final String label;
  final dynamic inputValue;
  final String category;
  final String? subtitle;
  final bool enabled;
  final bool isPrimary;

  const QuickActionItem({
    required this.label,
    required this.inputValue,
    this.category = '系统',
    this.subtitle,
    this.enabled = true,
    this.isPrimary = false,
  });
}

/// 场景运行时宿主接口（由 EraEngine 实现，避免场景与引擎相互循环引用）
abstract class SceneHost implements ScriptRunnerHost {
  EngineRegistry get registry;
  InventoryService get inventoryService;
  ShopService get shopService;
  SaveManager get saveManager;

  Future<void> pushScene(GameScene scene);
  Future<void> popScene();
  Future<void> replaceScene(GameScene scene);
  Future<void> startNewGame();
  Future<bool> loadFromSlot(String slotId);
  Future<void> executeCommand(GameCommand command);
  void openSaveDialogFromScene();
}

/// 游戏场景抽象基类（每个场景独立管理渲染、快捷按钮与输入处理）
abstract class GameScene {
  String get id;
  String get title;

  Future<void> onEnter(SceneHost host) async {}
  Future<void> onResume(SceneHost host) async {}
  Future<void> onExit(SceneHost host) async {}

  /// 渲染当前场景内容到 TextBuffer
  void render(SceneHost host);

  /// 暴露给现代控制台底部的快捷按钮列表
  List<QuickActionItem> getQuickActions(SceneHost host) => const <QuickActionItem>[];

  /// 处理玩家输入（数字、字符串指令或按钮值）
  Future<void> handleInput(SceneHost host, dynamic input);
}

/// 栈式场景状态机管理器
class SceneManager {
  final List<GameScene> _stack = <GameScene>[];

  GameScene? get current => _stack.isEmpty ? null : _stack.last;
  int get depth => _stack.length;
  bool get isEmpty => _stack.isEmpty;
  List<GameScene> get stack => List.unmodifiable(_stack);

  Future<void> push(GameScene scene, SceneHost host) async {
    _stack.add(scene);
    await scene.onEnter(host);
  }

  Future<void> pop(SceneHost host) async {
    if (_stack.isEmpty) return;
    final popped = _stack.removeLast();
    await popped.onExit(host);
    if (_stack.isNotEmpty) {
      await _stack.last.onResume(host);
    }
  }

  Future<void> replace(GameScene scene, SceneHost host) async {
    if (_stack.isNotEmpty) {
      final previous = _stack.removeLast();
      await previous.onExit(host);
    }
    _stack.add(scene);
    await scene.onEnter(host);
  }

  Future<void> resetTo(GameScene scene, SceneHost host) async {
    while (_stack.isNotEmpty) {
      final previous = _stack.removeLast();
      await previous.onExit(host);
    }
    _stack.add(scene);
    await scene.onEnter(host);
  }
}

/// 1. 标题与模组启动场景
class TitleScene extends GameScene {
  bool _hasAutoSave = false;

  @override
  String get id => 'title';

  @override
  String get title => '标题画面';

  @override
  Future<void> onEnter(SceneHost host) async {
    _hasAutoSave = (await host.saveManager.loadSlot(SaveManager.autoSaveSlotId)) != null;
  }

  @override
  Future<void> onResume(SceneHost host) async {
    _hasAutoSave = (await host.saveManager.loadSlot(SaveManager.autoSaveSlotId)) != null;
  }

  @override
  void render(SceneHost host) {
    final meta = host.registry.meta;
    final buffer = host.buffer;
    buffer.clear();
    buffer.batch(() {
      buffer.printHeader(meta.title, subtitle: meta.subtitle, color: EngineColor.accent);
      buffer.printL(
        '欢迎使用 ERA 可扩展文字游戏引擎。支持 JSON 声明式剧本配置、Dart 代码插件扩展、属性检定、物品商店、条件事件与多槽位存档导入导出。',
        EngineColor.defaultText,
      );
      buffer.lineBreak();

      if (host.registry.loadedModuleSummaries.isNotEmpty) {
        buffer.printL('已加载扩展模组：', EngineColor.muted, true);
        for (final mod in host.registry.loadedModuleSummaries) {
          buffer.printL('  · $mod', EngineColor.sky);
        }
        buffer.lineBreak();
      }

      buffer.printButtonL('[1] 开始新旅程', 1, color: EngineColor.accent, bold: true);
      if (_hasAutoSave) {
        buffer.printButtonL('[2] 继续上次自动存档', 2, color: EngineColor.emerald);
      }
      buffer.printButtonL('[3] 打开存档管理 / 导入 JSON', 3, color: EngineColor.amber);
      buffer.lineBreak();
    });
  }

  @override
  List<QuickActionItem> getQuickActions(SceneHost host) => <QuickActionItem>[
    const QuickActionItem(label: '开始新旅程', inputValue: 1, category: '启动', isPrimary: true),
    if (_hasAutoSave)
      const QuickActionItem(label: '继续自动存档', inputValue: 2, category: '启动'),
    const QuickActionItem(label: '存档与导入', inputValue: 3, category: '系统'),
  ];

  @override
  Future<void> handleInput(SceneHost host, dynamic input) async {
    final val = input is int ? input : int.tryParse(input.toString().trim());
    if (val == 1) {
      await host.startNewGame();
    } else if (val == 2 && _hasAutoSave) {
      final ok = await host.loadFromSlot(SaveManager.autoSaveSlotId);
      if (!ok) {
        host.buffer.printL('自动存档读取失败。', EngineColor.crimson);
      }
    } else if (val == 3) {
      host.openSaveDialogFromScene();
    } else {
      host.buffer.printL('请输入 [1] 开始新旅程，或 [3] 打开存档管理。', EngineColor.muted);
    }
  }
}

/// 2. 主枢纽场景（经典 ERA SHOW_STATUS + SHOW_USERCOM + 现代子场景入口）
class MainHubScene extends GameScene {
  @override
  String get id => 'main_hub';

  @override
  String get title => '主场景';

  @override
  void render(SceneHost host) {
    final state = host.state;
    final buffer = host.buffer;
    final location = host.registry.getLocation(state.currentLocationId);
    final locationName = location?.name ?? state.currentLocationId;
    final shop = host.registry.getShopForLocation(state.currentLocationId);
    final availableCmds = host.registry.getAvailableCommands(state);

    buffer.batch(() {
      buffer.drawLine(
        char: '─',
        title: '第 ${state.day} 天 · ${state.timeSlotName} · $locationName',
        color: EngineColor.divider,
      );

      if (location != null && location.description.isNotEmpty) {
        buffer.printL(location.description, EngineColor.muted);
      }

      // 精简状态摘要行
      final master = state.master;
      final hp = master.getBase('体力');
      final sp = master.getBase('气力');
      buffer.printBarL(
        label: '${master.name} 体力',
        current: hp.current,
        max: hp.max,
        filledColor: EngineColor.emerald,
      );
      buffer.printBarL(
        label: '${master.name} 气力',
        current: sp.current,
        max: sp.max,
        filledColor: EngineColor.sky,
      );

      final target = state.target;
      if (target != null && target.hasBase('好感度')) {
        final favor = target.getBase('好感度');
        buffer.printBarL(
          label: '${target.name} 好感',
          current: favor.current,
          max: favor.max,
          filledColor: EngineColor.rose,
        );
      }

      buffer.print('当前资金: ', color: EngineColor.muted);
      buffer.print('\$${state.money}', color: EngineColor.amber, bold: true);
      if (target != null) {
        buffer.print('   ·   当前同行/目标: ', color: EngineColor.muted);
        buffer.print(target.name, color: EngineColor.accent, bold: true);
      }
      buffer.lineBreak();
      buffer.drawLine(char: '─', color: EngineColor.divider);

      // 行动指令列表
      buffer.printL('可执行行动：', EngineColor.brightText, true);
      if (availableCmds.isEmpty) {
        buffer.printL('当前地点暂无可用行动，请尝试移动地点或休息。', EngineColor.muted);
      } else {
        for (final cmd in availableCmds) {
          final idStr = cmd.id.toString().padLeft(3, '0');
          buffer.printButton(
            '[$idStr] ${cmd.name}',
            cmd.id,
            color: EngineColor.accent,
            tooltip: cmd.description.isEmpty ? null : cmd.description,
          );
        }
        buffer.lineBreak();
      }

      buffer.lineBreak();
      buffer.printL('子系统与导航：', EngineColor.muted, true);
      buffer.printButton('[901] 移动地点', 901, color: EngineColor.sky);
      if (shop != null) {
        buffer.printButton('[902] ${shop.name}', 902, color: EngineColor.amber);
      }
      buffer.printButton('[903] 背包与装备', 903, color: EngineColor.emerald);
      buffer.printButton('[904] 角色档案与切换目标', 904, color: EngineColor.violet);
      buffer.printButton('[905] 存档 / 读档', 905, color: EngineColor.muted);
      buffer.lineBreak();
    });
  }

  @override
  List<QuickActionItem> getQuickActions(SceneHost host) {
    final state = host.state;
    final availableCmds = host.registry.getAvailableCommands(state);
    final shop = host.registry.getShopForLocation(state.currentLocationId);

    final items = <QuickActionItem>[
      for (final cmd in availableCmds)
        QuickActionItem(
          label: '[${cmd.id.toString().padLeft(3, '0')}] ${cmd.name}',
          inputValue: cmd.id,
          category: cmd.category,
          subtitle: cmd.description,
        ),
      const QuickActionItem(label: '移动地点', inputValue: 901, category: '系统'),
      if (shop != null)
        QuickActionItem(label: shop.name, inputValue: 902, category: '系统'),
      const QuickActionItem(label: '背包与装备', inputValue: 903, category: '系统'),
      const QuickActionItem(label: '角色档案', inputValue: 904, category: '系统'),
      const QuickActionItem(label: '存档管理', inputValue: 905, category: '系统'),
    ];
    return items;
  }

  @override
  Future<void> handleInput(SceneHost host, dynamic input) async {
    final rawStr = input.toString().trim();
    final cmdId = input is int ? input : int.tryParse(rawStr);

    if (cmdId == 901 || rawStr == 'move' || rawStr == 'map') {
      await host.pushScene(TravelScene());
      return;
    }
    if (cmdId == 902 || rawStr == 'shop') {
      final shop = host.registry.getShopForLocation(host.state.currentLocationId);
      if (shop == null) {
        host.buffer.printL('当前地点附近没有商店。', EngineColor.crimson);
      } else {
        await host.pushScene(ShopScene(shop));
      }
      return;
    }
    if (cmdId == 903 || rawStr == 'bag' || rawStr == 'inv') {
      await host.pushScene(InventoryScene());
      return;
    }
    if (cmdId == 904 || rawStr == 'status' || rawStr == 'char') {
      await host.pushScene(CharacterSheetScene());
      return;
    }
    if (cmdId == 905 || rawStr == 'save') {
      host.openSaveDialogFromScene();
      return;
    }

    if (cmdId != null) {
      final cmd = host.registry.getCommand(cmdId);
      if (cmd == null) {
        host.buffer.printL('未识别的指令编号：$cmdId', EngineColor.crimson);
        return;
      }
      if (!cmd.isAvailable(host.state)) {
        host.buffer.printL('当前条件下无法执行「${cmd.name}」。', EngineColor.crimson);
        return;
      }
      await host.executeCommand(cmd);
      return;
    }

    // 支持直接输入指令名称匹配
    final matched = host.registry.getAvailableCommands(host.state).where(
          (c) => c.name == rawStr,
        );
    if (matched.isNotEmpty) {
      await host.executeCommand(matched.first);
      return;
    }

    host.buffer.printL('未识别的输入「$rawStr」，请输入指令编号或点击上方按钮。', EngineColor.muted);
  }
}

/// 3. 地图移动子场景
class TravelScene extends GameScene {
  @override
  String get id => 'travel';

  @override
  String get title => '区域移动';

  List<LocationDefinition> _getDestinations(SceneHost host) {
    final current = host.registry.getLocation(host.state.currentLocationId);
    if (current != null && current.connectedIds.isNotEmpty) {
      return current.connectedIds
          .map(host.registry.getLocation)
          .whereType<LocationDefinition>()
          .toList();
    }
    return host.registry.locations.values
        .where((loc) => loc.id != host.state.currentLocationId)
        .toList();
  }

  @override
  void render(SceneHost host) {
    final current = host.registry.getLocation(host.state.currentLocationId);
    final destinations = _getDestinations(host);

    host.buffer.clear();
    host.buffer.batch(() {
      host.buffer.printHeader(
        '区域移动',
        subtitle: '当前位于：${current?.name ?? host.state.currentLocationId}',
        color: EngineColor.sky,
      );

      for (int i = 0; i < destinations.length; i++) {
        final loc = destinations[i];
        final costNote = loc.travelTimeCost > 0 ? '（耗时 ${loc.travelTimeCost} 时段）' : '（即时到达）';
        host.buffer.printButton(
          '[${i + 1}] ${loc.name}',
          i + 1,
          color: EngineColor.accent,
        );
        host.buffer.printL('  $costNote  ${loc.description}', EngineColor.muted);
      }

      host.buffer.lineBreak();
      host.buffer.printButtonL('[0] 返回主场景', 0, color: EngineColor.muted);
    });
  }

  @override
  List<QuickActionItem> getQuickActions(SceneHost host) {
    final destinations = _getDestinations(host);
    return <QuickActionItem>[
      for (int i = 0; i < destinations.length; i++)
        QuickActionItem(
          label: '[${i + 1}] 前往 ${destinations[i].name}',
          inputValue: i + 1,
          category: '移动',
        ),
      const QuickActionItem(label: '[0] 返回', inputValue: 0, category: '系统'),
    ];
  }

  @override
  Future<void> handleInput(SceneHost host, dynamic input) async {
    final idx = input is int ? input : int.tryParse(input.toString().trim());
    if (idx == 0) {
      host.buffer.clear();
      await host.popScene();
      return;
    }

    final destinations = _getDestinations(host);
    if (idx != null && idx >= 1 && idx <= destinations.length) {
      final dest = destinations[idx - 1];
      host.buffer.clear();
      host.buffer.printL('前往了【${dest.name}】。', EngineColor.sky, true);
      if (dest.travelTimeCost > 0) {
        await host.onAdvanceTime(dest.travelTimeCost);
      }
      await host.popScene();
      await host.onChangeLocation(dest.id);
      return;
    }

    host.buffer.printL('请输入有效的地点编号或 [0] 返回。', EngineColor.crimson);
  }
}

/// 4. 商店交易子场景（支持购买与出售模式切换）
class ShopScene extends GameScene {
  final ShopDefinition shop;
  bool _sellMode = false;

  ShopScene(this.shop);

  @override
  String get id => 'shop_${shop.id}';

  @override
  String get title => shop.name;

  @override
  void render(SceneHost host) {
    final state = host.state;
    final buffer = host.buffer;
    buffer.clear();
    buffer.batch(() {
      buffer.printHeader(
        shop.name,
        subtitle: '${_sellMode ? '出售模式' : '购买模式'} · 持有资金 \$${state.money}',
        color: EngineColor.amber,
      );
      if (shop.description.isNotEmpty) {
        buffer.printL(shop.description, EngineColor.muted);
        buffer.lineBreak();
      }

      if (!_sellMode) {
        final entries = host.shopService.getVisibleEntries(shop, state);
        if (entries.isEmpty) {
          buffer.printL('货架目前空空如也。', EngineColor.muted);
        } else {
          for (int i = 0; i < entries.length; i++) {
            final entry = entries[i];
            final item = host.registry.getItem(entry.itemId);
            if (item == null) continue;
            final price = host.shopService.getBuyPrice(shop, entry, item);
            final owned = state.getItemCount(item.id);
            final affordable = state.money >= price;
            buffer.printButton(
              '[${i + 1}] ${item.name}  (\$$price)',
              i + 1,
              color: affordable ? EngineColor.amber : EngineColor.muted,
              enabled: affordable,
            );
            buffer.printL(
              '  [${item.type.label}] 已持有:$owned · ${item.description}',
              EngineColor.muted,
            );
          }
        }
      } else {
        final sellableIds = state.inventory.keys.where((id) {
          final item = host.registry.getItem(id);
          return item != null && item.type != ItemType.keyItem && state.getItemCount(id) > 0;
        }).toList();

        if (sellableIds.isEmpty) {
          buffer.printL('背包中没有可出售的物品。', EngineColor.muted);
        } else {
          for (int i = 0; i < sellableIds.length; i++) {
            final item = host.registry.getItem(sellableIds[i])!;
            final sellPrice = host.shopService.getSellPrice(shop, item);
            final owned = state.getItemCount(item.id);
            buffer.printButton(
              '[${i + 1}] 出售 ${item.name} (+\$$sellPrice)',
              i + 1,
              color: EngineColor.emerald,
            );
            buffer.printL('  持有 ×$owned · ${item.description}', EngineColor.muted);
          }
        }
      }

      buffer.lineBreak();
      buffer.printButton(
        _sellMode ? '[9] 切换为购买模式' : '[9] 切换为出售模式',
        9,
        color: EngineColor.sky,
      );
      buffer.printButtonL('[0] 离开商店', 0, color: EngineColor.muted);
    });
  }

  @override
  List<QuickActionItem> getQuickActions(SceneHost host) => <QuickActionItem>[
    QuickActionItem(
      label: _sellMode ? '切换购买' : '切换出售',
      inputValue: 9,
      category: '商店',
    ),
    const QuickActionItem(label: '离开商店', inputValue: 0, category: '系统'),
  ];

  @override
  Future<void> handleInput(SceneHost host, dynamic input) async {
    final idx = input is int ? input : int.tryParse(input.toString().trim());
    if (idx == 0) {
      host.buffer.clear();
      await host.popScene();
      return;
    }
    if (idx == 9) {
      _sellMode = !_sellMode;
      return;
    }

    if (!_sellMode) {
      final entries = host.shopService.getVisibleEntries(shop, host.state);
      if (idx != null && idx >= 1 && idx <= entries.length) {
        final feedback = host.shopService.buy(shop, entries[idx - 1], host.state);
        host.buffer.printCallout(
          feedback.message,
          tone: feedback.ok ? CalloutTone.success : CalloutTone.danger,
        );
        await host.waitAnyKey(prompt: '点击或按回车继续逛商店...');
        return;
      }
    } else {
      final sellableIds = host.state.inventory.keys.where((id) {
        final item = host.registry.getItem(id);
        return item != null && item.type != ItemType.keyItem && host.state.getItemCount(id) > 0;
      }).toList();
      if (idx != null && idx >= 1 && idx <= sellableIds.length) {
        final feedback = host.shopService.sell(shop, sellableIds[idx - 1], host.state);
        host.buffer.printCallout(
          feedback.message,
          tone: feedback.ok ? CalloutTone.success : CalloutTone.danger,
        );
        await host.waitAnyKey(prompt: '点击或按回车继续...');
        return;
      }
    }

    host.buffer.printL('无效的商店操作编号。', EngineColor.crimson);
  }
}

/// 5. 背包与装备管理子场景
class InventoryScene extends GameScene {
  @override
  String get id => 'inventory';

  @override
  String get title => '背包与装备';

  @override
  void render(SceneHost host) {
    final state = host.state;
    final master = state.master;
    final buffer = host.buffer;

    buffer.clear();
    buffer.batch(() {
      buffer.printHeader(
        '背包与装备',
        subtitle: '${master.name} · 持有物品种类 ${state.inventory.length}',
        color: EngineColor.emerald,
      );

      // 当前穿戴装备
      buffer.printL('当前装备：', EngineColor.brightText, true);
      if (master.equipment.isEmpty) {
        buffer.printL('  （尚未穿戴任何装备）', EngineColor.muted);
      } else {
        int slotIdx = 100;
        master.equipment.forEach((slot, itemId) {
          slotIdx++;
          final item = host.registry.getItem(itemId);
          final bonuses = item?.statBonuses.entries
                  .map((e) => '${e.key}+${e.value}')
                  .join(' ') ??
              '';
          buffer.printButton(
            '[$slotIdx] 卸下 [$slot] ${item?.name ?? itemId}',
            'unequip:$slot',
            color: EngineColor.amber,
          );
          if (bonuses.isNotEmpty) {
            buffer.print('  ($bonuses)', color: EngineColor.emerald);
          }
          buffer.lineBreak();
        });
      }

      buffer.drawLine(char: '─', color: EngineColor.divider);
      buffer.printL('背包物品（点击即可使用、装备或赠予当前目标）：', EngineColor.brightText, true);

      final itemIds = state.inventory.keys.toList();
      if (itemIds.isEmpty) {
        buffer.printL('  背包空空如也。可以去商店购置补给或礼物。', EngineColor.muted);
      } else {
        for (int i = 0; i < itemIds.length; i++) {
          final id = itemIds[i];
          final count = state.getItemCount(id);
          final item = host.registry.getItem(id);
          if (item == null) continue;
          final actionHint = switch (item.type) {
            ItemType.consumable => '使用',
            ItemType.equipment => '装备',
            ItemType.gift => '赠予',
            _ => '查看',
          };
          buffer.printButton(
            '[${i + 1}] $actionHint ${item.name} ×$count',
            i + 1,
            color: EngineColor.accent,
          );
          buffer.printL('  [${item.type.label}] ${item.description}', EngineColor.muted);
        }
      }

      buffer.lineBreak();
      buffer.printButtonL('[0] 返回主场景', 0, color: EngineColor.muted);
    });
  }

  @override
  List<QuickActionItem> getQuickActions(SceneHost host) => const <QuickActionItem>[
    QuickActionItem(label: '返回主场景', inputValue: 0, category: '系统'),
  ];

  @override
  Future<void> handleInput(SceneHost host, dynamic input) async {
    final raw = input.toString().trim();
    if (raw == '0') {
      host.buffer.clear();
      await host.popScene();
      return;
    }

    if (raw.startsWith('unequip:')) {
      final slot = raw.substring('unequip:'.length);
      final feedback = host.inventoryService.unequipSlot(slot, host.state.master, host.state);
      host.buffer.printCallout(
        feedback.message,
        tone: feedback.ok ? CalloutTone.info : CalloutTone.danger,
      );
      await host.waitAnyKey(prompt: '点击或按回车继续...');
      return;
    }

    final idx = input is int ? input : int.tryParse(raw);
    final itemIds = host.state.inventory.keys.toList();
    if (idx != null && idx >= 1 && idx <= itemIds.length) {
      final feedback = await host.inventoryService.useItem(itemIds[idx - 1], host);
      host.buffer.printCallout(
        feedback.message,
        tone: feedback.ok ? CalloutTone.success : CalloutTone.warning,
      );
      await host.waitAnyKey(prompt: '点击或按回车继续...');
      return;
    }

    host.buffer.printL('无效的背包指令。', EngineColor.crimson);
  }
}

/// 6. 角色档案与目标切换子场景
class CharacterSheetScene extends GameScene {
  @override
  String get id => 'character_sheet';

  @override
  String get title => '角色档案';

  void _printCharacterBlock(SceneHost host, Character c, {required bool isMaster}) {
    final buffer = host.buffer;
    final tag = isMaster ? '主角' : (host.state.targetId == c.id ? '当前目标' : '同伴');
    buffer.print(c.name, color: EngineColor.brightText, bold: true);
    if (c.title.isNotEmpty) {
      buffer.print(' · ${c.title}', color: EngineColor.amber);
    }
    buffer.printL('  [$tag]', isMaster ? EngineColor.accent : EngineColor.sky);

    if (c.description.isNotEmpty) {
      buffer.printL('  ${c.description}', EngineColor.muted);
    }

    c.bases.forEach((key, base) {
      buffer.printBarL(
        label: '  $key',
        current: base.current,
        max: base.max,
        filledColor: key == '好感度' ? EngineColor.rose : EngineColor.emerald,
      );
    });

    if (c.abilities.isNotEmpty) {
      final ablText = c.abilities.entries.map((e) {
        final bonus = host.inventoryService.getEquipmentBonus(c, e.key);
        return bonus > 0 ? '${e.key} Lv.${e.value}(+$bonus)' : '${e.key} Lv.${e.value}';
      }).join('  ·  ');
      buffer.printL('  能力：$ablText', EngineColor.defaultText);
    }

    if (c.talents.isNotEmpty) {
      buffer.printL('  特质：${c.talents.keys.join(' · ')}', EngineColor.violet);
    }
    buffer.lineBreak();
  }

  @override
  void render(SceneHost host) {
    final state = host.state;
    final buffer = host.buffer;
    final companions = state.companions;

    buffer.clear();
    buffer.batch(() {
      buffer.printHeader('角色档案与同行目标', color: EngineColor.violet);
      _printCharacterBlock(host, state.master, isMaster: true);

      buffer.drawLine(char: '─', title: '同伴列表', color: EngineColor.divider);
      for (int i = 0; i < companions.length; i++) {
        final npc = companions[i];
        _printCharacterBlock(host, npc, isMaster: false);
        final isSelected = state.targetId == npc.id;
        buffer.printButtonL(
          isSelected ? '[${i + 1}] 已选为当前互动目标 (${npc.name})' : '[${i + 1}] 切换互动目标为 ${npc.name}',
          i + 1,
          color: isSelected ? EngineColor.muted : EngineColor.accent,
          enabled: !isSelected,
        );
        buffer.lineBreak();
      }

      buffer.printButtonL('[0] 返回主场景', 0, color: EngineColor.muted);
    });
  }

  @override
  List<QuickActionItem> getQuickActions(SceneHost host) {
    final companions = host.state.companions;
    return <QuickActionItem>[
      for (int i = 0; i < companions.length; i++)
        QuickActionItem(
          label: '目标：${companions[i].name}',
          inputValue: i + 1,
          category: '目标',
          enabled: host.state.targetId != companions[i].id,
        ),
      const QuickActionItem(label: '返回主场景', inputValue: 0, category: '系统'),
    ];
  }

  @override
  Future<void> handleInput(SceneHost host, dynamic input) async {
    final idx = input is int ? input : int.tryParse(input.toString().trim());
    if (idx == 0) {
      host.buffer.clear();
      await host.popScene();
      return;
    }
    final companions = host.state.companions;
    if (idx != null && idx >= 1 && idx <= companions.length) {
      final picked = companions[idx - 1];
      host.state.setTarget(picked.id);
      host.buffer.printCallout('已将当前互动目标切换为 ${picked.name}。', tone: CalloutTone.info);
      await host.waitAnyKey(prompt: '点击或按回车继续...');
      return;
    }
    host.buffer.printL('请输入有效的角色编号或 [0] 返回。', EngineColor.crimson);
  }
}
