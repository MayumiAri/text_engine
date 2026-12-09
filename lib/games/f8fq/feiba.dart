import '../../core/era_core.dart';
import 'commands.dart';
import 'events.dart';
import 'items.dart';
import 'world.dart';

/// 《飞爸坟前》模块化入口文件：
/// 内部已拆分为 `state_extensions.dart`、`world.dart`、`items.dart`、`commands.dart`、`events.dart`，
/// 此文件作为统一入口供 `lib/games/games.dart` 注册与导出。
const GameEntry feiBaFenQianGame = GameEntry(
  id: 'feiba_fenqian',
  title: '飞爸坟前',
  subtitle: '干飞马',
  description:
      '张顺飞是由李赣建立的6324抽象工作室的成员之一。6324抽象工作室解散后，以个人斗鱼直播间“网友张顺飞”进行直播。早期主要直播《英雄联盟》，后来也有直播《绝地求生》、《反恐精英：全球攻势》和《三角洲行动》等游戏。',
  version: '1.1.4',
  author: '够顺',
  accentColor: EngineColor.sky,
  highlights: <String>['公交车上', '地铁站前', '公共厕所'],
  createModule: FeiBaFenQianModule.new,
);

/// 《飞爸坟前》游戏模组（修改任意子文件后，按 Flutter 热重载键 r 即可实时看到更新）
class FeiBaFenQianModule extends EraModule {
  @override
  String get id => 'feiba_fenqian';

  @override
  String get name => '飞爸坟前';

  @override
  String get version => '1.1.4';

  @override
  void onRegister(EraEngine engine) {
    final reg = engine.registry;

    reg.meta = const GameMeta(
      id: 'feiba_fenqian',
      title: '飞爸坟前',
      subtitle: '嚯嚯嚯，还准备了道具哦',
      version: '1.1.4',
      author: '够顺',
    );

    reg.initialState = const InitialStateConfig(
      day: 1,
      timeSlot: 0,
      timeSlotNames: <String>['上午', '下午', '夜晚'],
      money: 200,
      startLocationId: 'camp',
      masterId: 'shunfei',
      targetId: 'feima',
      inventory: <String, int>{'herbal_tea': 2},
    );

    reg.uiConfig = const GameUiConfig(
      baseColors: <String, EngineColor>{
        '体力': EngineColor.emerald,
        '气力': EngineColor.sky,
        '好感度': EngineColor.rose,
      },
    );

    registerFeibaWorld(reg);
    registerFeibaItems(reg);
    registerFeibaCommands(reg);
    registerFeibaEvents(reg);
  }
}
