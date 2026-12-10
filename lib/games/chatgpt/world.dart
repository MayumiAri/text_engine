import '../../core/era_core.dart';

void registerChatgptWorld(EngineRegistry reg) {
  reg.registerLocation(
    const LocationDefinition(
      id: 'office',
      name: '办公室',
      description: '接单、改需求、假装在开会。显示器的另一边有人陪你加班。',
      connectedIds: <String>['internet', 'cafe'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'internet',
      name: '互联网',
      description: '匿名论坛和插件小卖部挤在一起。每一个报错都有一个十年前的同款。',
      connectedIds: <String>['office', 'cafe'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'cafe',
      name: '断线咖啡馆',
      description: '菜单上没有 Wi-Fi 密码。老板说，夜里不急着回消息。',
      connectedIds: <String>['office', 'internet'],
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
