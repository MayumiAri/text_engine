import '../../core/era_core.dart';
import 'commands.dart';
import 'events.dart';
import 'items.dart';
import 'world.dart';

/// 极简开箱开发模板入口：
/// 创建新游戏时，直接复制整个 `starter_template/` 目录改名，再在 `lib/games/games.dart` 追加一行即可。
const GameEntry starterTemplateGame = GameEntry(
  id: 'starter_template',
  title: '新游开发模板',
  subtitle: '多文件拆分示范骨架（含对称状态扩展）',
  description:
      '面向散装手写开发的开箱即用样板：已按世界观、物品、指令、事件与成对状态扩展拆分为多文件，适合直接复制起新坑。',
  version: '1.0.0',
  author: 'ERA Starter',
  accentColor: EngineColor.sky,
  highlights: <String>['多文件模板', '成对读写扩展', '热重载就绪'],
  createModule: StarterTemplateModule.new,
);

/// 极简示范游戏模组（修改任意子文件文案或逻辑后，按 Flutter 热重载键 r 即可实时看到更新）
class StarterTemplateModule extends EraModule {
  @override
  String get id => 'starter_template';

  @override
  String get name => '新游开发模板';

  @override
  String get version => '1.0.0';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'starter_template',
      title: '新游开发模板',
      subtitle: '纯 Dart 声明式 ERA 开发骨架',
      version: '1.0.0',
      author: 'ERA Starter',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['上午', '下午', '夜晚'],
      money: 200,
      startLocationId: 'camp',
      masterId: 'hero',
      targetId: 'guide',
      inventory: <String, int>{'herbal_tea': 2},
    );

    // 可选 UI 自由度配置：按需定制进度条配色、货币单位、子系统开关或整页接管主场景（mainSceneFactory）。
    reg.uiConfig = const GameUiConfig(
      baseColors: <String, EngineColor>{
        '体力': EngineColor.emerald,
        '气力': EngineColor.sky,
        '好感度': EngineColor.rose,
      },
    );

    registerStarterWorld(reg);
    registerStarterItems(reg);
    registerStarterCommands(reg);
    registerStarterEvents(reg);
  }
}
