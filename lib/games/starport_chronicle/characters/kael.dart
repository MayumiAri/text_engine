import '../../../core/era_core.dart';
import 'character_content.dart';

const kael = CharacterContent(
  id: 'kael',
  create: _create,
  greeting: _greeting,
);

Character _create(String id) => Character(
      id: id,
      name: '凯尔',
      title: '飞艇整备技师',
      description: '爽朗干练的机械师，对旧港的每条暗巷都了如指掌。',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 1200, max: 1200),
        '气力': CharacterBase(current: 850, max: 850),
        '好感度': CharacterBase(current: 35, max: 500),
      },
      abilities: <String, int>{'体术': 4, '交涉': 3},
      talents: <String, dynamic>{'巧手': true, '直爽': true},
    );

EraNode _greeting(EraContext ctx) => Say(
      '凯尔',
      ctx.timeSlot == 0 ? '早啊！刚给飞艇换完黄铜阀门，今天去哪转转？' : '旧港的风向不错，随时可以帮你打听消息。',
      color: EngineColor.sky,
    );
