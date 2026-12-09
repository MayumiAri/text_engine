import '../../core/era_core.dart';

/// 注册《飞爸坟前》7 大互联地点与 4 位核心角色
/// 地图采用「公交车上」中心放射型交通网：
/// - 过渡/经典场景：地铁站前、公交车上（枢纽）、公共厕所
/// - 现实核心舞台：广安出租屋、成都 6324 工作室、武汉酒店、斗鱼嘉年华会场
void registerFeibaWorld(EngineRegistry reg) {
  // 1. 地铁站前（初始起点 + 摆摊地 + 站前小卖部）
  reg.registerLocation(
    const LocationDefinition(
      id: 'subway',
      name: '地铁站前',
      description: '人来人往的地铁站出入口。张顺飞在此支着一张折叠小摊，旁边是灯光昏黄的「站前小卖部」。',
      connectedIds: <String>['camp', 'restroom'],
      tags: <String>['transit', 'shop', 'stall'],
    ),
  );

  // 2. 公交车上（核心交通枢纽，保留 camp ID 兼容历史结构）
  reg.registerLocation(
    const LocationDefinition(
      id: 'camp',
      name: '公交车上',
      description: '摇摇晃晃的城际公交车，车厢电视循环播放着老旧广告。从这里可直达广安、成都、武汉与各大场馆。',
      connectedIds: <String>[
        'subway',
        'restroom',
        'guangan_room',
        'studio_6324',
        'wuhan_hotel',
        'carnival',
      ],
      tags: <String>['hub', 'transit'],
    ),
  );

  // 3. 公共厕所（标志性避风港 & 心态抢救过渡场景）
  reg.registerLocation(
    const LocationDefinition(
      id: 'restroom',
      name: '公共厕所',
      description: '略显潮湿但意外安静的街角公厕。每当弹幕节奏炸裂或肚肚隐隐作痛时，这里是绝佳的避风港。',
      connectedIds: <String>['camp', 'subway', 'guangan_room'],
      tags: <String>['transit', 'rest'],
    ),
  );

  // 4. 广安出租屋（个人独立直播间大本营）
  reg.registerLocation(
    const LocationDefinition(
      id: 'guangan_room',
      name: '广安出租屋',
      description: '「网友张顺飞」的个人直播间。一台嗡嗡作响的老台式机、一把略微松动的电竞椅，桌上常备一碗热白粥。',
      connectedIds: <String>['camp', 'restroom'],
      tags: <String>['stream', 'home'],
    ),
  );

  // 5. 成都 6324 工作室（抽象发源地 + 二台深夜档 + 二手器材摊）
  reg.registerLocation(
    const LocationDefinition(
      id: 'studio_6324',
      name: '成都 6324 工作室',
      description: '李赣在成都创立的传奇抽象工作室。几台电脑挤在客厅里，主台与「二台」轮番 24 小时连轴开播，满屋都是川味口音与外卖盒。',
      connectedIds: <String>['camp'],
      tags: <String>['studio', 'stream', 'shop'],
    ),
  );

  // 6. 武汉酒店（跨城地标：沙发发呆喜提大火箭名场面圣地）
  reg.registerLocation(
    const LocationDefinition(
      id: 'wuhan_hotel',
      name: '武汉酒店',
      description: '武汉出差下榻的商务标间，窗外霓虹闪烁。房间角落摆着一张软绵绵的双人沙发，坐上去就让人忍不住想发呆半小时。',
      connectedIds: <String>['camp'],
      travelTimeCost: 1,
      tags: <String>['stream', 'landmark'],
    ),
  );

  // 7. 斗鱼嘉年华会场（跨城终局高光舞台）
  reg.registerLocation(
    const LocationDefinition(
      id: 'carnival',
      name: '斗鱼嘉年华会场',
      description: '江滩红毯与巨型应援灯牌交织的线下盛典。大主播、网红与举着抽象灯牌的水友云集于此，随时可能偶遇名场面。',
      connectedIds: <String>['camp'],
      travelTimeCost: 1,
      tags: <String>['landmark', 'event'],
    ),
  );

  // ===========================================================================
  // 核心角色注册
  // ===========================================================================

  // 主角：张顺飞
  reg.registerCharacter(
    Character(
      id: 'shunfei',
      name: '张顺飞',
      callName: '菲戈',
      title: '网友张顺飞 · 前 6324 成员',
      description: '籍贯四川广安的草根游戏主播。寸头木讷、嘴硬不服输，面对满屏问号也能淡定回一句「但是没事」，江湖人称抽象圣体。',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 600, max: 600),
        '气力': CharacterBase(current: 500, max: 500),
        '热度': CharacterBase(current: 0, max: 1000),
        '心态': CharacterBase(current: 100, max: 100),
      },
      abilities: <String, int>{
        '操作': 2,
        '嘴硬': 4,
        '整活': 3,
        '抗压': 3,
      },
      talents: <String, dynamic>{
        '抽象圣体': true,
        '绝不认输': true,
      },
    ),
  );

  // 同伴 1：李赣（李老八）
  reg.registerCharacter(
    Character(
      id: 'ligan',
      name: '李赣',
      callName: '李老八',
      title: '6324 创始人 · 电竞李伯清',
      description: '四川新津人，抽象工作室灵魂人物。擅长散打评书与 24 小时查房整活，口头禅「嗨呀，真的抽象」，但接电话时偶有大祸风险。',
      bases: <String, CharacterBase>{
        '好感度': CharacterBase(current: 30, max: 200),
      },
      abilities: <String, int>{
        '散打评书': 5,
        '查房': 4,
      },
      talents: <String, dynamic>{
        '嗨呀真的抽象': true,
      },
    ),
  );

  // 同伴 2：孙笑川（带带大师兄）
  reg.registerCharacter(
    Character(
      id: 'sunxiaochuan',
      name: '孙笑川',
      callName: '大师兄',
      title: '带带大师兄 · 抽象一代宗师',
      description: '李赣的新津老乡，早年工地监理出身。平时憨厚暴躁两副面孔，一上头便能吟唱《抽象圣经》，更是互联网无处不在的终极背锅侠。',
      bases: <String, CharacterBase>{
        '好感度': CharacterBase(current: 25, max: 200),
      },
      abilities: <String, int>{
        '口才': 5,
        '背锅': 5,
      },
      talents: <String, dynamic>{
        '全网背锅侠': true,
      },
    ),
  );

  // 同伴 3：飞马（初代同行者，保留经典角色情怀）
  reg.registerCharacter(
    Character(
      id: 'feima',
      name: '飞马',
      callName: '飞马',
      title: '初代同行者 · 白粥品鉴家',
      description: '自《飞爸坟前》初代便一直陪伴在顺飞身边的神秘老友，深谙地铁站摆摊经济学与白粥养生之道，总在关键时刻吐出神槽。',
      bases: <String, CharacterBase>{
        '体力': CharacterBase(current: 500, max: 500),
        '好感度': CharacterBase(current: 20, max: 200),
      },
      abilities: <String, int>{
        '探索': 3,
        '摆摊': 3,
      },
      talents: <String, dynamic>{
        '白粥直觉': true,
      },
    ),
  );
}
