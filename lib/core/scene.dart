import 'era_node.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'registry.dart';
import 'save_system.dart';
import 'text_span.dart';

/// 内置系统场景访问核心服务时的轻量契约（由 EraEngine 实现，避免与 engine.dart 循环引用）
abstract class BuiltInSceneServices {
  EngineRegistry get registry;
  InventoryService get inventoryService;
  ShopService get shopService;
  SaveManager get saveManager;

  Future<ActionFeedback> useItemFromScene(String itemId);
}

/// 栈式场景状态机管理器
class SceneManager {
  final List<EraScene> _stack = <EraScene>[];

  EraScene? get current => _stack.isEmpty ? null : _stack.last;
  int get depth => _stack.length;
  bool get isEmpty => _stack.isEmpty;
  List<EraScene> get stack => List.unmodifiable(_stack);

  Future<void> push(EraScene scene, EraContext ctx) async {
    _stack.add(scene);
    await scene.onEnter(ctx);
  }

  Future<void> pop(EraContext ctx) async {
    if (_stack.isEmpty) return;
    final popped = _stack.removeLast();
    await popped.onExit(ctx);
    if (_stack.isNotEmpty) {
      await _stack.last.onResume(ctx);
    }
  }

  Future<void> replace(EraScene scene, EraContext ctx) async {
    if (_stack.isNotEmpty) {
      final previous = _stack.removeLast();
      await previous.onExit(ctx);
    }
    _stack.add(scene);
    await scene.onEnter(ctx);
  }

  Future<void> resetTo(EraScene scene, EraContext ctx) async {
    while (_stack.isNotEmpty) {
      final previous = _stack.removeLast();
      await previous.onExit(ctx);
    }
    _stack.add(scene);
    await scene.onEnter(ctx);
  }
}

/// 可复用声明式组件示例：角色状态进度条卡（StatelessEraNode）
class CharacterStatusMeters extends StatelessEraNode {
  final Character character;
  final String? roleTag;

  const CharacterStatusMeters(this.character, {this.roleTag});

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    return Sequence([
      InlineRow([
        Narrate(character.name, color: EngineColor.brightText, bold: true, newLine: false),
        if (character.title.isNotEmpty)
          Narrate(' · ${character.title}', color: EngineColor.amber, newLine: false),
        if (roleTag != null)
          Narrate('  [$roleTag]', color: EngineColor.accent, newLine: false),
      ]),
      if (character.description.isNotEmpty)
        Narrate('  ${character.description}', color: EngineColor.muted),
      for (final entry in character.bases.entries)
        Meter(
          label: '  ${entry.key}',
          current: entry.value.current,
          max: entry.value.max,
          filledColor: switch (entry.key) {
            '好感度' => EngineColor.rose,
            '气力' => EngineColor.sky,
            '理智' => EngineColor.violet,
            _ => EngineColor.emerald,
          },
        ),
      if (character.abilities.isNotEmpty)
        Narrate(
          '  能力：${character.abilities.entries.map((e) {
            final bonus = services.inventoryService.getEquipmentBonus(character, e.key);
            return bonus > 0 ? '${e.key} Lv.${e.value}(+$bonus)' : '${e.key} Lv.${e.value}';
          }).join('  ·  ')}',
        ),
      if (character.talents.isNotEmpty)
        Narrate('  特质：${character.talents.keys.join(' · ')}', color: EngineColor.violet),
    ]);
  }
}

/// 1. 标题与模组启动场景（纯声明式 EraScene）
class TitleScene extends EraScene {
  bool _hasAutoSave = false;

  @override
  String get id => 'title';

  @override
  String get title => '标题画面';

  Future<void> _checkAutoSave(EraContext ctx) async {
    final services = ctx as BuiltInSceneServices;
    _hasAutoSave = (await services.saveManager.loadSlot(SaveManager.autoSaveSlotId)) != null;
  }

  @override
  Future<void> onEnter(EraContext ctx) => _checkAutoSave(ctx);

  @override
  Future<void> onResume(EraContext ctx) => _checkAutoSave(ctx);

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final meta = services.registry.meta;
    final modules = services.registry.loadedModuleSummaries;

    return Sequence([
      Heading(meta.title, subtitle: meta.subtitle, color: EngineColor.accent),
      const Narrate(
        '基于 Flutter 风格纯 Dart 声明式节点树构建的 ERA 文字游戏引擎。所有场景、指令、条件事件、物品与分支剧情统一以原生 Dart 与 switch 表达式组合而成。',
      ),
      const SpacerLine(),
      if (modules.isNotEmpty) ...[
        const Narrate('已加载游戏模组：', color: EngineColor.muted, bold: true),
        for (final mod in modules) Narrate('  · $mod', color: EngineColor.sky),
        const SpacerLine(),
      ],
      ActionButton(
        commandId: 1,
        label: '开始新旅程',
        category: '启动',
        color: EngineColor.accent,
        bold: true,
        isPrimary: true,
        onPressed: (_) => const StartNewGameNode(),
      ),
      if (_hasAutoSave)
        ActionButton(
          commandId: 2,
          label: '继续上次自动存档',
          category: '启动',
          color: EngineColor.emerald,
          onPressed: (_) => const LoadSlotNode(SaveManager.autoSaveSlotId),
        ),
      ActionButton(
        commandId: 3,
        label: '打开存档管理 / 导入 JSON',
        category: '系统',
        color: EngineColor.amber,
        onPressed: (_) => const OpenSaveDialogNode(),
      ),
      const SpacerLine(),
    ]);
  }
}

/// 2. 主枢纽场景（经典 ERA 状态流 + 行动指令 + 子系统导航，全部由 build(ctx) 声明式生成）
class MainHubScene extends EraScene {
  @override
  String get id => 'main_hub';

  @override
  String get title => '主场景';

  @override
  bool get clearBeforeRender => false;

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final shop = services.registry.getShopForLocation(ctx.locationId);
    final availableCmds = services.registry.getAvailableCommands(ctx);
    final hp = ctx.master.getBase('体力');
    final sp = ctx.master.getBase('气力');
    final target = ctx.target;

    return Sequence([
      RuleLine(title: '第 ${ctx.day} 天 · ${ctx.timeSlotName} · ${ctx.locationName}'),
      if (ctx.locationDescription.isNotEmpty)
        Narrate(ctx.locationDescription, color: EngineColor.muted),
      Meter(
        label: '${ctx.master.name} 体力',
        current: hp.current,
        max: hp.max,
        filledColor: EngineColor.emerald,
      ),
      Meter(
        label: '${ctx.master.name} 气力',
        current: sp.current,
        max: sp.max,
        filledColor: EngineColor.sky,
      ),
      if (target != null && target.hasBase('好感度'))
        Meter(
          label: '${target.name} 好感',
          current: target.getBase('好感度').current,
          max: target.getBase('好感度').max,
          filledColor: EngineColor.rose,
        ),
      InlineRow([
        const Narrate('当前资金: ', color: EngineColor.muted, newLine: false),
        Narrate('\$${ctx.money}', color: EngineColor.amber, bold: true, newLine: false),
        if (target != null) ...[
          const Narrate('   ·   同行目标: ', color: EngineColor.muted, newLine: false),
          Narrate(target.name, color: EngineColor.accent, bold: true, newLine: false),
        ],
      ]),
      const RuleLine(),
      const Narrate('可执行行动：', color: EngineColor.brightText, bold: true),
      if (availableCmds.isEmpty)
        const Narrate('当前地点暂无可用行动，请尝试移动地点或休息。', color: EngineColor.muted)
      else
        InlineRow([
          for (final cmd in availableCmds)
            ActionButton(
              commandId: cmd.id,
              label: '[${cmd.id.toString().padLeft(3, '0')}] ${cmd.name}',
              category: cmd.category,
              subtitle: cmd.description,
              onPressed: (_) => ExecuteCommandNode(cmd.id),
            ),
        ]),
      const SpacerLine(),
      const Narrate('子系统与导航：', color: EngineColor.muted, bold: true),
      InlineRow([
        ActionButton(
          commandId: 901,
          label: '[901] 移动地点',
          category: '系统',
          color: EngineColor.sky,
          onPressed: (_) => PushScene(TravelScene()),
        ),
        if (shop != null)
          ActionButton(
            commandId: 902,
            label: '[902] ${shop.name}',
            category: '系统',
            color: EngineColor.amber,
            onPressed: (_) => PushScene(ShopScene(shop)),
          ),
        ActionButton(
          commandId: 903,
          label: '[903] 背包与装备',
          category: '系统',
          color: EngineColor.emerald,
          onPressed: (_) => PushScene(InventoryScene()),
        ),
        ActionButton(
          commandId: 904,
          label: '[904] 角色档案',
          category: '系统',
          color: EngineColor.violet,
          onPressed: (_) => PushScene(CharacterSheetScene()),
        ),
        ActionButton(
          commandId: 905,
          label: '[905] 存档管理',
          category: '系统',
          color: EngineColor.muted,
          onPressed: (_) => const OpenSaveDialogNode(),
        ),
      ]),
    ]);
  }
}

/// 3. 区域移动子场景
class TravelScene extends EraScene {
  @override
  String get id => 'travel';

  @override
  String get title => '区域移动';

  List<LocationDefinition> _destinations(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final current = services.registry.getLocation(ctx.locationId);
    if (current != null && current.connectedIds.isNotEmpty) {
      return current.connectedIds
          .map(services.registry.getLocation)
          .whereType<LocationDefinition>()
          .toList();
    }
    return services.registry.locations.values
        .where((loc) => loc.id != ctx.locationId)
        .toList();
  }

  @override
  EraNode build(EraContext ctx) {
    final destinations = _destinations(ctx);

    return Sequence([
      Heading('区域移动', subtitle: '当前位于：${ctx.locationName}', color: EngineColor.sky),
      for (final loc in destinations)
        InlineRow([
          ActionButton(
            label: loc.name,
            category: '移动',
            subtitle: loc.description,
            onPressed: (_) => Sequence([
              const ClearScreen(),
              Narrate('前往了【${loc.name}】。', color: EngineColor.sky, bold: true),
              if (loc.travelTimeCost > 0)
                Mutate((tx) => tx.advanceTime(loc.travelTimeCost)),
              const PopScene(clearScreen: false),
              Mutate((tx) => tx.moveTo(loc.id)),
            ]),
          ),
          Narrate(
            '  ${loc.travelTimeCost > 0 ? '（耗时 ${loc.travelTimeCost} 时段）' : '（即时到达）'} ${loc.description}',
            color: EngineColor.muted,
            newLine: false,
          ),
        ]),
      const SpacerLine(),
      ActionButton(
        commandId: 0,
        label: '[0] 返回主场景',
        category: '系统',
        color: EngineColor.muted,
        onPressed: (_) => const PopScene(),
      ),
    ]);
  }
}

/// 4. 商店交易子场景（自带局部 UI 状态 `_sellMode`，按 `shopId` 动态读取最新商店定义以支持热重载）
class ShopScene extends EraScene {
  final String shopId;
  final ShopDefinition _fallbackShop;
  bool _sellMode = false;

  ShopScene(ShopDefinition shop)
      : shopId = shop.id,
        _fallbackShop = shop;

  @override
  String get id => 'shop_$shopId';

  @override
  String get title => _fallbackShop.name;

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final shop = services.registry.getShop(shopId) ?? _fallbackShop;
    final entries = services.shopService.getVisibleEntries(shop, ctx);
    final sellableIds = ctx.state.inventory.keys.where((id) {
      final item = services.registry.getItem(id);
      return item != null &&
          item.type != ItemType.keyItem &&
          ctx.itemCount(id) > 0;
    }).toList();

    return Sequence([
      Heading(
        shop.name,
        subtitle: '${_sellMode ? '出售模式' : '购买模式'} · 持有资金 \$${ctx.money}',
        color: EngineColor.amber,
      ),
      if (shop.description.isNotEmpty) ...[
        Narrate(shop.description, color: EngineColor.muted),
        const SpacerLine(),
      ],
      if (!_sellMode)
        if (entries.isEmpty)
          const Narrate('货架目前空空如也。', color: EngineColor.muted)
        else
          Sequence([
            for (final entry in entries)
              if (services.registry.getItem(entry.itemId) case final item?)
                BuilderShopBuyRow(
                  shop: shop,
                  entry: entry,
                  item: item,
                  price: services.shopService.getBuyPrice(shop, entry, item),
                ),
          ])
      else if (sellableIds.isEmpty)
        const Narrate('背包中没有可出售的物品。', color: EngineColor.muted)
      else
        Sequence([
          for (final itemId in sellableIds)
            if (services.registry.getItem(itemId) case final item?)
              InlineRow([
                ActionButton(
                  label: '出售 ${item.name} (+\$${services.shopService.getSellPrice(shop, item)})',
                  category: '出售',
                  color: EngineColor.emerald,
                  showInQuickBar: false,
                  onPressed: (c) {
                    final fb = services.shopService.sell(shop, item.id, c.state);
                    return Sequence([
                      Notice(
                        fb.message,
                        tone: fb.ok ? CalloutTone.success : CalloutTone.danger,
                      ),
                      const Pause(prompt: '点击或按回车继续...'),
                    ]);
                  },
                ),
                Narrate(
                  '  持有 ×${ctx.itemCount(item.id)} · ${item.description}',
                  color: EngineColor.muted,
                  newLine: false,
                ),
              ]),
        ]),
      const SpacerLine(),
      InlineRow([
        ActionButton(
          commandId: 9,
          label: _sellMode ? '[9] 切换为购买模式' : '[9] 切换为出售模式',
          category: '商店',
          color: EngineColor.sky,
          onPressed: (_) {
            _sellMode = !_sellMode;
            return const EmptyNode();
          },
        ),
        ActionButton(
          commandId: 0,
          label: '[0] 离开商店',
          category: '系统',
          color: EngineColor.muted,
          onPressed: (_) => const PopScene(),
        ),
      ]),
    ]);
  }
}

/// 商店购买行可复用组件
class BuilderShopBuyRow extends StatelessEraNode {
  final ShopDefinition shop;
  final ShopItemEntry entry;
  final ItemDefinition item;
  final int price;

  const BuilderShopBuyRow({
    required this.shop,
    required this.entry,
    required this.item,
    required this.price,
  });

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final affordable = ctx.money >= price;
    return InlineRow([
      ActionButton(
        label: '${item.name} (\$$price)',
        category: '购买',
        color: affordable ? EngineColor.amber : EngineColor.muted,
        enabled: affordable,
        showInQuickBar: false,
        onPressed: (c) {
          final fb = services.shopService.buy(shop, entry, c);
          return Sequence([
            Notice(
              fb.message,
              tone: fb.ok ? CalloutTone.success : CalloutTone.danger,
            ),
            const Pause(prompt: '点击或按回车继续逛商店...'),
          ]);
        },
      ),
      Narrate(
        '  [${item.type.label}] 已持有:${ctx.itemCount(item.id)} · ${item.description}',
        color: EngineColor.muted,
        newLine: false,
      ),
    ]);
  }
}

/// 5. 背包与装备管理子场景
class InventoryScene extends EraScene {
  @override
  String get id => 'inventory';

  @override
  String get title => '背包与装备';

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final master = ctx.master;
    final itemIds = ctx.state.inventory.keys.toList();

    return Sequence([
      Heading(
        '背包与装备',
        subtitle: '${master.name} · 持有物品种类 ${itemIds.length}',
        color: EngineColor.emerald,
      ),
      const Narrate('当前穿戴装备：', color: EngineColor.brightText, bold: true),
      if (master.equipment.isEmpty)
        const Narrate('  （尚未穿戴任何装备）', color: EngineColor.muted)
      else
        Sequence([
          for (final entry in master.equipment.entries)
            InlineRow([
              ActionButton(
                label: '卸下 [${entry.key}] ${ctx.itemName(entry.value)}',
                category: '装备',
                color: EngineColor.amber,
                showInQuickBar: false,
                onPressed: (c) {
                  final fb = services.inventoryService
                      .unequipSlot(entry.key, c.master, c.state);
                  return Sequence([
                    Notice(fb.message, tone: fb.ok ? CalloutTone.info : CalloutTone.danger),
                    const Pause(prompt: '点击或按回车继续...'),
                  ]);
                },
              ),
              if (services.registry.getItem(entry.value) case final def?
                  when def.statBonuses.isNotEmpty)
                Narrate(
                  '  (${def.statBonuses.entries.map((b) => '${b.key}+${b.value}').join(' ')})',
                  color: EngineColor.emerald,
                  newLine: false,
                ),
            ]),
        ]),
      const RuleLine(),
      const Narrate('背包物品（点击即可使用、装备或赠予当前目标）：', color: EngineColor.brightText, bold: true),
      if (itemIds.isEmpty)
        const Narrate('  背包空空如也。可以去商店购置补给或赠礼。', color: EngineColor.muted)
      else
        Sequence([
          for (final id in itemIds)
            if (services.registry.getItem(id) case final item?)
              InlineRow([
                ActionButton(
                  label: '${switch (item.type) {
                    ItemType.consumable => '使用',
                    ItemType.equipment => '装备',
                    ItemType.gift => '赠予',
                    _ => '查看',
                  }} ${item.name} ×${ctx.itemCount(id)}',
                  category: '背包',
                  showInQuickBar: false,
                  onPressed: (_) async {
                    final fb = await services.useItemFromScene(id);
                    return Sequence([
                      Notice(
                        fb.message,
                        tone: fb.ok ? CalloutTone.success : CalloutTone.warning,
                      ),
                      const Pause(prompt: '点击或按回车继续...'),
                    ]);
                  },
                ),
                Narrate(
                  '  [${item.type.label}] ${item.description}',
                  color: EngineColor.muted,
                  newLine: false,
                ),
              ]),
        ]),
      const SpacerLine(),
      ActionButton(
        commandId: 0,
        label: '[0] 返回主场景',
        category: '系统',
        color: EngineColor.muted,
        onPressed: (_) => const PopScene(),
      ),
    ]);
  }
}

/// 6. 角色档案与目标切换子场景
class CharacterSheetScene extends EraScene {
  @override
  String get id => 'character_sheet';

  @override
  String get title => '角色档案';

  @override
  EraNode build(EraContext ctx) {
    final companions = ctx.state.companions;

    return Sequence([
      const Heading('角色档案与同行目标', color: EngineColor.violet),
      CharacterStatusMeters(ctx.master, roleTag: '主角'),
      const SpacerLine(),
      const RuleLine(title: '同伴列表'),
      for (final npc in companions) ...[
        CharacterStatusMeters(
          npc,
          roleTag: ctx.targetIs(npc.id) ? '当前目标' : '同伴',
        ),
        ActionButton(
          label: ctx.targetIs(npc.id)
              ? '已选为当前互动目标 (${npc.name})'
              : '切换互动目标为 ${npc.name}',
          category: '目标',
          color: ctx.targetIs(npc.id) ? EngineColor.muted : EngineColor.accent,
          enabled: !ctx.targetIs(npc.id),
          onPressed: (_) => Sequence([
            Mutate((tx) => tx.setTarget(npc.id)),
            Notice('已将当前互动目标切换为 ${npc.name}。', tone: CalloutTone.info),
            const Pause(prompt: '点击或按回车继续...'),
          ]),
        ),
        const SpacerLine(),
      ],
      ActionButton(
        commandId: 0,
        label: '[0] 返回主场景',
        category: '系统',
        color: EngineColor.muted,
        onPressed: (_) => const PopScene(),
      ),
    ]);
  }
}
