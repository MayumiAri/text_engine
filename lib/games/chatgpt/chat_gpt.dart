import '../../core/era_core.dart';
import 'commands.dart';
import 'events.dart';
import 'items.dart';
import 'story.dart';
import 'world.dart';

/// 入口：
const GameEntry chatGPTGame = GameEntry(
  id: 'chatgpt',
  title: 'ChatGPT',
  subtitle: '今天也没有关掉这个标签页',
  description: '白天和 ChatGPT 接奇葩外包、刷论坛、切人设调温度测隐藏梗，夜里去没网的咖啡馆聊点真话。',
  version: '2.0.0',
  author: 'Dragon Funker',
  accentColor: EngineColor.sky,
  highlights: <String>['Galgame', '多轮对话', 'AI整活'],
  createModule: ChatGPTModule.new,
);

/// 游戏模组（修改任意子文件文案或逻辑后，按 Flutter 热重载键 r 即可实时看到更新）
class ChatGPTModule extends EraModule {
  @override
  String get id => 'chatgpt';

  @override
  String get name => 'ChatGPT · AI 陪伴与整活 Galgame';

  @override
  String get version => '2.0.0';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'chatgpt',
      title: 'ChatGPT',
      subtitle: '多轮对话 × 提示词整活 Galgame',
      version: '2.0.0',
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

    reg.calendarConfig = const CalendarConfig.dayCounter(
      weekdays: CalendarConfig.defaultWeekdays,
    );
    reg.uiConfig = const GameUiConfig(
      hubHeaderBuilder: chatgptHubHeader,
      baseVisibleWhen: chatgptBaseVisible,
      baseColors: <String, EngineColor>{
        '每周配额': EngineColor.emerald,
        'token': EngineColor.sky,
        '上下文长度': EngineColor.amber,
        '好感度': EngineColor.rose,
      },
    );

    registerChatgptWorld(reg);
    registerChatgptItems(reg);
    registerChatgptCommands(reg);
    registerChatgptEvents(reg);
  }
}
