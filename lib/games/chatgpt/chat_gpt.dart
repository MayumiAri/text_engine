import '../../core/era_core.dart';
import 'commands.dart';
import 'events.dart';
import 'items.dart';
import 'world.dart';

/// 极简开箱开发模板入口：
/// 创建新游戏时，直接复制整个 `starter_template/` 目录改名，再在 `lib/games/games.dart` 追加一行即可。
const GameEntry chatGPTGame = GameEntry(
  id: 'chatgpt',
  title: 'ChatGPT',
  subtitle: 'AI 对话助手',
  description: '神人游戏，与ChatGPT互动。',
  version: '1.0.0',
  author: 'Dragon Funker',
  accentColor: EngineColor.sky,
  highlights: <String>['Galgame', 'AI', '互动'],
  createModule: ChatGPTModule.new,
);

/// 极简示范游戏模组（修改任意子文件文案或逻辑后，按 Flutter 热重载键 r 即可实时看到更新）
class ChatGPTModule extends EraModule {
  @override
  String get id => 'chatgpt';

  @override
  String get name => 'ChatGPT · AI 对话助手';

  @override
  String get version => '1.0.0';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'chatgpt',
      title: 'ChatGPT',
      subtitle: 'AI 对话助手 Galgame',
      version: '1.0.0',
      author: 'Dragon Funker',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['早上', '上午', '中午', '下午', '夜晚', '凌晨'],
      money: 200,
      startLocationId: 'office',
      masterId: 'user',
      targetId: 'gpt',
      inventory: <String, int>{'herbal_tea': 2},
    );

    // 可选 UI 自由度配置：按需定制进度条配色、货币单位、子系统开关或整页接管主场景（mainSceneFactory）。
    reg.uiConfig = const GameUiConfig(
      baseColors: <String, EngineColor>{
        '每周配额': EngineColor.emerald,
        'token': EngineColor.sky,
        '好感度': EngineColor.rose,
      },
    );

    registerChatgptWorld(reg);
    registerChatgptItems(reg);
    registerChatgptCommands(reg);
    registerChatgptEvents(reg);
  }
}
