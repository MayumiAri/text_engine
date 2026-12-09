import '../../core/era_core.dart';
import 'commands.dart';
import 'events.dart';
import 'items.dart';
import 'scenes.dart';
import 'state_extensions.dart';
import 'world.dart';

export 'scenes.dart';

/// 《飞爸坟前》模块化入口文件：
/// 内部已拆分为 `state_extensions.dart`、`world.dart`、`items.dart`、`commands.dart`、`events.dart`、`scenes.dart`，
/// 此文件作为统一入口供 `lib/games/games.dart` 注册与导出。
const GameEntry feiBaFenQianGame = GameEntry(
  id: 'feiba_fenqian',
  title: '飞爸坟前',
  subtitle: '6324 抽象直播养成与多结局喜剧',
  description:
      '扮演张顺飞，从地铁站前八分钱起家，坐公交穿梭于广安出租屋、成都 6324 工作室、武汉酒店与斗鱼嘉年华之间，与李赣、孙笑川、飞马共历收火箭、抽象圣经、外放危机等十二大名场面，冲击六大喜剧结局！',
  version: '2.0.0',
  author: '够顺',
  accentColor: EngineColor.sky,
  highlights: <String>[
    '7 大场景',
    '李赣/孙笑川/飞马',
    '直播热度与防破防',
    '12 项抽象图鉴',
    '6 大喜剧结局',
  ],
  createModule: FeiBaFenQianModule.new,
);

/// 《飞爸坟前》游戏模组（修改任意子文件后，按 Flutter 热重载键 r 即可实时看到更新）
class FeiBaFenQianModule extends EraModule {
  @override
  String get id => 'feiba_fenqian';

  @override
  String get name => '飞爸坟前';

  @override
  String get version => '2.0.0';

  @override
  String get description => '张顺飞、孙笑川、李赣 6324 抽象直播养成与多结局喜剧模组。';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'feiba_fenqian',
      title: '飞爸坟前',
      subtitle: '嚯嚯嚯，这都有火箭收啊？',
      version: '2.0.0',
      author: '够顺',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['上午', '下午', '夜晚'],
      money: 200,
      startLocationId: 'subway',
      masterId: 'shunfei',
      targetId: 'feima',
      inventory: <String, int>{
        'herbal_tea': 2,
        'white_porridge': 1,
      },
    );

    reg.uiConfig = GameUiConfig(
      currencyLabel: '余额',
      currencySymbol: '¥',
      currencySuffix: '',
      baseColors: const <String, EngineColor>{
        '体力': EngineColor.emerald,
        '气力': EngineColor.sky,
        '热度': EngineColor.amber,
        '心态': EngineColor.violet,
        '好感度': EngineColor.rose,
      },
      baseVisibleWhen: (ctx, actor, key) {
        if (key == '热度') {
          return actor.getBase('热度').current > 0 || ctx.broadcastCount > 0;
        }
        if (key == '心态') {
          final slot = actor.getBase('心态');
          return slot.current < slot.max ||
              ctx.broadcastCount > 0 ||
              ctx.at('studio_6324') ||
              ctx.at('restroom');
        }
        return true;
      },
      hubHeaderBuilder: (_) => const FeibaHubHeader(),
      hubStatusBuilder: (_) => const Sequence([
        BaseMeter('体力'),
        BaseMeter('气力'),
        BaseMeter('热度'),
        BaseMeter('心态'),
        BaseMeter('好感度', actor: 'target'),
      ]),
      hubFooterBuilder: (ctx) => InlineRow([
        ActionButton(
          commandId: 910,
          label:
              '[910] 直播间情报与图鉴 (${ctx.unlockedMemeCount}/${feibaMemes.length})',
          category: '情报',
          color: EngineColor.amber,
          onPressed: (_) => PushScene(FeibaLiveDashboardScene()),
        ),
      ]),
    );

    registerFeibaWorld(reg);
    registerFeibaItems(reg);
    registerFeibaCommands(reg);
    registerFeibaStoriesAndEvents(reg);
    registerFeibaLifecycleHooks(engine);
  }
}
