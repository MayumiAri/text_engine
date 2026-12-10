import '../../../core/era_core.dart';
import 'aria.dart';
import 'character_content.dart';
import 'kael.dart';
import 'nora.dart';

const _companions = <CharacterContent>[aria, kael, nora];

void registerStarportCharacters(EngineRegistry reg) {
  reg.registerCharacter(
    Character(
      id: 'player',
      name: '林砚',
      title: '自由调查员',
      description: '擅长整理线索与协调委托的星港调查员。',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 1000, max: 1000),
        '气力': CharacterBase(current: 800, max: 800),
        '理智': CharacterBase(current: 100, max: 100),
      },
      abilities: <String, int>{'交涉': 3, '洞察': 3, '体术': 2},
      experiences: <String, int>{'委托经验': 0, '探索经验': 0},
      talents: <String, dynamic>{'冷静': true, '敏锐': true},
    ),
  );

  for (final companion in _companions) {
    reg.registerCharacter(companion.create(companion.id));
    companion.registerContent?.call(reg);
  }
}

EraNode? buildCompanionGreeting(EraContext ctx) {
  final targetId = ctx.target?.id;
  for (final companion in _companions) {
    if (companion.id == targetId) return companion.greeting?.call(ctx);
  }
  return null;
}
