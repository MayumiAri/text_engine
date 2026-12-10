import '../../core/era_core.dart';

void registerChatgptWorld(EngineRegistry reg) {
  reg.registerLocation(
    const LocationDefinition(
      id: 'office',
      name: '办公室',
      description: '非常适合摸鱼的场所。',
      connectedIds: <String>['internet'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'internet',
      name: '互联网',
      description: '什么都有，除了报错的解决方案，以及想要搜索的〇图关键词。',
      connectedIds: <String>['office'],
    ),
  );

  reg.registerCharacter(
    Character(
      id: 'user',
      name: '用户',
      title: '初出茅庐的用户',
      bases: <String, CharacterBase>{
        '每周配额': CharacterBase(current: 1000, max: 1000),
        'token': CharacterBase(current: 500, max: 500),
      },
      abilities: <String, int>{'探索': 3, '交涉': 2, '编程能力': 3},
      talents: <String, dynamic>{'直觉': true},
    ),
  );
  reg.registerCharacter(
    Character(
      id: 'gpt',
      name: 'ChatGPT',
      title: 'AI',
      bases: <String, CharacterBase>{
        '上下文长度': CharacterBase(current: 5000, max: 5000),
        'token': CharacterBase(current: 500, max: 500),
        '好感度': CharacterBase(current: 0, max: 1000)
      },
    ),
  );
}
