import 'era_node.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'registry.dart';
import 'save_system.dart';
import 'text_span.dart';
import 'ui_config.dart';

/// 内置系统场景与可组合 HUD 积木访问引擎服务时的轻量契约（由 `EraEngine` 实现，避免与 `engine.dart` 循环引用）。
abstract class BuiltInSceneServices {
  EngineRegistry get registry;
  InventoryService get inventoryService;
  ShopService get shopService;
  SaveManager get saveManager;

  Future<ActionFeedback> useItemFromScene(String itemId);
}

GameUiConfig _uiConfigOf(EraContext ctx) {
  if (ctx is BuiltInSceneServices) {
    return (ctx as BuiltInSceneServices).registry.uiConfig;
  }
  return const GameUiConfig();
}

/// 栈式场景状态机管理器：支持 `push`、`pop`、`replace`、`resetTo` 与标准生命周期回调。
class SceneManager {
  final List<EraScene> _stack = <EraScene>[];

  /// 当前位于栈顶的活跃场景；栈空时为 `null`。
  EraScene? get current => _stack.isEmpty ? null : _stack.last;

  /// 当前场景栈深度。
  int get depth => _stack.length;

  /// 场景栈是否为空。
  bool get isEmpty => _stack.isEmpty;

  /// 只读场景栈快照（栈底到栈顶）。
  List<EraScene> get stack => List.unmodifiable(_stack);

  /// 压入一个新场景并调用其 [EraScene.onEnter]。
  Future<void> push(EraScene scene, EraContext ctx) async {
    _stack.add(scene);
    await scene.onEnter(ctx);
  }

  /// 弹出栈顶场景，依次调用其 [EraScene.onExit] 与新栈顶的 [EraScene.onResume]。
  Future<void> pop(EraContext ctx) async {
    if (_stack.isEmpty) return;
    final popped = _stack.removeLast();
    await popped.onExit(ctx);
    if (_stack.isNotEmpty) {
      await _stack.last.onResume(ctx);
    }
  }

  /// 替换当前栈顶场景。
  Future<void> replace(EraScene scene, EraContext ctx) async {
    if (_stack.isEmpty) {
      _stack.add(scene);
      await scene.onEnter(ctx);
      return;
    }
    final previous = _stack.removeLast();
    await previous.onExit(ctx);
    _stack.add(scene);
    await scene.onEnter(ctx);
  }

  /// 清空整条场景栈并重置为指定根场景。
  Future<void> resetTo(EraScene scene, EraContext ctx) async {
    while (_stack.isNotEmpty) {
      final previous = _stack.removeLast();
      await previous.onExit(ctx);
    }
    _stack.add(scene);
    await scene.onEnter(ctx);
  }

  /// 同步替换栈顶场景（供热重载即时切换自定义场景工厂并立即重绘）。
  void replaceTopSync(EraScene scene) {
    if (_stack.isNotEmpty) {
      _stack.removeLast();
    }
    _stack.add(scene);
  }
}

// =============================================================================
// 可组合声明式 HUD 积木（供自定义 EraScene 或默认 MainHubScene 自由拼装）
// =============================================================================

/// 单个基础属性进度条积木：自动读取指定角色的 `baseKey` 当前值与上限。
///
/// 当目标角色不存在、未定义该属性、或 [visibleWhen] / `GameUiConfig.baseVisibleWhen` 返回 `false` 时，
/// 自动退化为 [EmptyNode] 静默隐藏，不留下多余空行。
///
/// ```dart
/// Sequence([
///   const BaseMeter('体力', color: EngineColor.emerald),
///   BaseMeter(
///     '理智',
///     color: EngineColor.violet,
///     visibleWhen: (ctx) => ctx.flag<bool>('nightmare_unlocked') == true,
///   ),
/// ])
/// ```
class BaseMeter extends StatelessEraNode {
  /// 角色 `bases` 字典中的键名（如 `'体力'`、`'氧气'`、`'理智'`）。
  final String baseKey;

  /// 目标角色标识：`null` 或 `'master'` 为主角，`'target'` 为当前互动目标，其余按角色 ID 查找。
  final String? actor;

  /// 自定义显示标签；为空时默认使用 `角色名 属性名`（或仅 `属性名`，由 [prefixActorName] 控制）。
  final String? label;

  /// 未提供 [label] 时，是否在属性名前附加角色名（默认 `true`）。
  final bool prefixActorName;

  /// 进度条颜色；为 `null` 时自动从 `GameUiConfig.baseColors` 解析。
  final EngineColor? color;

  /// 桌面端等宽方块长度（默认 `16`）。
  final int length;

  /// 是否在右侧显示 `当前/上限` 数值（默认 `true`）。
  final bool showValues;

  /// 是否同时遵守 `GameUiConfig.baseVisibleWhen` 全局显隐策略（默认 `true`）。
  final bool respectUiVisibility;

  /// 单条级别的额外显隐条件；返回 `false` 时隐藏此条。
  final bool Function(EraContext ctx)? visibleWhen;

  const BaseMeter(
    this.baseKey, {
    this.actor,
    this.label,
    this.prefixActorName = true,
    this.color,
    this.length = 16,
    this.showValues = true,
    this.respectUiVisibility = true,
    this.visibleWhen,
  });

  Character? _resolveActor(EraContext ctx) {
    if (actor == null || actor == 'master') return ctx.master;
    if (actor == 'target') return ctx.target;
    return ctx.state.characters[actor];
  }

  @override
  EraNode build(EraContext ctx) {
    if (visibleWhen != null && !visibleWhen!(ctx)) {
      return const EmptyNode();
    }
    final character = _resolveActor(ctx);
    if (character == null || !character.hasBase(baseKey)) {
      return const EmptyNode();
    }
    final ui = _uiConfigOf(ctx);
    if (respectUiVisibility && !ui.isBaseVisible(ctx, character, baseKey)) {
      return const EmptyNode();
    }

    final slot = character.getBase(baseKey);
    final resolvedLabel =
        label ?? (prefixActorName ? '${character.name} $baseKey' : baseKey);

    return Meter(
      label: resolvedLabel,
      current: slot.current,
      max: slot.max,
      length: length,
      showValues: showValues,
      filledColor: color ?? ui.colorForBase(baseKey),
    );
  }
}

/// 批量渲染某个角色可见基础属性条的积木，支持白名单、黑名单、自定义前缀与逐条显隐过滤。
///
/// ```dart
/// // 在自定义主场景中只展示主角的氧气与电量，并隐藏理智条
/// CharacterBars(ctx.master, excludeKeys: const {'理智'})
/// ```
class CharacterBars extends StatelessEraNode {
  /// 要渲染的角色实例。
  final Character character;

  /// 白名单：若非空，仅按此顺序渲染包含的属性键。
  final List<String>? includeKeys;

  /// 黑名单：排除不需要展示的属性键。
  final Set<String> excludeKeys;

  /// 是否在标签前附加角色名（默认 `true`）。
  final bool prefixActorName;

  /// 标签前的额外缩进或前缀字符串（例如 `'  '`）。
  final String labelPrefix;

  /// 局部配色覆盖（优先于 `GameUiConfig.baseColors`）。
  final Map<String, EngineColor> colorOverrides;

  /// 是否遵守 `GameUiConfig.baseVisibleWhen` 全局显隐回调（默认 `true`）。
  final bool respectUiVisibility;

  /// 局部显隐过滤回调。
  final bool Function(EraContext ctx, String baseKey)? visibleWhen;

  const CharacterBars(
    this.character, {
    this.includeKeys,
    this.excludeKeys = const <String>{},
    this.prefixActorName = true,
    this.labelPrefix = '',
    this.colorOverrides = const <String, EngineColor>{},
    this.respectUiVisibility = true,
    this.visibleWhen,
  });

  @override
  EraNode build(EraContext ctx) {
    final ui = _uiConfigOf(ctx);
    final keys = includeKeys ?? character.bases.keys.toList();
    final meters = <EraNode>[];

    for (final key in keys) {
      if (excludeKeys.contains(key)) continue;
      if (!character.hasBase(key)) continue;
      if (respectUiVisibility && !ui.isBaseVisible(ctx, character, key)) {
        continue;
      }
      if (visibleWhen != null && !visibleWhen!(ctx, key)) continue;

      final slot = character.getBase(key);
      final namePart = prefixActorName ? '${character.name} $key' : key;
      meters.add(
        Meter(
          label: '$labelPrefix$namePart',
          current: slot.current,
          max: slot.max,
          filledColor: colorOverrides[key] ?? ui.colorForBase(key),
        ),
      );
    }

    if (meters.isEmpty) return const EmptyNode();
    return Sequence(meters);
  }
}

/// 可用行动指令按钮组积木：自动拉取当前地点与条件下可执行的所有 `EraCommand` 并生成按钮流。
///
/// 方便自定义主场景用一行 `const CommandButtonGroup()` 复用完整的指令过滤与路由能力。
class CommandButtonGroup extends StatelessEraNode {
  /// 区块标题（为空字符串时不输出标题行）。
  final String title;

  /// 仅筛选特定分类的指令；为 `null` 时展示全部可用指令。
  final String? category;

  /// 无可用指令时的提示文案。
  final String emptyText;

  const CommandButtonGroup({
    this.title = '可执行行动：',
    this.category,
    this.emptyText = '当前地点暂无可用行动，请尝试移动地点或休息。',
  });

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final availableCmds = services.registry.getAvailableCommands(
      ctx,
      category: category,
    );

    return Sequence([
      if (title.isNotEmpty)
        Narrate(title, color: EngineColor.brightText, bold: true),
      if (availableCmds.isEmpty)
        Narrate(emptyText, color: EngineColor.muted)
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
    ]);
  }
}

/// 内置子系统导航按钮组积木：自动依据 `GameUiConfig` 开关生成移动、商店、背包、档案与存档入口。
///
/// 若所有内置子系统均被关闭且未传入 [extraButtons]，自动退化为 [EmptyNode]。
class SystemNavBar extends StatelessEraNode {
  /// 区块标题（为空字符串时不输出标题行）。
  final String title;

  /// 追加在内置按钮之后的自定义子系统按钮。
  final List<EraNode> extraButtons;

  const SystemNavBar({
    this.title = '子系统与导航：',
    this.extraButtons = const <EraNode>[],
  });

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final ui = services.registry.uiConfig;
    final shop = ui.enableShop
        ? services.registry.getShopForLocation(ctx.locationId)
        : null;

    final buttons = <EraNode>[
      if (ui.enableTravel)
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
      if (ui.enableInventory)
        ActionButton(
          commandId: 903,
          label: '[903] 背包与装备',
          category: '系统',
          color: EngineColor.emerald,
          onPressed: (_) => PushScene(InventoryScene()),
        ),
      if (ui.enableCharacterSheet)
        ActionButton(
          commandId: 904,
          label: '[904] 角色档案',
          category: '系统',
          color: EngineColor.violet,
          onPressed: (_) => PushScene(CharacterSheetScene()),
        ),
      if (ui.enableSave)
        ActionButton(
          commandId: 905,
          label: '[905] 存档管理',
          category: '系统',
          color: EngineColor.muted,
          onPressed: (_) => const OpenSaveDialogNode(),
        ),
      ...extraButtons,
    ];

    if (buttons.isEmpty) return const EmptyNode();

    return Sequence([
      if (title.isNotEmpty) Narrate(title, color: EngineColor.muted, bold: true),
      InlineRow(buttons),
    ]);
  }
}

/// 可复用声明式组件：角色完整状态进度条卡（含基础属性、能力等级与特质）。
class CharacterStatusMeters extends StatelessEraNode {
  final Character character;
  final String? roleTag;

  const CharacterStatusMeters(this.character, {this.roleTag});

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    return Sequence([
      InlineRow([
        Narrate(
          character.name,
          color: EngineColor.brightText,
          bold: true,
          newLine: false,
        ),
        if (character.title.isNotEmpty)
          Narrate(
            ' · ${character.title}',
            color: EngineColor.amber,
            newLine: false,
          ),
        if (roleTag != null)
          Narrate('  [$roleTag]', color: EngineColor.accent, newLine: false),
      ]),
      if (character.description.isNotEmpty)
        Narrate('  ${character.description}', color: EngineColor.muted),
      CharacterBars(
        character,
        prefixActorName: false,
        labelPrefix: '  ',
      ),
      if (character.abilities.isNotEmpty)
        Narrate(
          '  能力：${character.abilities.entries.map((e) {
            final bonus = services.inventoryService.getEquipmentBonus(character, e.key);
            return bonus > 0 ? '${e.key} Lv.${e.value}(+$bonus)' : '${e.key} Lv.${e.value}';
          }).join('  ·  ')}',
        ),
      if (character.talents.isNotEmpty)
        Narrate(
          '  特质：${character.talents.keys.join(' · ')}',
          color: EngineColor.violet,
        ),
    ]);
  }
}

// =============================================================================
// 内置标准场景集合（均可由 GameUiConfig 的工厂或扩展点自由覆盖）
// =============================================================================

/// 1. 默认标题与模组启动场景（可通过 `GameUiConfig.titleSceneFactory` 整页替换）。
class TitleScene extends EraScene {
  bool _hasAutoSave = false;

  @override
  String get id => 'title';

  @override
  String get title => '标题画面';

  Future<void> _checkAutoSave(EraContext ctx) async {
    final services = ctx as BuiltInSceneServices;
    _hasAutoSave =
        (await services.saveManager.loadSlot(SaveManager.autoSaveSlotId)) !=
        null;
  }

  @override
  Future<void> onEnter(EraContext ctx) => _checkAutoSave(ctx);

  @override
  Future<void> onResume(EraContext ctx) => _checkAutoSave(ctx);

  @override
  EraNode build(EraContext ctx) {
    final services = ctx as BuiltInSceneServices;
    final meta = services.registry.meta;
    final ui = services.registry.uiConfig;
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
      if (ui.enableSave)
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

/// 2. 默认主枢纽场景（零硬编码属性名，完全响应 `GameUiConfig` 的扩展点、显隐条件、货币格式与子系统开关）。
///
/// 若游戏需要彻底自由的主界面排版，可通过 `GameUiConfig.mainSceneFactory` 替换为自定义 `EraScene`，
/// 并在其中自由组合 [BaseMeter]、[CharacterBars]、[CommandButtonGroup]、[SystemNavBar]。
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
    final ui = services.registry.uiConfig;
    final target = ctx.target;

    final cal = ctx.calendar;
    final holidayTag =
        cal.isHoliday ? ' · ${cal.holidayNames.join(' / ')}' : '';

    return Sequence([
      RuleLine(
        title:
            '${cal.dateLabel} · ${cal.timeLabel}$holidayTag · ${ctx.locationName}',
      ),
      if (ctx.locationDescription.isNotEmpty)
        Narrate(ctx.locationDescription, color: EngineColor.muted),
      if (ui.hubHeaderBuilder != null) ui.hubHeaderBuilder!(ctx),
      if (ui.hubStatusBuilder != null)
        ui.hubStatusBuilder!(ctx)
      else ...[
        CharacterBars(ctx.master),
        if (target != null) CharacterBars(target),
      ],
      if (ui.showCurrency || target != null)
        InlineRow([
          if (ui.showCurrency) ...[
            Narrate(
              '当前${ui.currencyLabel}: ',
              color: EngineColor.muted,
              newLine: false,
            ),
            Narrate(
              ui.formatMoney(ctx.money),
              color: EngineColor.amber,
              bold: true,
              newLine: false,
            ),
          ],
          if (target != null) ...[
            if (ui.showCurrency)
              const Narrate(
                '   ·   ',
                color: EngineColor.muted,
                newLine: false,
              ),
            const Narrate('同行目标: ', color: EngineColor.muted, newLine: false),
            Narrate(
              target.name,
              color: EngineColor.accent,
              bold: true,
              newLine: false,
            ),
          ],
        ]),
      const RuleLine(),
      const CommandButtonGroup(),
      const SpacerLine(),
      const SystemNavBar(),
      if (ui.hubFooterBuilder != null) ...[
        const SpacerLine(),
        ui.hubFooterBuilder!(ctx),
      ],
    ]);
  }
}

/// 3. 区域移动子场景。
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
      Heading(
        '区域移动',
        subtitle: '当前位于：${ctx.locationName}',
        color: EngineColor.sky,
      ),
      for (final loc in destinations)
        InlineRow([
          ActionButton(
            label: loc.name,
            category: '移动',
            subtitle: loc.description,
            onPressed: (_) => Sequence([
              const ClearScreen(),
              Narrate(
                '前往了【${loc.name}】。',
                color: EngineColor.sky,
                bold: true,
              ),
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

/// 4. 商店交易子场景（自带局部 UI 状态 `_sellMode`，按 `shopId` 动态读取最新商店定义以支持热重载）。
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
    final ui = services.registry.uiConfig;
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
        subtitle:
            '${_sellMode ? '出售模式' : '购买模式'} · 持有${ui.currencyLabel} ${ui.formatMoney(ctx.money)}',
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
                  label:
                      '出售 ${item.name} (+${ui.formatMoney(services.shopService.getSellPrice(shop, item))})',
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

/// 商店购买行可复用组件。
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
    final ui = services.registry.uiConfig;
    final affordable = ctx.money >= price;
    return InlineRow([
      ActionButton(
        label: '${item.name} (${ui.formatMoney(price)})',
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

/// 5. 背包与装备管理子场景。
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
                  final fb = services.inventoryService.unequipSlot(
                    entry.key,
                    c.master,
                    c.state,
                  );
                  return Sequence([
                    Notice(
                      fb.message,
                      tone: fb.ok ? CalloutTone.info : CalloutTone.danger,
                    ),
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
      const Narrate(
        '背包物品（点击即可使用、装备或赠予当前目标）：',
        color: EngineColor.brightText,
        bold: true,
      ),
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

/// 6. 角色档案与目标切换子场景。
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
