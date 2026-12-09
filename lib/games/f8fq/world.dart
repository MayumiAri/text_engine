import '../../core/era_core.dart';

void registerFeibaWorld(EraRegistry reg) {
  reg.registerLocation(
    const LocationDefinition(
      id: 'camp',
      name: '公交车上',
      description: '公交车上。',
      connectedIds: <String>['ruin_gate'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'ruin_gate',
      name: '飞门遗迹',
      description: '长满青苔的古代飞门，门扉上刻着微弱发光的白粥。',
      connectedIds: <String>['camp'],
    ),
  );

  reg.registerCharacter(
    Character(
      id: 'shunfei',
      name: '张顺飞',
      title: '初入飞门的冒险者',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 600, max: 600),
        '气力': CharacterBase(current: 500, max: 500),
      },
      abilities: <String, int>{'探索': 3, '交涉': 2},
      talents: <String, dynamic>{'直觉': true},
    ),
  );
  reg.registerCharacter(
    Character(
      id: 'feima',
      name: '飞马',
      title: '菲戈的木琴',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 500, max: 500),
        '好感度': CharacterBase(current: 20, max: 200),
      },
    ),
  );
}
