import 'dart:async';
import 'dart:math';

import 'calendar_system.dart';
import 'check_system.dart';
import 'dialogue_log.dart';
import 'era_command.dart';
import 'era_node.dart';
import 'event_system.dart';
import 'game_state.dart';
import 'input_request.dart';
import 'item_system.dart';
import 'node_runner.dart';
import 'observable.dart';
import 'registry.dart';
import 'save_system.dart';
import 'scene.dart';
import 'text_buffer.dart';
import 'text_span.dart';
import 'ui_config.dart';

/// 输入等待模式（区分常规选项输入与「点击/按回车继续」）
enum InputWaitMode {
  none,
  choice,
  anyKey,
  value,
}

/// 热重放内存断点的行动类型
enum ActionCheckpointKind {
  command,
  story,
  event,
}

/// 行动执行前的轻量内存快照（用于热重载后无损回滚并重放最新代码）
class ActionCheckpoint {
  final ActionCheckpointKind kind;
  final String targetId;
  final String label;
  final Map<String, dynamic> preStateJson;
  final DateTime capturedAt;

  const ActionCheckpoint({
    required this.kind,
    required this.targetId,
    required this.label,
    required this.preStateJson,
    required this.capturedAt,
  });
}

/// 热重载本次执行的重绘模式
enum HotReloadMode {
  sceneRedrawn,
  replayedLastAction,
  definitionsOnly,
}

/// 单次热重载的结果报告（供桌面开发者调试条展示简洁实时反馈）
class HotReloadReport {
  final int sequence;
  final DateTime timestamp;
  final int syncedCharacters;
  final int addedCharacters;
  final bool locationFallbackApplied;
  final HotReloadMode mode;
  final String summary;

  const HotReloadReport({
    required this.sequence,
    required this.timestamp,
    required this.syncedCharacters,
    required this.addedCharacters,
    required this.locationFallbackApplied,
    required this.mode,
    required this.summary,
  });
}

/// 内部会话中断异常：重启、读档或断点重放时安全终止旧主循环，杜绝并发双循环
class _SessionCancelledException implements Exception {
  const _SessionCancelledException();
}

class _PresentedScene {
  final int generation;
  final int parentDepth;

  const _PresentedScene(this.generation, this.parentDepth);
}

class _PresentedSceneReturn implements Exception {
  final Object? result;

  const _PresentedSceneReturn(this.result);
}

class _TypedInput {
  final InputPrompt prompt;
  final bool Function(String raw) submit;
  final void Function() cancel;
  final Timer? timer;

  const _TypedInput(this.prompt, this.submit, this.cancel, this.timer);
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
/// 同时作为 EraContext、NodeExecutionHost 与 BuiltInSceneServices，支持全自动模板同步与断点热重放。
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

  /// 外部 UI 注册的打开剧情回看弹窗回调
  VoidCallback? onRequestOpenLogDialog;

  SceneRenderSnapshot _activeSnapshot = const SceneRenderSnapshot();
  EraScene? _renderedScene;
  TextBufferSnapshot? _scenePrefix;
  final List<_PresentedScene> _presentedScenes = [];
  Completer<dynamic>? _inputCompleter;
  _TypedInput? _typedInput;
  ({Timer timer, Completer<void> completion})? _pendingDelay;
  InputWaitMode _waitMode = InputWaitMode.none;
  bool _isWaitingSceneInput = false;
  int? _commandGeneration;
  int? _replayGeneration;
  String _inputPrompt = '输入指令编号或点击上方按钮...';
  int _sessionGeneration = 0;
  bool _isRunning = false;

  int _hotReloadCount = 0;
  HotReloadReport? _lastHotReloadReport;
  ActionCheckpoint? _lastActionCheckpoint;
  bool _autoReplayOnHotReload = false;

  InputWaitMode get waitMode => _waitMode;
  bool get isWaitingInput =>
      _inputCompleter != null && !_inputCompleter!.isCompleted;
  bool get isWaitingAnyKey =>
      isWaitingInput && _waitMode == InputWaitMode.anyKey;
  bool get isWaitingSceneInput => isWaitingInput && _isWaitingSceneInput;
  String get inputPrompt => _inputPrompt;
  InputPrompt? get activeInput => _typedInput?.prompt;
  bool get isRunning => _isRunning;
  EraScene? get currentScene => scenes.current;
  _PresentedScene? get _currentPresentation {
    if (_presentedScenes.isEmpty) return null;
    final frame = _presentedScenes.last;
    return frame.generation == _sessionGeneration ? frame : null;
  }

  int get hotReloadCount => _hotReloadCount;
  HotReloadReport? get lastHotReloadReport => _lastHotReloadReport;
  ActionCheckpoint? get lastActionCheckpoint => _lastActionCheckpoint;
  bool get canReplayLastAction => _lastActionCheckpoint != null;
  bool get autoReplayOnHotReload => _autoReplayOnHotReload;

  set autoReplayOnHotReload(bool value) {
    if (_autoReplayOnHotReload == value) return;
    _autoReplayOnHotReload = value;
    notifyListeners();
  }

  @override
  EraContext get context => this;

  EraEngine({
    TextBuffer? buffer,
    GameState? state,
    EngineRegistry? registry,
    SaveStorage? saveStorage,
    Random? rng,
  })  : buffer = buffer ?? TextBuffer(),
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
  CalendarSnapshot get calendar => CalendarEngine.snapshot(
        config: registry.calendarConfig,
        totalDay: state.day,
        timeSlot: state.timeSlot,
        timeSlotName: state.timeSlotName,
        minuteOfDay: state.minuteOfDay,
        runtimeSchedules: state.schedules,
      );

  @override
  int? daysUntilDate({
    int? year,
    required int month,
    required int dayOfMonth,
  }) =>
      CalendarEngine.daysUntilDate(
        registry.calendarConfig,
        state.day,
        year: year,
        month: month,
        dayOfMonth: dayOfMonth,
      );

  @override
  String get locationName => locationNameOf(state.currentLocationId);

  @override
  String? characterLocation(String characterId) =>
      registry.getCharacterLocation(characterId)?.call(this) ??
      super.characterLocation(characterId);

  @override
  String get locationDescription =>
      registry.getLocation(state.currentLocationId)?.description ?? '';

  @override
  String itemName(String itemId) => registry.getItem(itemId)?.name ?? itemId;

  @override
  String locationNameOf(String locationId) =>
      registry.getLocation(locationId)?.name ?? locationId;

  @override
  String formatMoney([int? amount]) =>
      registry.uiConfig.formatMoney(amount ?? money);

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
  // 模组与内容注册（支持无损热重载 + 模板到运行态智能同步）
  // ===========================================================================

  /// 通过工厂函数注册模组（推荐：支持 Flutter Hot Reload 时重新构造并刷新全部定义）
  void registerModuleFactory(EraModuleFactory factory) {
    _moduleFactories.add(factory);
    final module = factory();
    _activeModules.add(module);
    module.onRegister(this);
    state.dialogueLog.setMaxEntries(registry.uiConfig.maxLogEntries);
    registry.recordModuleSummary('${module.name} v${module.version}');
    notifyListeners();
  }

  /// 更新主模组工厂（供 GameSessionPage 在热重载时刷新最新 GameEntry 的构造器）
  void updatePrimaryModuleFactory(EraModuleFactory factory) {
    if (_moduleFactories.isEmpty) {
      registerModuleFactory(factory);
    } else {
      _moduleFactories[0] = factory;
    }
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

  /// 根据 `GameUiConfig.titleSceneFactory` 构造标题场景（未自定义时使用内置 [TitleScene]）。
  EraScene createTitleScene() =>
      registry.uiConfig.titleSceneFactory?.call() ?? TitleScene();

  /// 根据 `GameUiConfig.mainSceneFactory` 构造主场景（未自定义时使用内置 [MainHubScene]）。
  EraScene createMainScene() =>
      registry.uiConfig.mainSceneFactory?.call() ?? MainHubScene();

  /// 开发期全自动热同步与重绘（由 GameSessionPage 在帧后安全触发或用户按 F5 手动调用）：
  /// 1. 清空注册表与事件总线，使用最新模组工厂重新 `onRegister`（绝不重复叠加监听）；
  /// 2. 智能同步最新角色名称/称谓/上限/新增同伴、时段名称与有效地点至运行中 `GameState`；
  /// 3. 若正停在剧情/指令中途菜单或开启「自动重放」，自动回滚至行动前断点并用最新代码重跑；
  ///    否则安全重绘当前活跃场景（若热重载切换了自定义主/标题场景工厂，一并刷新场景实例）。
  HotReloadReport hotReload({bool? autoReplay}) {
    final prevScene = scenes.current;
    final wasOnTitle = prevScene?.id == 'title' || prevScene is TitleScene;
    final wasOnRootMain = scenes.depth == 1 && !wasOnTitle;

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
      state.dialogueLog.setMaxEntries(registry.uiConfig.maxLogEntries);
    }

    final sync = _syncLiveStateFromTemplates();
    final shouldAutoReplay = autoReplay ?? _autoReplayOnHotReload;
    final isMidActionInput = isWaitingInput &&
        (!_isWaitingSceneInput || _currentPresentation != null);
    final canReplayNow = _lastActionCheckpoint != null &&
        state.characters.isNotEmpty &&
        !wasOnTitle;

    late final HotReloadMode mode;
    if (canReplayNow && (isMidActionInput || shouldAutoReplay)) {
      mode = HotReloadMode.replayedLastAction;
      unawaited(replayLastAction());
    } else if (_isWaitingSceneInput && scenes.current != null) {
      mode = HotReloadMode.sceneRedrawn;
      if (wasOnRootMain) {
        final nextMain = createMainScene();
        if (nextMain.runtimeType != scenes.current.runtimeType) {
          scenes.replaceTopSync(nextMain);
        }
      } else if (wasOnTitle) {
        final nextTitle = createTitleScene();
        if (nextTitle.runtimeType != scenes.current.runtimeType) {
          scenes.replaceTopSync(nextTitle);
        }
      }
      if (!identical(prevScene, scenes.current)) buffer.clear();
      _renderActiveScene(scenes.current!, refresh: true);
    } else {
      mode = HotReloadMode.definitionsOnly;
    }

    _hotReloadCount++;
    final parts = <String>[
      if (sync.syncedCharacters > 0) '同步 ${sync.syncedCharacters} 位角色',
      if (sync.addedCharacters > 0) '新增 ${sync.addedCharacters} 位角色',
      if (sync.locationFallbackApplied) '已修正失效地点',
      switch (mode) {
        HotReloadMode.replayedLastAction =>
          '重放「${_lastActionCheckpoint!.label}」',
        HotReloadMode.sceneRedrawn => '已重绘当前场景',
        HotReloadMode.definitionsOnly => '已刷新全部定义',
      },
    ];

    final report = HotReloadReport(
      sequence: _hotReloadCount,
      timestamp: DateTime.now(),
      syncedCharacters: sync.syncedCharacters,
      addedCharacters: sync.addedCharacters,
      locationFallbackApplied: sync.locationFallbackApplied,
      mode: mode,
      summary: parts.join(' · '),
    );
    _lastHotReloadReport = report;

    state.touch();
    notifyListeners();
    return report;
  }

  /// 将最新注册的角色/时段/地点模板智能同步至运行中的 `GameState`，保留玩家进度不丢失。
  _TemplateSyncStats _syncLiveStateFromTemplates() {
    if (state.characters.isEmpty) {
      return const _TemplateSyncStats();
    }

    int syncedCharacters = 0;
    int addedCharacters = 0;
    bool locationFallbackApplied = false;

    if (registry.initialState.timeSlotNames.isNotEmpty) {
      state.timeSlotNames =
          List<String>.from(registry.initialState.timeSlotNames);
    }

    final templates = registry.characterTemplates;
    for (final entry in templates.entries) {
      final id = entry.key;
      final tpl = entry.value;
      final existing = state.characters[id];

      if (existing == null) {
        state.characters[id] = tpl.clone();
        addedCharacters++;
      } else {
        existing.name = tpl.name;
        existing.callName = tpl.callName;
        existing.title = tpl.title;
        existing.description = tpl.description;

        for (final baseEntry in tpl.bases.entries) {
          final currentBase = existing.bases[baseEntry.key];
          if (currentBase == null) {
            existing.bases[baseEntry.key] = baseEntry.value.clone();
          } else {
            currentBase.max = baseEntry.value.max;
            if (currentBase.current > currentBase.max) {
              currentBase.current = currentBase.max;
            } else if (currentBase.current < 0) {
              currentBase.current = 0;
            }
          }
        }

        for (final ablEntry in tpl.abilities.entries) {
          existing.abilities.putIfAbsent(ablEntry.key, () => ablEntry.value);
        }

        for (final talentEntry in tpl.talents.entries) {
          existing.talents
              .putIfAbsent(talentEntry.key, () => talentEntry.value);
        }

        syncedCharacters++;
      }
    }

    // 若开发者重命名了 masterId（例如从 hero 改为 shunfei），自动平滑迁移并清理孤立旧主键
    final configuredMasterId = registry.initialState.masterId;
    if (!templates.containsKey(state.masterId) &&
        templates.containsKey(configuredMasterId)) {
      state.characters.remove(state.masterId);
      state.masterId = configuredMasterId;
    }

    // 若旧 targetId 已被移除或重命名，自动回落至配置目标或第一位同伴
    if (state.targetId != null && !templates.containsKey(state.targetId)) {
      state.characters.remove(state.targetId);
      final configuredTargetId = registry.initialState.targetId;
      if (configuredTargetId != null &&
          state.characters.containsKey(configuredTargetId)) {
        state.targetId = configuredTargetId;
      } else {
        state.targetId = null;
      }
    }

    // 若当前所在地点 ID 已被修改或移除，安全回落至有效初始地点
    if (registry.locations.isNotEmpty &&
        !registry.locations.containsKey(state.currentLocationId)) {
      final fallbackLoc =
          registry.locations.containsKey(registry.initialState.startLocationId)
              ? registry.initialState.startLocationId
              : registry.locations.keys.first;
      state.currentLocationId = fallbackLoc;
      locationFallbackApplied = true;
    }

    _syncNearbyTarget();
    return _TemplateSyncStats(
      syncedCharacters: syncedCharacters,
      addedCharacters: addedCharacters,
      locationFallbackApplied: locationFallbackApplied,
    );
  }

  /// 获取当前场景的底部快捷栏按钮（直接由最近一次 EraScene 渲染自动收集）
  List<QuickActionItem> getCurrentQuickActions() =>
      _activeSnapshot.quickActions;

  /// 立即重绘当前活跃场景（供数值速调面板或状态变更后同步刷新控制台进度条与可用按钮）
  void refreshCurrentScene() {
    final activeScene = scenes.current;
    if (_isWaitingSceneInput && activeScene != null) {
      _syncNearbyTarget();
      _renderActiveScene(activeScene, refresh: true);
    }
    state.touch();
    notifyListeners();
  }

  void _renderActiveScene(
    EraScene scene, {
    bool refresh = false,
    bool reveal = false,
  }) {
    buffer.batch(() {
      final prefix = _scenePrefix;
      if (refresh && identical(scene, _renderedScene) && prefix != null) {
        buffer.restore(prefix, reanchor: false);
      } else {
        _scenePrefix = scene.clearBeforeRender ? null : buffer.capture();
      }
      if (reveal && !scene.clearBeforeRender) buffer.markAnchor();
      _renderedScene = scene;
      _activeSnapshot = runner.renderScene(scene, this);
    });
  }

  void _syncNearbyTarget() {
    final current = state.targetId;
    if (current != null &&
        current != state.masterId &&
        isCharacterHere(current)) {
      return;
    }
    state.targetId = charactersHere.firstOrNull?.id;
  }

  // ===========================================================================
  // 开发者调试与断点热重放能力（供 kDebugMode 工具栏与单元测试调用）
  // ===========================================================================

  /// 回滚至最近一次指令或剧情执行前的内存断点，并用最新代码重新执行。
  Future<bool> replayLastAction() async {
    final cp = _lastActionCheckpoint;
    if (cp == null) return false;

    _cancelPendingInput();
    final gen = ++_sessionGeneration;

    state.loadFromJson(cp.preStateJson);
    _syncLiveStateFromTemplates();
    state.touch();
    buffer.clear();
    await scenes.resetTo(createMainScene(), this);

    unawaited(_runLoopWithAction(gen, cp));
    return true;
  }

  /// 开发者调试：无视前置条件与一次性限制，立即拉起指定剧情。
  Future<bool> debugTriggerStory(String storyId) async {
    final story = registry.getStory(storyId);
    if (story == null) return false;

    _cancelPendingInput();
    final gen = ++_sessionGeneration;

    if (state.characters.isEmpty) {
      await _initializeNewGameState();
    }
    final cp = ActionCheckpoint(
      kind: ActionCheckpointKind.story,
      targetId: story.id,
      label: story.title.isNotEmpty ? story.title : story.id,
      preStateJson: state.toJson(),
      capturedAt: DateTime.now(),
    );
    _lastActionCheckpoint = cp;

    buffer.clear();
    await scenes.resetTo(createMainScene(), this);
    unawaited(_runLoopWithAction(gen, cp));
    notifyListeners();
    return true;
  }

  /// 开发者调试：直接执行指定事件，跳过触发条件且不消耗一次性触发记录。
  Future<bool> debugTriggerEvent(String eventId) async {
    final event = registry.getEvent(eventId);
    if (event == null) return false;

    _cancelPendingInput();
    final gen = ++_sessionGeneration;
    if (state.characters.isEmpty) await _initializeNewGameState();
    if (_sessionGeneration != gen) return false;

    final cp = ActionCheckpoint(
      kind: ActionCheckpointKind.event,
      targetId: event.id,
      label: event.title.isNotEmpty ? event.title : event.id,
      preStateJson: state.toJson(),
      capturedAt: DateTime.now(),
    );
    _lastActionCheckpoint = cp;
    buffer.clear();
    await scenes.resetTo(createMainScene(), this);
    unawaited(_runLoopWithAction(gen, cp));
    return true;
  }

  /// 开发者调试：直接试跑任意已注册指令（默认忽略地点与体力限制）。
  Future<bool> debugExecuteCommand(
    int commandId, {
    bool ignoreAvailability = true,
  }) async {
    final command = registry.getCommand(commandId);
    if (command == null) return false;

    _cancelPendingInput();
    final gen = ++_sessionGeneration;

    if (state.characters.isEmpty) {
      await _initializeNewGameState();
    }
    if (!ignoreAvailability && !command.isAvailable(this)) {
      return false;
    }

    final cp = ActionCheckpoint(
      kind: ActionCheckpointKind.command,
      targetId: '${command.id}',
      label: command.name,
      preStateJson: state.toJson(),
      capturedAt: DateTime.now(),
    );
    _lastActionCheckpoint = cp;

    buffer.clear();
    await scenes.resetTo(createMainScene(), this);
    unawaited(_runLoopWithAction(gen, cp));
    notifyListeners();
    return true;
  }

  /// 开发者调试：瞬移至任意已注册地点并触发该地点的到达事件。
  Future<bool> debugTeleport(String locationId) async {
    if (!registry.locations.containsKey(locationId)) return false;

    _cancelPendingInput();
    final gen = ++_sessionGeneration;

    if (state.characters.isEmpty) {
      await _initializeNewGameState();
    }

    buffer.clear();
    await scenes.resetTo(createMainScene(), this);
    unawaited(
      _runLoop(
        gen,
        initialTask: () async {
          buffer.printCallout(
            '已瞬移至【${locationNameOf(locationId)}】。',
            title: '调试跳转',
            tone: CalloutTone.info,
          );
          state.setLocation(locationId);
          _syncNearbyTarget();
          await _emitLifecycle(
            EngineLifecycleEvent.onLocationChanged,
            metadata: <String, dynamic>{'from': 'debug', 'to': locationId},
          );
        },
      ),
    );
    notifyListeners();
    return true;
  }

  /// 开发者调试：清空一次性事件触发记录与冷却，方便反复重测触发事件。
  void debugClearTriggeredEvents() {
    state.triggeredEvents.clear();
    state.eventCooldowns.clear();
    refreshCurrentScene();
  }

  // ===========================================================================
  // 会话生命周期（安全隔离重启与读档）
  // ===========================================================================

  Future<void> start({bool skipTitle = false}) async {
    _cancelPendingInput();
    _lastActionCheckpoint = null;
    final gen = ++_sessionGeneration;

    if (skipTitle) {
      await _initializeNewGameState();
      await _openMainSession(gen, EngineLifecycleEvent.onGameStart);
    } else {
      await scenes.resetTo(createTitleScene(), this);
      unawaited(_runLoop(gen));
    }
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
    _lastActionCheckpoint = null;
    final gen = ++_sessionGeneration;
    buffer.clear();
    await _initializeNewGameState();
    if (_sessionGeneration != gen) return;

    buffer.printHeader(
      registry.meta.title,
      subtitle: '新旅程启程',
      color: EngineColor.accent,
    );
    await _openMainSession(gen, EngineLifecycleEvent.onGameStart,
        autoSave: true);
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
    _lastActionCheckpoint = null;
    final gen = ++_sessionGeneration;
    state.loadFromJson(record.stateJson);
    state.dialogueLog.setMaxEntries(registry.uiConfig.maxLogEntries);
    _syncLiveStateFromTemplates();
    buffer.clear();
    buffer.printCallout(
      '已成功读取存档：${record.meta.title}',
      title: '读档完成',
      tone: CalloutTone.success,
    );
    await _openMainSession(gen, EngineLifecycleEvent.onGameLoaded);
  }

  Future<void> _openMainSession(
    int generation,
    EngineLifecycleEvent openingEvent, {
    bool autoSave = false,
  }) async {
    try {
      _ensureSession(generation);
      await scenes.resetTo(createMainScene(), this);
      _ensureSession(generation);
      await _emitLifecycle(openingEvent);
      _ensureSession(generation);
      if (autoSave) {
        await saveManager.autoSave(state: state, locationName: locationName);
        _ensureSession(generation);
      }
      unawaited(_runLoop(generation));
    } on _SessionCancelledException {
      // 开场事件可等待输入。切换会话时，旧开场与旧主循环一样直接退出。
    }
  }

  Future<void> _initializeNewGameState() async {
    state.clearAll();
    state.dialogueLog.setMaxEntries(registry.uiConfig.maxLogEntries);
    registry.initialState.applyTo(
      state,
      calendarConfig: registry.calendarConfig,
    );
    registry.characterTemplates.forEach((id, template) {
      state.characters.putIfAbsent(id, () => template.clone());
    });

    for (final mod in _activeModules) {
      mod.onInitNewGame(state);
    }

    _syncNearbyTarget();
    state.touch();
  }

  Future<void> _runLoopWithAction(int generation, ActionCheckpoint cp) {
    return _runLoop(
      generation,
      initialTask: () async {
        _replayGeneration = generation;
        try {
          switch (cp.kind) {
            case ActionCheckpointKind.command:
              final cmdId = int.tryParse(cp.targetId);
              final cmd = cmdId != null ? registry.getCommand(cmdId) : null;
              if (cmd != null) {
                await executeCommand(cmd);
                return;
              }
            case ActionCheckpointKind.story:
              final story = registry.getStory(cp.targetId);
              if (story != null) {
                await runner.runStory(story, this);
                return;
              }
            case ActionCheckpointKind.event:
              final event = registry.getEvent(cp.targetId);
              if (event != null) {
                await runNode(event.build());
                return;
              }
          }
          buffer.printCallout(
            '「${cp.label}」（${cp.targetId}）在最新代码中已移除或更改 ID。',
            title: '热重放提示',
            tone: CalloutTone.warning,
          );
        } finally {
          if (_replayGeneration == generation) _replayGeneration = null;
        }
      },
    );
  }

  Future<void> _runLoop(
    int generation, {
    Future<void> Function()? initialTask,
  }) async {
    if (_sessionGeneration != generation) return;
    _isRunning = true;
    notifyListeners();

    try {
      if (initialTask != null) {
        await initialTask();
        if (_sessionGeneration != generation) return;
      }

      while (_sessionGeneration == generation && !scenes.isEmpty) {
        await _runSceneAction(generation);
      }
    } on _SessionCancelledException {
      // 会话被安全终止（重启、读档或热重放），静默退出旧循环
    } finally {
      if (_sessionGeneration == generation) {
        _isRunning = false;
        _isWaitingSceneInput = false;
        notifyListeners();
      }
    }
  }

  Future<void> _runSceneAction(int generation) async {
    _ensureSession(generation);
    final scene = scenes.current!;
    if (scenes.depth == 1 && scene is! TitleScene) _syncNearbyTarget();
    _renderActiveScene(scene);
    final dynamic input;
    try {
      input = await _waitForInput(
        prompt: '输入指令编号或点击按钮...',
        sceneInput: true,
      );
    } finally {
      if (_sessionGeneration == generation) _isWaitingSceneInput = false;
    }
    _ensureSession(generation);

    final matched = _activeSnapshot.matchInput(input);
    if (matched == null) {
      buffer.printL('未识别的输入「$input」，请输入有效编号或点击按钮。', EngineColor.muted);
      return;
    }
    if (!matched.button.enabled) {
      final reason = matched.button.subtitle;
      buffer.printL(
        '当前无法执行「${matched.button.label}」${reason == null || reason.isEmpty ? '。' : ' · $reason'}',
        EngineColor.muted,
      );
      return;
    }

    final result = await matched.button.onPressed(this);
    _ensureSession(generation);
    if (result != null && result is! EmptyNode) {
      await runner.runNode(result, this);
    }
  }

  void _ensureSession(int generation) {
    if (_sessionGeneration != generation)
      throw const _SessionCancelledException();
  }

  void _cancelPendingInput() {
    final delay = _pendingDelay;
    _pendingDelay = null;
    if (delay != null) {
      delay.timer.cancel();
      delay.completion.completeError(const _SessionCancelledException());
    }
    final completer = _inputCompleter;
    _clearPendingInput();
    if (completer != null && !completer.isCompleted) {
      completer.completeError(const _SessionCancelledException());
    }
  }

  void _clearPendingInput() {
    _typedInput?.timer?.cancel();
    _typedInput = null;
    _inputCompleter = null;
    _waitMode = InputWaitMode.none;
    _isWaitingSceneInput = false;
  }

  void _completeInput(Object? value) {
    final completer = _inputCompleter;
    if (completer == null || completer.isCompleted) return;
    _clearPendingInput();
    completer.complete(value);
    notifyListeners();
  }

  // ===========================================================================
  // 指令、节点与 UI 交互入口
  // ===========================================================================

  Future<void> runNode(EraNode node) => runner.runNode(node, this);

  @override
  void onBeforeRunStory(EraStory story) {
    if (_replayGeneration == _sessionGeneration ||
        _commandGeneration == _sessionGeneration) {
      return;
    }
    _lastActionCheckpoint = ActionCheckpoint(
      kind: ActionCheckpointKind.story,
      targetId: story.id,
      label: story.title.isNotEmpty ? story.title : story.id,
      preStateJson: state.toJson(),
      capturedAt: DateTime.now(),
    );
  }

  @override
  Future<void> executeCommandById(int commandId) async {
    final command = registry.getCommand(commandId);
    if (command == null) {
      buffer.printL('未找到编号为 $commandId 的指令。', EngineColor.crimson);
      return;
    }
    final status = command.availability(this);
    if (status != '') {
      buffer.printL(
          '当前无法执行「${command.name}」${status == null ? '。' : ' · $status'}',
          EngineColor.muted);
      return;
    }
    await executeCommand(command);
  }

  Future<void> executeCommand(EraCommand command) async {
    final cost = command.cost;
    bool canPay() {
      if (cost == null || cost.canPay(this)) return true;
      buffer.printL(
          '无法支付「${command.name}」的消耗：${cost.label}。', EngineColor.crimson);
      return false;
    }

    if (!canPay()) return;
    final generation = _sessionGeneration;
    if (_replayGeneration != generation) {
      _lastActionCheckpoint = ActionCheckpoint(
        kind: ActionCheckpointKind.command,
        targetId: '${command.id}',
        label: command.name,
        preStateJson: state.toJson(),
        capturedAt: DateTime.now(),
      );
    }

    final previousCommandGeneration = _commandGeneration;
    _commandGeneration = generation;
    try {
      final sceneDepthBefore = scenes.depth;
      buffer.clear();
      recordDialogueLog(
        kind: LogEntryKind.chapter,
        text: '执行行动 · ${command.name}',
        detail: command.category,
      );
      buffer.printHeader(
        '执行行动 · ${command.name}',
        subtitle: command.category,
        color: EngineColor.accent,
      );

      await _emitLifecycle(
        EngineLifecycleEvent.onBeforeCommand,
        metadata: <String, dynamic>{
          'commandId': command.id,
          'commandName': command.name,
        },
      );

      _ensureSession(generation);
      if (cost != null) {
        if (!canPay()) return;
        await runner.runNode(
          Sequence([
            Mutate(cost.pay),
            Notice('已消耗 ${cost.label}。', title: '行动成本'),
          ]),
          this,
        );
        _ensureSession(generation);
      }
      await runner.runNode(command.body(this), this);
      _ensureSession(generation);
      state.incrementTurn();

      await _emitLifecycle(
        EngineLifecycleEvent.onAfterCommand,
        metadata: <String, dynamic>{
          'commandId': command.id,
          'commandName': command.name,
        },
      );

      _ensureSession(generation);
      await saveManager.autoSave(state: state, locationName: locationName);
      _ensureSession(generation);
      buffer.lineBreak();

      // 若游戏启用 pauseBeforeHub 节奏且未切入子场景，先停留供玩家读完本回合输出再刷新主场景
      if (registry.uiConfig.scrollPolicy ==
              ConsoleScrollPolicy.pauseBeforeHub &&
          scenes.depth == sceneDepthBefore &&
          !(scenes.current?.clearBeforeRender ?? true)) {
        await waitAnyKey(prompt: '点击控制台或按回车返回主界面...');
        _ensureSession(generation);
        buffer.clear();
      }
      notifyListeners();
    } finally {
      if (_sessionGeneration == generation) {
        _commandGeneration = previousCommandGeneration;
      }
    }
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
    final scene = scenes.current;
    if (!isWaitingSceneInput ||
        scene == null ||
        characterId == state.masterId ||
        characterId == state.targetId ||
        !isCharacterHere(characterId)) {
      return;
    }
    state.targetId = characterId;
    _renderActiveScene(scene, refresh: true, reveal: true);
    state.touch();
    notifyListeners();
  }

  void sendInput(dynamic value) {
    if (value is SceneActionInput && !canSubmitSceneAction(value)) return;
    if (value is ChoiceSpan && (isWaitingSceneInput || isWaitingAnyKey)) return;
    final typed = _typedInput;
    if (typed != null) {
      if (value != '__continue__' && (value is String || value is int)) {
        typed.submit(value.toString());
      }
      return;
    }
    _completeInput(value);
  }

  bool canSubmitSceneAction(SceneActionInput input) =>
      isWaitingSceneInput && _activeSnapshot.ownsInput(input);

  @override
  Future<dynamic> waitInput({String? prompt}) => _waitForInput(prompt: prompt);

  @override
  Future<void> waitDelay(Duration duration) async {
    if (duration <= Duration.zero) return;
    _cancelPendingInput();
    final generation = _sessionGeneration;
    final completion = Completer<void>();
    final timer = Timer(duration, () {
      _pendingDelay = null;
      completion.complete();
    });
    _pendingDelay = (timer: timer, completion: completion);
    await completion.future;
    _ensureSession(generation);
  }

  @override
  Future<InputResponse<T>> readInput<T extends Object>(
      InputRequest<T> request) {
    final fallback = request.defaultValue;
    final failure = fallback == null ? null : request.validate?.call(fallback);
    if (failure != null) {
      throw ArgumentError.value(fallback, 'defaultValue', failure);
    }

    _cancelPendingInput();
    final generation = _sessionGeneration;
    final completer = Completer<InputResponse<T>>();
    final prompt = InputPrompt(request);
    _inputCompleter = completer;
    _waitMode = InputWaitMode.value;
    _inputPrompt = prompt.text;

    void finish(InputEnd end, T? value) {
      if (!identical(activeInput, prompt)) return;
      _completeInput(InputResponse<T>(end, value));
    }

    bool submit(String raw) {
      final usesDefault = raw.trim().isEmpty && fallback != null;
      final value = usesDefault ? fallback : request.parse(raw);
      final error = value == null
          ? request.invalidMessage
          : request.validate?.call(value);
      if (error != null) {
        buffer.markAnchor();
        buffer.printL(error, EngineColor.crimson);
        return false;
      }
      finish(usesDefault ? InputEnd.defaulted : InputEnd.submitted, value);
      return true;
    }

    final timeout = request.timeout;
    _typedInput = _TypedInput(
      prompt,
      submit,
      () => finish(InputEnd.cancelled, null),
      timeout == null
          ? null
          : Timer(timeout, () => finish(InputEnd.timedOut, fallback)),
    );
    notifyListeners();
    return completer.future.then((response) {
      _ensureSession(generation);
      return response;
    });
  }

  bool submitTypedInput(InputPrompt prompt, String raw) {
    final pending = _typedInput;
    return pending != null &&
        identical(pending.prompt, prompt) &&
        pending.submit(raw);
  }

  void cancelTypedInput(InputPrompt prompt) {
    final pending = _typedInput;
    if (pending != null &&
        identical(pending.prompt, prompt) &&
        prompt.allowCancel) {
      pending.cancel();
    }
  }

  Future<dynamic> _waitForInput({String? prompt, bool sceneInput = false}) {
    _cancelPendingInput();
    final completer = Completer<dynamic>();
    _inputCompleter = completer;
    _waitMode = InputWaitMode.choice;
    _isWaitingSceneInput = sceneInput;
    _inputPrompt = prompt ?? '输入指令编号或点击上方按钮...';
    notifyListeners();
    return completer.future;
  }

  @override
  Future<void> waitAnyKey({String prompt = '点击控制台或按回车继续...'}) async {
    buffer.printButtonL('▸ $prompt', '__continue__', color: EngineColor.muted);
    _cancelPendingInput();
    final completer = Completer<dynamic>();
    _inputCompleter = completer;
    _waitMode = InputWaitMode.anyKey;
    _inputPrompt = prompt;
    notifyListeners();
    await completer.future;
  }

  @override
  EraStory? getStory(String storyId) => registry.getStory(storyId);

  @override
  Future<void> pushScene(EraScene scene) async {
    await scenes.push(scene, this);
    notifyListeners();
  }

  @override
  Future<Object?> presentScene(EraScene scene) async {
    final frame = _PresentedScene(_sessionGeneration, scenes.depth);
    final parentBuffer = buffer.capture();
    _presentedScenes.add(frame);
    Object? result;
    try {
      buffer.clear();
      await pushScene(scene);
      while (scenes.depth > frame.parentDepth) {
        await _runSceneAction(frame.generation);
      }
    } on _PresentedSceneReturn catch (signal) {
      result = signal.result;
    } finally {
      _presentedScenes.remove(frame);
      while (_sessionGeneration == frame.generation &&
          scenes.depth > frame.parentDepth) {
        await scenes.pop(this);
      }
      if (_sessionGeneration == frame.generation) buffer.restore(parentBuffer);
    }
    _ensureSession(frame.generation);
    return result;
  }

  @override
  Never returnSceneResult(Object? result) {
    if (_currentPresentation == null) {
      throw StateError('ReturnSceneResult requires an active PresentScene');
    }
    throw _PresentedSceneReturn(result);
  }

  @override
  Future<void> popScene({bool clearScreen = true}) async {
    final frame = _currentPresentation;
    if (frame != null && scenes.depth == frame.parentDepth + 1) {
      returnSceneResult(null);
    }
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
  void openLogDialogFromScene() {
    if (onRequestOpenLogDialog != null) {
      onRequestOpenLogDialog!();
    } else {
      buffer.printL('提示：请点击顶栏「回看」按钮（或按快捷键 L）查看历史剧情记录。', EngineColor.amber);
    }
  }

  @override
  void recordDialogueLog({
    required LogEntryKind kind,
    required String text,
    String? speaker,
    EngineColor? speakerColor,
    String? detail,
  }) {
    if (!registry.uiConfig.enableLog || registry.uiConfig.maxLogEntries <= 0) {
      return;
    }
    final snap = calendar;
    state.dialogueLog.add(
      kind: kind,
      text: text,
      speaker: speaker,
      speakerColor: speakerColor,
      detail: detail,
      day: state.day,
      dateLabel: snap.dateLabel,
      timeLabel: snap.timeLabel,
      locationName: locationName,
      turnCount: state.turnCount,
    );
  }

  @override
  Future<void> onAdvanceTime(int slots) async {
    if (slots <= 0) return;
    final before = calendar;
    state.advanceTime(slots, registry.calendarConfig.clock);
    _syncNearbyTarget();
    final after = calendar;
    await _emitCalendarTransition(before, after, slots: slots);
  }

  @override
  Future<void> onAdvanceMinutes(int minutes) async {
    if (minutes <= 0) return;
    final before = calendar;
    state.advanceMinutes(minutes, clock: registry.calendarConfig.clock);
    _syncNearbyTarget();
    final after = calendar;
    await _emitCalendarTransition(before, after, minutes: minutes);
  }

  @override
  Future<void> onSetClock(int hour, int minute) async {
    state.setClock(hour, minute, clock: registry.calendarConfig.clock);
    _syncNearbyTarget();
    await _emitLifecycle(
      EngineLifecycleEvent.onTimeAdvanced,
      metadata: <String, dynamic>{
        'day': state.day,
        'timeSlot': state.timeSlot,
        'minuteOfDay': state.minuteOfDay,
        'clock': calendar.clockText,
      },
    );
  }

  Future<void> _emitCalendarTransition(
    CalendarSnapshot before,
    CalendarSnapshot after, {
    int? slots,
    int? minutes,
  }) async {
    final transition = CalendarEngine.computeTransition(
      config: registry.calendarConfig,
      before: before,
      after: after,
    );

    await _emitLifecycle(
      EngineLifecycleEvent.onTimeAdvanced,
      metadata: <String, dynamic>{
        if (slots != null) 'slots': slots,
        if (minutes != null) 'minutes': minutes,
        'day': state.day,
        'timeSlot': state.timeSlot,
        'minuteOfDay': state.minuteOfDay,
        'clock': after.clockText,
      },
    );

    if (transition.dayChanged) {
      await _emitLifecycle(
        EngineLifecycleEvent.onDayChanged,
        metadata: <String, dynamic>{
          'day': after.totalDay,
          'daysElapsed': transition.daysElapsed,
          'dateLabel': after.dateLabel,
          'weekdayName': after.weekdayName,
        },
      );
    }

    if (transition.weekChanged) {
      await _emitLifecycle(
        EngineLifecycleEvent.onWeekChanged,
        metadata: <String, dynamic>{
          'weekNumber': after.weekNumber,
          'day': after.totalDay,
          'weekdayName': after.weekdayName,
        },
      );
    }

    if (transition.monthChanged) {
      await _emitLifecycle(
        EngineLifecycleEvent.onMonthChanged,
        metadata: <String, dynamic>{
          'year': after.year,
          'month': after.month,
          'monthName': after.monthName,
        },
      );
    }

    if (transition.seasonChanged) {
      await _emitLifecycle(
        EngineLifecycleEvent.onSeasonChanged,
        metadata: <String, dynamic>{
          'seasonIndex': after.seasonIndex,
          'seasonName': after.seasonName,
          'year': after.year,
        },
      );
    }

    if (transition.yearChanged) {
      await _emitLifecycle(
        EngineLifecycleEvent.onYearChanged,
        metadata: <String, dynamic>{
          'year': after.year,
        },
      );
    }

    if (transition.triggeredHolidays.isNotEmpty) {
      await _emitLifecycle(
        EngineLifecycleEvent.onHoliday,
        metadata: <String, dynamic>{
          'holidayIds': transition.triggeredHolidays.map((h) => h.id).toList(),
          'holidayNames':
              transition.triggeredHolidays.map((h) => h.name).toList(),
          'day': after.totalDay,
        },
      );
    }
  }

  @override
  Future<void> onChangeLocation(String locationId) async {
    final prev = state.currentLocationId;
    if (prev == locationId) return;
    state.setLocation(locationId);
    _syncNearbyTarget();
    await _emitLifecycle(
      EngineLifecycleEvent.onLocationChanged,
      metadata: <String, dynamic>{'from': prev, 'to': locationId},
    );
  }

  Future<void> _emitLifecycle(
    EngineLifecycleEvent type, {
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) async {
    final generation = _sessionGeneration;
    Future<void> runInSession(EraNode node) async {
      _ensureSession(generation);
      await runNode(node);
      _ensureSession(generation);
    }

    await eventBus.emit(
      type: type,
      ctx: this,
      runNode: runInSession,
      metadata: metadata,
    );
    _ensureSession(generation);
    await eventDispatcher.dispatch(
      trigger: type,
      registeredEvents: registry.events,
      ctx: this,
      runNode: runInSession,
      scope: generation,
    );
  }

  void dispose() {
    _sessionGeneration++;
    _cancelPendingInput();
    buffer.disposeObservable();
    state.disposeObservable();
    disposeObservable();
  }
}

class _TemplateSyncStats {
  final int syncedCharacters;
  final int addedCharacters;
  final bool locationFallbackApplied;

  const _TemplateSyncStats({
    this.syncedCharacters = 0,
    this.addedCharacters = 0,
    this.locationFallbackApplied = false,
  });
}
