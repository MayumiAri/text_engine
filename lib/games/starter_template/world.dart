import '../../core/era_core.dart';

void registerStarterWorld(EngineRegistry reg) {
  reg.registerLocation(
    const LocationDefinition(
      id: 'camp',
      name: '林间营地',
      description: '温暖的篝火旁摆着简易行囊，是出发与整备的起点。',
      connectedIds: <String>['ruin_gate'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'ruin_gate',
      name: '石门遗迹',
      description: '长满青苔的古代拱门，门扉上刻着微弱发光的符文。',
      connectedIds: <String>['camp'],
    ),
  );

  reg.registerCharacter(
    Character(
      id: 'hero',
      name: '旅人',
      title: '初出茅庐的冒险者',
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
      id: 'guide',
      name: '诺雅',
      title: '向导',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 500, max: 500),
        '好感度': CharacterBase(current: 20, max: 200),
      },
    ),
  );
}
