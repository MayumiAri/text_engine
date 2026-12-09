import 'era_node.dart';
import 'game_state.dart';

/// 物品类型分类
enum ItemType {
  consumable,
  equipment,
  gift,
  keyItem,
  material,
}

extension ItemTypeLabel on ItemType {
  String get label => switch (this) {
    ItemType.consumable => '消耗品',
    ItemType.equipment => '装备',
    ItemType.gift => '赠礼',
    ItemType.keyItem => '关键道具',
    ItemType.material => '素材',
  };
}

/// 纯 Dart 声明式物品定义（支持原生 `onUse: (ctx) => EraNode` 差异化效果树）
class ItemDefinition {
  final String id;
  final String name;
  final String description;
  final ItemType type;
  final int price;
  final int sellPrice;
  final String? equipSlot;
  final Map<String, int> statBonuses;
  final EraNodeBuilder? onUse;
  final List<String> tags;

  const ItemDefinition({
    required this.id,
    required this.name,
    required this.description,
    this.type = ItemType.consumable,
    this.price = 100,
    int? sellPrice,
    this.equipSlot,
    this.statBonuses = const <String, int>{},
    this.onUse,
    this.tags = const <String>[],
  }) : sellPrice = sellPrice ?? (price ~/ 2);
}

/// 商店货架条目
class ShopItemEntry {
  final String itemId;
  final int? priceOverride;
  final EraCondition? available;

  const ShopItemEntry({
    required this.itemId,
    this.priceOverride,
    this.available,
  });
}

/// 商店定义（可绑定特定地点或作为全局商店）
class ShopDefinition {
  final String id;
  final String name;
  final String description;
  final String? locationId;
  final double buyMultiplier;
  final double sellMultiplier;
  final List<ShopItemEntry> entries;

  const ShopDefinition({
    required this.id,
    required this.name,
    this.description = '',
    this.locationId,
    this.buyMultiplier = 1.0,
    this.sellMultiplier = 0.5,
    this.entries = const <ShopItemEntry>[],
  });
}

/// 物品操作或交易结果反馈
class ActionFeedback {
  final bool ok;
  final String message;

  const ActionFeedback(this.ok, this.message);
}

/// 背包与装备管理服务
class InventoryService {
  final Map<String, ItemDefinition> Function() _itemRegistryProvider;

  InventoryService({
    required Map<String, ItemDefinition> Function() itemRegistryProvider,
  }) : _itemRegistryProvider = itemRegistryProvider;

  ItemDefinition? getItem(String itemId) => _itemRegistryProvider()[itemId];

  /// 计算角色当前穿戴装备对指定能力（ABL）的总加成
  int getEquipmentBonus(Character character, String abilityKey) {
    final items = _itemRegistryProvider();
    int total = 0;
    for (final itemId in character.equipment.values) {
      final def = items[itemId];
      if (def != null) {
        total += def.statBonuses[abilityKey] ?? 0;
      }
    }
    return total;
  }

  /// 使用消耗品、装备物品或向当前目标赠送礼物
  Future<ActionFeedback> useItem(
    String itemId,
    EraContext ctx,
    Future<void> Function(EraNode node) runNode,
  ) async {
    final state = ctx.state;
    final def = getItem(itemId);
    if (def == null) {
      return const ActionFeedback(false, '未找到该物品定义。');
    }
    if (!state.hasItem(itemId)) {
      return ActionFeedback(false, '背包中没有「${def.name}」。');
    }

    if (def.type == ItemType.equipment) {
      return equipItem(itemId, state.master, state);
    }

    if (def.type == ItemType.keyItem || def.type == ItemType.material) {
      return ActionFeedback(false, '「${def.name}」无法直接使用，通常在特定剧情或委托中发挥作用。');
    }

    if (def.type == ItemType.gift && state.target == null) {
      return ActionFeedback(false, '当前没有选定同伴目标，无法赠送「${def.name}」。');
    }

    state.removeItem(itemId, 1);
    if (def.onUse != null) {
      await runNode(def.onUse!(ctx));
    }

    final verb = def.type == ItemType.gift
        ? '已将「${def.name}」赠予 ${state.target!.name}。'
        : '已使用「${def.name}」。';
    return ActionFeedback(true, verb);
  }

  /// 穿戴装备（原槽位装备自动退回背包）
  ActionFeedback equipItem(String itemId, Character character, GameState state) {
    final def = getItem(itemId);
    if (def == null || def.type != ItemType.equipment) {
      return const ActionFeedback(false, '该物品不是可穿戴装备。');
    }
    if (!state.hasItem(itemId)) {
      return ActionFeedback(false, '背包中缺少「${def.name}」。');
    }

    final slot = def.equipSlot ?? '饰品';
    final previousId = character.equipment[slot];
    if (previousId != null) {
      state.addItem(previousId, 1);
    }
    state.removeItem(itemId, 1);
    character.equipment[slot] = itemId;
    state.touch();

    final bonusSummary = def.statBonuses.entries
        .map((e) => '${e.key} +${e.value}')
        .join('、');
    final suffix = bonusSummary.isEmpty ? '' : '（$bonusSummary）';
    return ActionFeedback(true, '${character.name} 已装备「${def.name}」至 [$slot]$suffix。');
  }

  /// 卸下装备并退回背包
  ActionFeedback unequipSlot(String slot, Character character, GameState state) {
    final itemId = character.equipment.remove(slot);
    if (itemId == null) {
      return ActionFeedback(false, '槽位 [$slot] 当前没有装备。');
    }
    state.addItem(itemId, 1);
    final def = getItem(itemId);
    return ActionFeedback(true, '已卸下「${def?.name ?? itemId}」并放回背包。');
  }
}

/// 商店交易服务
class ShopService {
  final Map<String, ItemDefinition> Function() _itemRegistryProvider;

  ShopService({
    required Map<String, ItemDefinition> Function() itemRegistryProvider,
  }) : _itemRegistryProvider = itemRegistryProvider;

  int getBuyPrice(ShopDefinition shop, ShopItemEntry entry, ItemDefinition item) {
    final basePrice = entry.priceOverride ?? item.price;
    return (basePrice * shop.buyMultiplier).round().clamp(1, 9999999);
  }

  int getSellPrice(ShopDefinition shop, ItemDefinition item) {
    return (item.price * shop.sellMultiplier).round().clamp(1, 9999999);
  }

  List<ShopItemEntry> getVisibleEntries(ShopDefinition shop, EraContext ctx) {
    return shop.entries
        .where((e) => e.available?.call(ctx) ?? true)
        .toList();
  }

  ActionFeedback buy(
    ShopDefinition shop,
    ShopItemEntry entry,
    EraContext ctx, {
    int quantity = 1,
  }) {
    if (quantity <= 0) {
      return const ActionFeedback(false, '购买数量必须大于 0。');
    }
    final item = _itemRegistryProvider()[entry.itemId];
    if (item == null) {
      return const ActionFeedback(false, '商品不存在。');
    }
    if (!(entry.available?.call(ctx) ?? true)) {
      return ActionFeedback(false, '当前未满足购买「${item.name}」的条件。');
    }
    final unitPrice = getBuyPrice(shop, entry, item);
    final totalCost = unitPrice * quantity;
    if (!ctx.state.spendMoney(totalCost)) {
      return ActionFeedback(false, '资金不足（需要 \$$totalCost，当前仅有 \$${ctx.money}）。');
    }
    ctx.state.addItem(item.id, quantity);
    return ActionFeedback(true, '购买了「${item.name}」×$quantity，花费 \$$totalCost。');
  }

  ActionFeedback sell(
    ShopDefinition shop,
    String itemId,
    GameState state, {
    int quantity = 1,
  }) {
    if (quantity <= 0) {
      return const ActionFeedback(false, '出售数量必须大于 0。');
    }
    final item = _itemRegistryProvider()[itemId];
    if (item == null) {
      return const ActionFeedback(false, '未知物品，无法出售。');
    }
    if (item.type == ItemType.keyItem) {
      return ActionFeedback(false, '关键道具「${item.name}」不可出售。');
    }
    if (!state.removeItem(itemId, quantity)) {
      return ActionFeedback(false, '背包中「${item.name}」数量不足。');
    }
    final revenue = getSellPrice(shop, item) * quantity;
    state.addMoney(revenue);
    return ActionFeedback(true, '出售了「${item.name}」×$quantity，获得 \$$revenue。');
  }
}
