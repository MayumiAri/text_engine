/// ERA 纯 Dart 声明式文字游戏引擎核心库。
///
/// 本库完全不依赖 `package:flutter` 或平台存储插件，可在纯 Dart 单元测试、CLI 或
/// Flutter 全平台（Windows / macOS / Linux / Android / iOS / Web）项目中直接导入使用：
///
/// ```dart
/// import 'package:text_engine/core/era_core.dart';
/// ```
///
/// 核心模块导览：
/// - 节点与状态读写：[EraNode]、[StatelessEraNode]、[EraContext]、[StateTx]、[Mutate]、[Eval]
/// - 场景与可组合 HUD 积木：[EraScene]、[GameUiConfig]、[BaseMeter]、[CharacterBars]、[CommandButtonGroup]、[SystemNavBar]
/// - 历法时钟与剧情回看：[CalendarConfig]、[CalendarSnapshot]、[ClockConfig]、[DialogueLog]、[LogEntry]
/// - 内容注册与游戏模组：[EraEngine]、[EraModule]、[EngineRegistry]、[EraCommand]、[EraEvent]、[EraStory]、[GameEntry]
/// - 玩法子系统：[CheckSystem]、[InventoryService]、[ShopService]、[SaveManager]
library era_core;

export 'calendar_system.dart';
export 'check_system.dart';
export 'dialogue_log.dart';
export 'engine.dart';
export 'era_command.dart';
export 'era_node.dart';
export 'event_system.dart';
export 'game_entry.dart';
export 'game_state.dart';
export 'input_request.dart';
export 'item_system.dart';
export 'node_runner.dart';
export 'observable.dart';
export 'registry.dart';
export 'save_system.dart';
export 'scene.dart';
export 'text_buffer.dart';
export 'text_span.dart';
export 'ui_config.dart';
