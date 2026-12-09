import 'dart:async';
import 'dart:math';

import 'check_system.dart';
import 'era_command.dart';
import 'era_node.dart';
import 'event_system.dart';
import 'game_state.dart';
import 'item_system.dart';
import 'node_runner.dart';
import 'observable.dart';
import 'registry.dart';
import 'save_system.dart';
import 'scene.dart';
import 'text_buffer.dart';
import 'text_span.dart';

/// 输入等待模式（区分常规选项输入与「点击/按回车继续」）
enum InputWaitMode {
  none,
  choice,
  anyKey,
}

/// 内部会话中断异常：重启或读档时安全终止旧主循环，杜绝并发双循环
class _SessionCancelledException implements Exception {
  const _SessionCancelledException();
}

/// 声明式游戏模组基类（强类型注入 EraEngine，拥有完整 IDE 自动补全）
abstract class EraModule {
  String get id;
  String get name;
  String get version => '1.0.0';
  String get description => '';

  void onRegister(EraEngine engine);

  void onInitNewGame(GameState state) {}
}

/// 模组工厂函数签名：每次启动游戏或触发 Flutter 热重载时生成全新模组实例，确保新代码即刻生效。
typedef EraModuleFactory = EraModule Function();

/// ERA 纯 Dart 声明式文字游戏主引擎。
/// 同时作为 EraContext、NodeExecutionHost 与 BuiltInSceneServices，支持无损保留进度的热重载。
class EraEngine extends EraContext
    with EngineObservable
    implements NodeExecutionHost, BuiltInSceneServices {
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
  final EraNodeRunner runner;
  @override
  final SaveManager saveManager;
  @override
  late final InventoryService inventoryService;
  @override
  late final ShopService shopService;

  final List<EraModuleFactory> _moduleFactories = <EraModuleFactory>[];
  final List<EraModule> _activeModules = <EraModule>[];

  /// 外部 UI 注册的打开存档弹窗回调
  VoidCallback? onRequestOpenSaveDialog;

  SceneRenderSnapshot _activeSnapshot = const SceneRenderSnapshot();
  Completer<dynamic>? _inputCompleter;
  InputWaitMode _waitMode = InputWaitMode.none;
  bool _isWaitingSceneInput = false;
  String _inputPrompt = '输入指令编号或点击上方按钮...';
  int _sessionGeneration = 0;
  bool _isRunning = false;

  InputWaitMode get waitMode => _waitMode;
  bool get isWaitingInput => _inputCompleter != null && !_inputCompleter!.isCompleted;
  bool get isWaitingAnyKey => isWaitingInput && _waitMode == InputWaitMode.anyKey;
  String get inputPrompt => _inputPrompt;
  bool get isRunning => _isRunning;
  EraScene? get currentScene => scenes.current;

  @override
  EraContext get context => this;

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
       checks = CheckSystem(rng: rng),
       runner = const EraNodeRunner(),
       eventDispatcher = EventDispatcher(rng: rng),
       saveManager = SaveManager(storage: saveStorage) {
    inventoryService = InventoryService(
      itemRegistryProvider: () => this.registry.items,
    );
    shopService = ShopService(
      itemRegistryProvider: () => this.registry.items,
    );
    checks.equipmentBonusProvider = inventoryService.getEquipmentBonus;
  }

  // ===========================================================================
  // EraContext 便捷读取实现
  // ===========================================================================

  @override
  String get locationName => locationNameOf(state.currentLocationId);

  @override
  String get locationDescription =>
      registry.getLocation(state.currentLocationId)?.description ?? '';

  @override
  String itemName(String itemId) => registry.getItem(itemId)?.name ?? itemId;

  @override
  String locationNameOf(String locationId) =>
      registry.getLocation(locationId)?.name ?? locationId;

  @override
  int equipmentBonus(String abilityKey, {String? actor}) {
    final c = switch (actor) {
      null || 'master' => state.master,
      'target' => state.target,
      _ => state.characters[actor],
    };
    if (c == null) return 0;
    return inventoryService.getEquipmentBonus(c, abilityKey);
  }

  // ===========================================================================
  // 模组与内容注册（支持热重载无损重建）
  // ===========================================================================

  /// 通过工厂函数注册模组（推荐：支持 Flutter Hot Reload 时重新构造并刷新全部定义）
  void registerModuleFactory(EraModuleFactory factory) {
    _moduleFactories.add(factory);
    final module = factory();
    _activeModules.add(module);
    module.onRegister(this);
    registry.recordModuleSummary('${module.name} v${module.version}');
    notifyListeners();
  }

  /// 直接注册模组实例（内部自动包装为工厂，兼容热重载重新调用 onRegister）
  void registerModule(EraModule module) {
    registerModuleFactory(() => module);
  }

  void registerCommand(EraCommand command) {
    registry.registerCommand(command);
    notifyListeners();
  }

  void registerStory(EraStory story) {
    registry.registerStory(story);
    notifyListeners();
  }

  void registerEvent(EraEvent event) {
    registry.registerEvent(event);
    notifyListeners();
  }

  /// 开发期无损热重载（由 Flutter `State.reassemble()` 自动调用）：
  /// 1. 完整保留当前 `state` 与 `scenes` 栈；
  /// 2. 清空并重新注册全部模组定义（地点/角色模板/物品/商店/指令/事件/剧情/钩子），不重复叠加监听；
  /// 3. 若当前正处于场景等待输入状态，立即重绘当前场景并刷新按钮路由表，不中断等待输入。
  void hotReload() {
    if (_moduleFactories.isNotEmpty) {
      registry.clear();
      eventBus.clear();
      _activeModules.clear();

      for (final factory in _moduleFactories) {
        final module = factory();
        _activeModules.add(module);
        module.onRegister(this);
        registry.recordModuleSummary('${module.name} v${module.version}');
      }
    }

    // 仅在场景顶层等待输入时重绘当前场景，避免打断正在进行的多步剧情 Menu 或 Pause
    final activeScene = scenes.current;
    if (_isWaitingSceneInput && activeScene != null) {
      buffer.clear();
      _activeSnapshot = runner.renderScene(activeScene, this);
    }

    state.touch();
    notifyListeners();
  }

  /// 获取当前场景的底部快捷栏按钮（直接由最近一次 EraScene 渲染自动收集）
  List<QuickActionItem> getCurrentQuickActions() => _activeSnapshot.quickActions;

  // ===========================================================================
  // 会话生命周期（安全隔离重启与读档）
  // ===========================================================================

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

  /// 直接从指定存档槽位启动（供游戏库主页「继续自动存档」一键直达；若槽位不存在则回退标题页）
  Future<void> startFromSlot(String slotId) async {
    final loaded = await loadFromSlot(slotId);
    if (!loaded) {
      await start(skipTitle: false);
    }
  }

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
    await saveManager.autoSave(state: state, locationName: locationName);
    _runLoop(gen);
  }

  @override
  Future<bool> loadFromSlot(String slotId) async {
    final record = await saveManager.loadSlot(slotId);
    if (record == null) return false;
    await loadFromRecord(record);
    return true;
  }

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
    registry.initialState.applyTo(state);
    registry.characterTemplates.forEach((id, template) {
      state.characters.putIfAbsent(id, () => template.clone());
    });

    for (final mod in _activeModules) {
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
        _activeSnapshot = runner.renderScene(activeScene, this);
        notifyListeners();

        _isWaitingSceneInput = true;
        final dynamic input;
        try {
          input = await waitInput(prompt: '输入指令编号或点击按钮...');
        } finally {
          _isWaitingSceneInput = false;
        }
        if (_sessionGeneration != generation) break;

        final matched = _activeSnapshot.matchInput(input);
        if (matched == null) {
          buffer.printL('未识别的输入「$input」，请输入有效编号或点击按钮。', EngineColor.muted);
          continue;
        }
        if (!matched.button.enabled) {
          buffer.printL('当前条件下无法执行「${matched.button.label}」。', EngineColor.crimson);
          continue;
        }

        final resultNode = await matched.button.onPressed(this);
        if (_sessionGeneration != generation) break;

        if (resultNode != null && resultNode is! EmptyNode) {
          await runner.runNode(resultNode, this);
        }
      }
    } on _SessionCancelledException {
      // 会话被安全终止（重启或读档），静默退出旧循环
    } finally {
      if (_sessionGeneration == generation) {
        _isRunning = false;
        _isWaitingSceneInput = false;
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
    _isWaitingSceneInput = false;
  }

  // ===========================================================================
  // 指令、节点与 UI 交互入口
  // ===========================================================================

  Future<void> runNode(EraNode node) => runner.runNode(node, this);

  @override
  Future<void> executeCommandById(int commandId) async {
    final command = registry.getCommand(commandId);
    if (command == null) {
      buffer.printL('未找到编号为 $commandId 的指令。', EngineColor.crimson);
      return;
    }
    if (!command.isAvailable(this)) {
      buffer.printL('当前条件下无法执行「${command.name}」。', EngineColor.crimson);
      return;
    }
    await executeCommand(command);
  }

  Future<void> executeCommand(EraCommand command) async {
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

    await runner.runNode(command.body(this), this);
    state.incrementTurn();

    await _emitLifecycle(
      EngineLifecycleEvent.onAfterCommand,
      metadata: <String, dynamic>{'commandId': command.id, 'commandName': command.name},
    );

    await saveManager.autoSave(state: state, locationName: locationName);
    buffer.lineBreak();
    notifyListeners();
  }

  @override
  Future<ActionFeedback> useItemFromScene(String itemId) async {
    final feedback = await inventoryService.useItem(itemId, this, runNode);
    if (feedback.ok) {
      await _emitLifecycle(
        EngineLifecycleEvent.onItemUsed,
        metadata: <String, dynamic>{'itemId': itemId},
      );
    }
    notifyListeners();
    return feedback;
  }

  /// 供侧边栏直接点击使用随身背包物品
  Future<ActionFeedback> useItemFromUi(String itemId) async {
    final feedback = await useItemFromScene(itemId);
    buffer.printCallout(
      feedback.message,
      tone: feedback.ok ? CalloutTone.success : CalloutTone.warning,
    );
    notifyListeners();
    return feedback;
  }

  /// 供侧边栏快捷切换当前互动目标
  void switchTarget(String characterId) {
    if (!state.characters.containsKey(characterId) || characterId == state.masterId) {
      return;
    }
    state.setTarget(characterId);
    final npc = state.characters[characterId]!;
    buffer.printL('当前互动目标已切换为：${npc.name}', EngineColor.sky);
    notifyListeners();
  }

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
  EraStory? getStory(String storyId) => registry.getStory(storyId);

  @override
  Future<void> pushScene(EraScene scene) async {
    await scenes.push(scene, this);
    notifyListeners();
  }

  @override
  Future<void> popScene({bool clearScreen = true}) async {
    if (clearScreen) buffer.clear();
    await scenes.pop(this);
    notifyListeners();
  }

  @override
  Future<void> replaceScene(EraScene scene) async {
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

  Future<void> _emitLifecycle(
    EngineLifecycleEvent type, {
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) async {
    await eventBus.emit(
      type: type,
      ctx: this,
      runNode: runNode,
      metadata: metadata,
    );
    await eventDispatcher.dispatch(
      trigger: type,
      registeredEvents: registry.events,
      ctx: this,
      runNode: runNode,
    );
  }

  void dispose() {
    _cancelPendingInput();
    buffer.disposeObservable();
    state.disposeObservable();
    disposeObservable();
  }
}
