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
