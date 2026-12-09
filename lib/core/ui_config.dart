import 'era_node.dart';
import 'game_state.dart';
import 'text_span.dart';

/// 场景工厂函数签名：用于在游戏启动、读档、重置或热重载时构造自定义标题页或主场景。
typedef EraSceneFactory = EraScene Function();

/// 基础属性进度条显隐回调：返回 `false` 时，该条将在主场景、角色档案与侧边栏同步隐藏。
typedef BaseVisibilityPredicate = bool Function(
  EraContext ctx,
  Character actor,
  String baseKey,
);

/// 终端控制台滚动与阅读节奏策略（可按游戏在 `GameUiConfig.scrollPolicy` 中自由切换）。
enum ConsoleScrollPolicy {
  /// 默认推荐：清屏/切场景自动回到顶部；执行行动或选择菜单后自动将新输出开头对齐至视口顶部，零回滑。
  smartAnchor,

  /// 行动结果停留模式：执行指令产生叙事输出后自动插入一次「按任意键继续」停留，确认后再刷新主场景，且切场景自动回顶。
  pauseBeforeHub,

  /// 经典终端底部跟随模式：每次输出均滚动至最新底端。
  alwaysBottom,
}

/// 游戏级 UI 与自由度配置（挂载于 `EngineRegistry.uiConfig`）。
///
/// 通过该配置，每款游戏无需改动引擎内核即可自由定制：
/// - 货币展示开关、名称与前缀/后缀格式（如 `$480`、`¥480`、`480 信用点`）；
/// - 内置子系统入口开关（移动 / 商店 / 背包 / 角色档案 / 存档）；
/// - 各属性进度条的配色映射与动态显隐条件（统一作用于主场景、档案页与侧边栏）；
/// - 整页接管标题场景 / 主场景，或在默认主场景中挂载局部扩展插槽。
///
/// ```dart
/// reg.uiConfig = GameUiConfig(
///   currencyLabel: '信用点',
///   currencySymbol: '',
///   currencySuffix: ' Cr',
///   enableShop: false,
///   baseColors: const {
///     '氧气': EngineColor.sky,
///     '辐射': EngineColor.crimson,
///   },
///   baseVisibleWhen: (ctx, actor, key) =>
///       key != '腐化度' || ctx.flag<bool>('awakened') == true,
/// );
/// ```
class GameUiConfig {
  /// 是否在顶栏、主场景与侧边栏展示货币信息（纯推理/无经济系统游戏可设为 `false`）。
  final bool showCurrency;

  /// 货币显示名称（默认 `'资金'`）。
  final String currencyLabel;

  /// 货币前缀符号（默认 `'$'`；若只使用后缀单位可设为空字符串 `''`）。
  final String currencySymbol;

  /// 货币后缀单位（默认 `''`；例如 `' 信用点'` 或 `' 元'`）。
  final String currencySuffix;

  /// 是否在默认子系统导航中启用「移动地点」（`[901]`）。
  final bool enableTravel;

  /// 是否在默认子系统导航中启用「商店」（`[902]`，仅当当前地点存在商店时显示）。
  final bool enableShop;

  /// 是否启用「背包与装备」（`[903]` 及侧边栏「背包」分页）。
  final bool enableInventory;

  /// 是否启用「角色档案」（`[904]`）。
  final bool enableCharacterSheet;

  /// 是否在默认子系统导航中启用「存档管理」（`[905]`）。
  final bool enableSave;

  /// 各基础属性进度条的语义颜色映射（key 为角色 `bases` 键名）。
  final Map<String, EngineColor> baseColors;

  /// 未在 [baseColors] 中指定颜色时的默认进度条颜色。
  final EngineColor defaultBaseColor;

  /// 控制某个角色的指定基础属性条当前是否可见；为 `null` 时默认全部可见。
  final BaseVisibilityPredicate? baseVisibleWhen;

  /// 自定义标题场景工厂；为 `null` 时使用内置 `TitleScene`。
  final EraSceneFactory? titleSceneFactory;

  /// 自定义主场景工厂；为 `null` 时使用内置 `MainHubScene`。
  /// 接管后可在自定义 `EraScene.build(ctx)` 中自由组合 `BaseMeter`、`CharacterBars`、
  /// `CommandButtonGroup`、`SystemNavBar` 等基础积木。
  final EraSceneFactory? mainSceneFactory;

  /// 默认主场景扩展插槽：位于地点分割线与描述之后、状态条之前。
  final EraNodeBuilder? hubHeaderBuilder;

  /// 默认主场景扩展插槽：若提供，将完全替换默认状态条区域（返回 `EmptyNode()` 可全部隐藏）。
  final EraNodeBuilder? hubStatusBuilder;

  /// 默认主场景扩展插槽：位于主场景底部（子系统导航之后）。
  final EraNodeBuilder? hubFooterBuilder;

  /// 终端视口滚动与阅读节奏策略（默认 [ConsoleScrollPolicy.smartAnchor]）。
  final ConsoleScrollPolicy scrollPolicy;

  /// 是否启用剧情对话回看日志入口（顶栏/移动端底栏「回看」按钮与快捷键 `L`）。
  final bool enableLog;

  /// 剧情回看日志最大保留条数（环形裁剪，随存档持久化；设为 `0` 表示关闭记录，默认 `300`）。
  final int maxLogEntries;

  /// 是否在右侧状态栏展示今日节日与即将到来的日程倒计时（仅当游戏配置了节日/日程时显示）。
  final bool showCalendarDetails;

  const GameUiConfig({
    this.showCurrency = true,
    this.currencyLabel = '资金',
    this.currencySymbol = r'$',
    this.currencySuffix = '',
    this.enableTravel = true,
    this.enableShop = true,
    this.enableInventory = true,
    this.enableCharacterSheet = true,
    this.enableSave = true,
    this.baseColors = const <String, EngineColor>{},
    this.defaultBaseColor = EngineColor.emerald,
    this.baseVisibleWhen,
    this.titleSceneFactory,
    this.mainSceneFactory,
    this.hubHeaderBuilder,
    this.hubStatusBuilder,
    this.hubFooterBuilder,
    this.scrollPolicy = ConsoleScrollPolicy.smartAnchor,
    this.enableLog = true,
    this.maxLogEntries = 300,
    this.showCalendarDetails = true,
  });

  /// 按游戏配置格式化金额文本（例如 `$480`、`480 信用点`）。
  String formatMoney(int amount) => '$currencySymbol$amount$currencySuffix';

  /// 带货币标签的格式化文本（例如 `资金 $480`）。
  String formatMoneyWithLabel(int amount) =>
      '$currencyLabel ${formatMoney(amount)}';

  /// 判断指定角色的基础属性条在当前上下文下是否应当展示。
  bool isBaseVisible(EraContext ctx, Character actor, String baseKey) {
    return baseVisibleWhen?.call(ctx, actor, baseKey) ?? true;
  }

  /// 解析指定基础属性条的颜色。
  EngineColor colorForBase(String baseKey, {EngineColor? fallback}) {
    return baseColors[baseKey] ?? fallback ?? defaultBaseColor;
  }

  /// 返回修改部分字段后的新配置实例。
  GameUiConfig copyWith({
    bool? showCurrency,
    String? currencyLabel,
    String? currencySymbol,
    String? currencySuffix,
    bool? enableTravel,
    bool? enableShop,
    bool? enableInventory,
    bool? enableCharacterSheet,
    bool? enableSave,
    Map<String, EngineColor>? baseColors,
    EngineColor? defaultBaseColor,
    BaseVisibilityPredicate? baseVisibleWhen,
    EraSceneFactory? titleSceneFactory,
    EraSceneFactory? mainSceneFactory,
    EraNodeBuilder? hubHeaderBuilder,
    EraNodeBuilder? hubStatusBuilder,
    EraNodeBuilder? hubFooterBuilder,
    ConsoleScrollPolicy? scrollPolicy,
    bool? enableLog,
    int? maxLogEntries,
    bool? showCalendarDetails,
  }) {
    return GameUiConfig(
      showCurrency: showCurrency ?? this.showCurrency,
      currencyLabel: currencyLabel ?? this.currencyLabel,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      currencySuffix: currencySuffix ?? this.currencySuffix,
      enableTravel: enableTravel ?? this.enableTravel,
      enableShop: enableShop ?? this.enableShop,
      enableInventory: enableInventory ?? this.enableInventory,
      enableCharacterSheet: enableCharacterSheet ?? this.enableCharacterSheet,
      enableSave: enableSave ?? this.enableSave,
      baseColors: baseColors ?? this.baseColors,
      defaultBaseColor: defaultBaseColor ?? this.defaultBaseColor,
      baseVisibleWhen: baseVisibleWhen ?? this.baseVisibleWhen,
      titleSceneFactory: titleSceneFactory ?? this.titleSceneFactory,
      mainSceneFactory: mainSceneFactory ?? this.mainSceneFactory,
      hubHeaderBuilder: hubHeaderBuilder ?? this.hubHeaderBuilder,
      hubStatusBuilder: hubStatusBuilder ?? this.hubStatusBuilder,
      hubFooterBuilder: hubFooterBuilder ?? this.hubFooterBuilder,
      scrollPolicy: scrollPolicy ?? this.scrollPolicy,
      enableLog: enableLog ?? this.enableLog,
      maxLogEntries: maxLogEntries ?? this.maxLogEntries,
      showCalendarDetails: showCalendarDetails ?? this.showCalendarDetails,
    );
  }
}
