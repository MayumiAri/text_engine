import 'dart:async';
import 'dart:math';

import 'check_system.dart';
import 'event_system.dart';
import 'game_command.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'module.dart';
import 'observable.dart';
import 'registry.dart';
import 'rule_engine.dart';
import 'save_system.dart';
import 'scene.dart';
import 'script_runner.dart';
import 'text_buffer.dart';
import 'text_span.dart';

/// 输入等待模式（区分常规选项输入与「按任意键/点击继续」）
enum InputWaitMode {
  none,
  choice,
  anyKey,
}

/// 内部会话中断异常（用于安全重启或读档时优雅终止旧主循环，杜绝双循环并发冲突）
class _SessionCancelledException implements Exception {
  const _SessionCancelledException();
}

/// ERA 可扩展文字游戏主引擎（纯 Dart 核心，无 Flutter UI 依赖）。
/// 统一编排场景状态机、异步输入调度、规则引擎、事件总线、属性检定、商店背包与存档系统。
class EraEngine with EngineObservable implements SceneHost {
  @override
  final TextBuffer buffer;
  @override
  final GameState state;
  @override
  final EngineRegistry registry;
  final SceneManager scenes;
  final EngineEventBus eventBus;
  final EventDispatcher eventDispatcher;
  @override
  final CheckSystem checks;
  final RuleEngine rules;
  final ScriptRunner scriptRunner;
  @override
  final SaveManager saveManager;
  @override
  late final InventoryService inventoryService;
  @override
  late final ShopService shopService;

  final List<GameModule> _modules = <GameModule>[];

  /// 外部 UI 可注册回调，当场景触发「打开存档管理器」时拉起弹窗
  VoidCallback? onRequestOpenSaveDialog;

  Completer<dynamic>? _inputCompleter;
  InputWaitMode _waitMode = InputWaitMode.none;
  String _inputPrompt = '输入指令编号或点击上方按钮...';
  int _sessionGeneration = 0;
  bool _isRunning = false;

  InputWaitMode get waitMode => _waitMode;
  bool get isWaitingInput => _inputCompleter != null && !_inputCompleter!.isCompleted;
  bool get isWaitingAnyKey => isWaitingInput && _waitMode == InputWaitMode.anyKey;
  String get inputPrompt => _inputPrompt;
  bool get isRunning => _isRunning;
  GameScene? get currentScene => scenes.current;

  EraEngine({
    TextBuffer? buffer,
    GameState? state,
    EngineRegistry? registry,
    SaveStorage? saveStorage,
    Random? rng,
  }) : buffer = buffer ?? TextBuffer(),
       state = state ?? GameState(),
       registry = registry ?? EngineRegistry(),
       scenes = SceneManager(),
       eventBus = EngineEventBus(),
       rules = const RuleEngine(),
       checks = CheckSystem(rng: rng),
       eventDispatcher = EventDispatcher(rules: const RuleEngine(), rng: rng),
       scriptRunner = const ScriptRunner(RuleEngine()),
       saveManager = SaveManager(storage: saveStorage) {
    inventoryService = InventoryService(
      itemRegistryProvider: () => this.registry.items,
      rules: rules,
    );
    shopService = ShopService(
      itemRegistryProvider: () => this.registry.items,
      rules: rules,
    );
    checks.equipmentBonusProvider = inventoryService.getEquipmentBonus;
  }

  /// 注册 Dart 代码插件模组（可在其中加载 JSON 数据包、注册自定义指令与事件钩子）
  void registerModule(GameModule module) {
    _modules.add(module);
    module.onRegister(this);
    registry.recordModuleSummary('${module.name} v${module.version}');
    notifyListeners();
  }

  /// 直接从 JSON 字符串加载数据驱动游戏包
  void loadJsonPack(String jsonString) {
    GamePackLoader.loadFromJsonString(jsonString, this);
    notifyListeners();
  }

  /// 便捷注册单个指令
  void registerCommand(GameCommand cmd) {
    registry.registerCommand(cmd);
    notifyListeners();
  }

  /// 获取当前场景的底部快捷指令列表（供现代控制台 UI 展示）
  List<QuickActionItem> getCurrentQuickActions() {
    final scene = scenes.current;
    if (scene == null) return const <QuickActionItem>[];
    return scene.getQuickActions(this);
  }

  /// 启动引擎并进入标题场景（若已在运行则安全重置旧会话，不会叠加死循环）
  Future<void> start({bool skipTitle = false}) async {
    _cancelPendingInput();
    final gen = ++_sessionGeneration;

    if (skipTitle) {
      await _initializeNewGameState();
      await scenes.resetTo(MainHubScene(), this);
      await _emitLifecycle(EngineLifecycleEvent.onGameStart);
    } else {
      await scenes.resetTo(TitleScene(), this);
    }

    _runLoop(gen);
  }

  /// 开始一局全新游戏并进入主场景
  @override
  Future<void> startNewGame() async {
    _cancelPendingInput();
    final gen = ++_sessionGeneration;
    buffer.clear();
    await _initializeNewGameState();

    buffer.printHeader(
      registry.meta.title,
      subtitle: '新旅程启程',
      color: EngineColor.accent,
    );
    await scenes.resetTo(MainHubScene(), this);
    await _emitLifecycle(EngineLifecycleEvent.onGameStart);
    await saveManager.autoSave(
      state: state,
      locationName: resolveLocationName(state.currentLocationId),
    );
    _runLoop(gen);
  }

  /// 从指定槽位读档并安全切换到主场景
  @override
  Future<bool> loadFromSlot(String slotId) async {
    final record = await saveManager.loadSlot(slotId);
    if (record == null) return false;
    await loadFromRecord(record);
    return true;
  }

  /// 从已解析的存档记录恢复完整运行态
  Future<void> loadFromRecord(SaveRecord record) async {
    _cancelPendingInput();
    final gen = ++_sessionGeneration;
    state.loadFromJson(record.stateJson);
    buffer.clear();
    buffer.printCallout(
      '已成功读取存档：${record.meta.title}',
      title: '读档完成',
      tone: CalloutTone.success,
    );
    await scenes.resetTo(MainHubScene(), this);
    await _emitLifecycle(EngineLifecycleEvent.onGameLoaded);
    _runLoop(gen);
  }

  Future<void> _initializeNewGameState() async {
    state.clearAll();
    if (registry.initialStateSeed != null) {
      state.loadFromJson(registry.initialStateSeed!);
    }
    // 将注册中心中尚未注入的角色模板复制为新局实例
    registry.characterTemplates.forEach((id, template) {
      state.characters.putIfAbsent(id, () => template.clone());
    });

    for (final mod in _modules) {
      mod.onInitNewGame(state);
    }

    if (state.targetId == null && state.companions.isNotEmpty) {
      state.targetId = state.companions.first.id;
    }
    state.touch();
  }

  Future<void> _runLoop(int generation) async {
    _isRunning = true;
    notifyListeners();

    try {
      while (_sessionGeneration == generation && !scenes.isEmpty) {
        final activeScene = scenes.current!;
        activeScene.render(this);
        notifyListeners();

        final input = await waitInput(prompt: '输入指令编号或点击按钮...');
        if (_sessionGeneration != generation) break;

        await activeScene.handleInput(this, input);
      }
    } on _SessionCancelledException {
      // 会话被重启或读档安全终止，无需报错
    } finally {
      if (_sessionGeneration == generation) {
        _isRunning = false;
        notifyListeners();
      }
    }
  }

  void _cancelPendingInput() {
    if (_inputCompleter != null && !_inputCompleter!.isCompleted) {
      _inputCompleter!.completeError(const _SessionCancelledException());
    }
    _inputCompleter = null;
    _waitMode = InputWaitMode.none;
  }

  /// 执行一条指令（完整走 beforeCommand -> execute -> afterCommand -> 自动存档流程）
  @override
  Future<void> executeCommand(GameCommand command) async {
    buffer.clear();
    buffer.printHeader(
      '执行行动 · ${command.name}',
      subtitle: command.category,
      color: EngineColor.accent,
    );

    await _emitLifecycle(
      EngineLifecycleEvent.onBeforeCommand,
      metadata: <String, dynamic>{'commandId': command.id, 'commandName': command.name},
    );

    final ctx = CommandContext(
      state: state,
      buffer: buffer,
      checks: checks,
      rules: rules,
      inventory: inventoryService,
      shops: shopService,
      host: this,
    );

    await command.execute(ctx);
    state.incrementTurn();

    await _emitLifecycle(
      EngineLifecycleEvent.onAfterCommand,
      metadata: <String, dynamic>{'commandId': command.id, 'commandName': command.name},
    );

    await saveManager.autoSave(
      state: state,
      locationName: resolveLocationName(state.currentLocationId),
    );

    buffer.lineBreak();
    notifyListeners();
  }

  /// UI 侧边栏快捷使用背包物品（无需离开主场景）
  Future<ActionFeedback> useItemFromUi(String itemId) async {
    final feedback = await inventoryService.useItem(itemId, this);
    buffer.printCallout(
      feedback.message,
      tone: feedback.ok ? CalloutTone.success : CalloutTone.warning,
    );
    if (feedback.ok) {
      await _emitLifecycle(
        EngineLifecycleEvent.onItemUsed,
        metadata: <String, dynamic>{'itemId': itemId},
      );
    }
    notifyListeners();
    return feedback;
  }

  /// UI 侧边栏快捷切换当前互动目标角色
  void switchTarget(String characterId) {
    if (!state.characters.containsKey(characterId) || characterId == state.masterId) {
      return;
    }
    state.setTarget(characterId);
    final npc = state.characters[characterId]!;
    buffer.printL('当前互动目标已切换为：${npc.name}', EngineColor.sky);
    notifyListeners();
  }

  /// 外部 UI 发送玩家输入（按钮点击 / 命令行回车 / 任意键继续）
  void sendInput(dynamic value) {
    if (_inputCompleter != null && !_inputCompleter!.isCompleted) {
      final completer = _inputCompleter!;
      _inputCompleter = null;
      _waitMode = InputWaitMode.none;
      completer.complete(value);
      notifyListeners();
    }
  }

  @override
  Future<dynamic> waitInput({String? prompt}) {
    _cancelPendingInput();
    _inputCompleter = Completer<dynamic>();
    _waitMode = InputWaitMode.choice;
    _inputPrompt = prompt ?? '输入指令编号或点击上方按钮...';
    notifyListeners();
    return _inputCompleter!.future;
  }

  @override
  Future<void> waitAnyKey({String prompt = '点击控制台或按回车继续...'}) async {
    buffer.printButtonL('▸ $prompt', '__continue__', color: EngineColor.muted);
    _cancelPendingInput();
    _inputCompleter = Completer<dynamic>();
    _waitMode = InputWaitMode.anyKey;
    _inputPrompt = prompt;
    notifyListeners();
    await _inputCompleter!.future;
  }

  @override
  Future<void> pushScene(GameScene scene) async {
    await scenes.push(scene, this);
    notifyListeners();
  }

  @override
  Future<void> popScene() async {
    await scenes.pop(this);
    notifyListeners();
  }

  @override
  Future<void> replaceScene(GameScene scene) async {
    await scenes.replace(scene, this);
    notifyListeners();
  }

  @override
  void openSaveDialogFromScene() {
    if (onRequestOpenSaveDialog != null) {
      onRequestOpenSaveDialog!();
    } else {
      buffer.printL('提示：请点击右上角「存档管理」按钮进行存档、读档或 JSON 导入导出。', EngineColor.amber);
    }
  }

  @override
  String resolveLocationName(String locationId) {
    return registry.getLocation(locationId)?.name ?? locationId;
  }

  @override
  String resolveItemName(String itemId) {
    return registry.getItem(itemId)?.name ?? itemId;
  }

  @override
  Future<void> onAdvanceTime(int slots) async {
    final dayChanged = state.advanceTime(slots);
    await _emitLifecycle(
      EngineLifecycleEvent.onTimeAdvanced,
      metadata: <String, dynamic>{'slots': slots, 'day': state.day, 'timeSlot': state.timeSlot},
    );
    if (dayChanged) {
      await _emitLifecycle(
        EngineLifecycleEvent.onDayChanged,
        metadata: <String, dynamic>{'day': state.day},
      );
    }
  }

  @override
  Future<void> onChangeLocation(String locationId) async {
    final prev = state.currentLocationId;
    if (prev == locationId) return;
    state.setLocation(locationId);
    await _emitLifecycle(
      EngineLifecycleEvent.onLocationChanged,
      metadata: <String, dynamic>{'from': prev, 'to': locationId},
    );
  }

  @override
  Future<void> runScriptById(String scriptId) async {
    final script = registry.getScript(scriptId);
    if (script == null) {
      buffer.printL('未找到指定剧情剧本：$scriptId', EngineColor.crimson);
      return;
    }
    await scriptRunner.run(script, this);
  }

  Future<void> _emitLifecycle(
    EngineLifecycleEvent type, {
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) async {
    await eventBus.emit(
      LifecycleEventPayload(type: type, host: this, metadata: metadata),
    );
    await eventDispatcher.dispatch(
      trigger: type,
      registeredEvents: registry.events,
      host: this,
      metadata: metadata,
    );
  }

  void dispose() {
    _cancelPendingInput();
    buffer.disposeObservable();
    state.disposeObservable();
    disposeObservable();
  }
}
