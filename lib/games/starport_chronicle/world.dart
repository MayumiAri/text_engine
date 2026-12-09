import '../../core/era_core.dart';

void registerStarportLocations(EngineRegistry reg) {
  for (final loc in const <LocationDefinition>[
    LocationDefinition(
      id: 'harbor_square',
      name: '星港广场',
      description: '海风拂过青石钟楼，港口的飞艇泊位与咖啡露台在此交汇。',
      connectedIds: <String>['guild_hall', 'old_market', 'observatory'],
      tags: <String>['hub', 'safe'],
    ),
    LocationDefinition(
      id: 'guild_hall',
      name: '海风事务所',
      description: '挂满航线图与委托悬赏的木质大厅，是获取酬金与情报的核心场所。',
      connectedIds: <String>['harbor_square', 'old_market'],
      tags: <String>['work', 'indoor'],
    ),
    LocationDefinition(
      id: 'old_market',
      name: '旧港市集',
      description: '摊位林立的拱廊街区，空气中飘散着烘焙豆与黄铜机油的混合气息。',
      connectedIds: <String>['harbor_square', 'guild_hall'],
      tags: <String>['market', 'shop'],
    ),
    LocationDefinition(
      id: 'observatory',
      name: '旧观星台',
      description: '矗立在崖顶的古老铜穹遗迹，夜晚能望见清晰的海平线星轨。',
      connectedIds: <String>['harbor_square'],
      travelTimeCost: 1,
      tags: <String>['explore', 'ruin'],
    ),
  ]) {
    reg.registerLocation(loc);
  }
}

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

  reg.registerCharacter(
    Character(
      id: 'aria',
      name: '艾莉亚',
      title: '星港档案管理员',
      description: '严谨克制却对古星图怀有热忱的年轻学者。',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 700, max: 700),
        '气力': CharacterBase(current: 900, max: 900),
        '好感度': CharacterBase(current: 45, max: 500),
      },
      abilities: <String, int>{'洞察': 5, '交涉': 2},
      talents: <String, dynamic>{'博学': true, '慢热': true},
    ),
  );

  reg.registerCharacter(
    Character(
      id: 'kael',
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
    ),
  );
}
