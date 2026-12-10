import '../../core/era_core.dart';
import 'characters/characters.dart';
import 'commands.dart';
import 'items.dart';
import 'state_extensions.dart';
import 'stories_and_events.dart';
import 'world.dart';

export 'scenes.dart';

/// 「星港纪事」独立游戏模块入口定义（在 `lib/games/games.dart` 中注册即可自动接入游戏库主页）
const GameEntry starportChronicleGame = GameEntry(
  id: 'starport_chronicle',
  title: '星港纪事',
  subtitle: '都市奇幻港口调查与羁绊养成',
  description: '在海风与钟楼交织的星港自由探索、承接调查委托、收集装备与古星图残片，并与艾莉亚、凯尔等同伴逐步建立深厚羁绊。',
  version: '3.0.0',
  author: 'ERA Showcase',
  accentColor: EngineColor.accent,
  highlights: <String>['4 个地点', '3 位同伴', '商店与装备', '分支剧情图', '自定义情报板'],
  createModule: ChronicleGameModule.new,
);

/// 「星港纪事」模组装配入口（按领域拆分于 world / items / commands / stories_and_events / scenes / state_extensions）
class ChronicleGameModule extends EraModule {
  @override
  String get id => 'starport_chronicle';

  @override
  String get name => '星港纪事 · 纯声明式示范模组';

  @override
  String get version => '3.0.0';

  @override
  String get description => '完全基于 Flutter 风格 EraNode 树与独立状态读写扩展编写。';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'starport_chronicle',
      title: '星港纪事',
      subtitle: '都市奇幻港口调查与羁绊养成',
      version: '3.0.0',
      author: 'ERA Showcase',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['清晨', '午后', '黄昏', '深夜'],
      startMinuteOfDay: 480,
      money: 480,
      startLocationId: 'harbor_square',
      masterId: 'player',
      targetId: 'aria',
      inventory: <String, int>{
        'amber_coffee': 2,
        'velvet_bookmark': 1,
      },
      flags: <String, dynamic>{'prologue_done': true},
    );

    // 可插拔历法与时钟示范：奇幻星历 + 四季 + 七日星周 + 分钟级时钟 + 节假日与日程倒计时
    reg.calendarConfig = CalendarConfig.fantasy(
      yearPrefix: '星历 ',
      yearSuffix: '年',
      startYear: 412,
      startMonth: 1,
      startDay: 1,
      weekdays: const <String>['星一', '星二', '星三', '星四', '星五', '星六', '星日'],
      weekendIndices: const <int>{5, 6},
      seasons: const <String>['春潮', '星夏', '海雾', '霜冬'],
      clock: const ClockConfig(
        enabled: true,
        startMinuteOfDay: 480,
        slotStartMinutes: <int>[480, 780, 1080, 1320],
      ),
      holidays: const <CalendarHoliday>[
        CalendarHoliday(
          id: 'tide_festival',
          name: '星港潮汐节',
          description: '满潮灯火与星象仪式同时举行的港口盛典。',
          month: 1,
          dayOfMonth: 5,
        ),
        CalendarHoliday(
          id: 'harbor_market_day',
          name: '旧港大集市',
          description: '每逢第 7 日旧港市集迎来远航商队。',
          everyNDays: 7,
          cycleOffset: 7,
        ),
      ],
      schedules: const <CalendarSchedule>[
        CalendarSchedule(
          id: 'tide_festival_countdown',
          title: '星港潮汐节盛典',
          description: '前往钟楼与星港广场见证满潮仪式。',
          targetMonth: 1,
          targetDayOfMonth: 5,
        ),
      ],
    );

    // 游戏级 UI 自由度配置示范：
    // 1. 专属属性条配色；
    // 2. 「理智」条在白天满值时自动隐藏，深夜、受损或破译星图后实时显现（主场景与侧边栏同步）；
    // 3. 通过 hubStatusBuilder 自由拼装 BaseMeter（也可传 mainSceneFactory 整页接管主场景）。
    reg.uiConfig = GameUiConfig(
      baseColors: const <String, EngineColor>{
        '体力': EngineColor.emerald,
        '气力': EngineColor.sky,
        '理智': EngineColor.violet,
        '好感度': EngineColor.rose,
      },
      baseVisibleWhen: (ctx, actor, key) {
        if (key == '理智') {
          final slot = actor.getBase('理智');
          return ctx.timeSlot == 3 ||
              slot.current < slot.max ||
              ctx.astrolabeDecoded;
        }
        return true;
      },
      hubStatusBuilder: (_) => const Sequence([
        BaseMeter('体力'),
        BaseMeter('气力'),
        BaseMeter('理智'),
        BaseMeter('好感度', actor: 'target'),
      ]),
    );

    registerStarportLocations(reg);
    registerStarportCharacters(reg);
    registerStarportItemsAndShops(reg);
    registerStarportCommands(reg);
    registerStarportStoriesAndEvents(reg);
    registerStarportLifecycleHooks(engine);
  }
}
