/// 「星港纪事」声明式 JSON 游戏数据包示例。
/// 演示如何零 Dart 代码定义：世界元信息、地点网络、角色数值、物品装备、商店、条件指令、事件与分支剧本。
const String starportChroniclePackJson = r'''
{
  "meta": {
    "id": "starport_chronicle",
    "title": "星港纪事",
    "subtitle": "ERA 混合扩展示范模组 · JSON 数据包 + Dart 插件",
    "version": "2.0.0",
    "author": "ERA Engine Showcase"
  },
  "initialState": {
    "day": 1,
    "timeSlot": 0,
    "timeSlotNames": ["清晨", "午后", "黄昏", "深夜"],
    "money": 480,
    "currentLocationId": "harbor_square",
    "masterId": "player",
    "targetId": "aria",
    "inventory": {
      "amber_coffee": 2,
      "velvet_bookmark": 1
    },
    "flags": {
      "prologue_done": true
    }
  },
  "locations": [
    {
      "id": "harbor_square",
      "name": "星港广场",
      "description": "海风拂过青石钟楼，港口的飞艇泊位与咖啡露台在此交汇。",
      "connectedIds": ["guild_hall", "old_market", "observatory"],
      "travelTimeCost": 0,
      "tags": ["hub", "safe"]
    },
    {
      "id": "guild_hall",
      "name": "海风事务所",
      "description": "挂满航线图与委托悬赏的木质大厅，是获取酬金与情报的核心场所。",
      "connectedIds": ["harbor_square", "old_market"],
      "travelTimeCost": 0,
      "tags": ["work", "indoor"]
    },
    {
      "id": "old_market",
      "name": "旧港市集",
      "description": "摊位林立的拱廊街区，空气中飘散着烘焙豆与黄铜机油的混合气息。",
      "connectedIds": ["harbor_square", "guild_hall"],
      "travelTimeCost": 0,
      "tags": ["market", "shop"]
    },
    {
      "id": "observatory",
      "name": "旧观星台",
      "description": "矗立在崖顶的古老铜穹遗迹，夜晚能望见清晰的海平线星轨。",
      "connectedIds": ["harbor_square"],
      "travelTimeCost": 1,
      "tags": ["explore", "ruin"]
    }
  ],
  "characters": [
    {
      "id": "player",
      "name": "林砚",
      "callName": "林砚",
      "title": "自由调查员",
      "description": "擅长整理线索与协调委托的星港调查员。",
      "bases": {
        "体力": { "current": 1000, "max": 1000 },
        "气力": { "current": 800, "max": 800 },
        "理智": { "current": 100, "max": 100 }
      },
      "abilities": {
        "交涉": 3,
        "洞察": 3,
        "体术": 2
      },
      "experiences": {
        "委托经验": 0,
        "探索经验": 0
      },
      "talents": {
        "冷静": true,
        "敏锐": true
      }
    },
    {
      "id": "aria",
      "name": "艾莉亚",
      "callName": "艾莉亚",
      "title": "星港档案管理员",
      "description": "严谨克制却对古星图怀有热忱的年轻学者。",
      "bases": {
        "体力": { "current": 700, "max": 700 },
        "气力": { "current": 900, "max": 900 },
        "好感度": { "current": 45, "max": 500 }
      },
      "abilities": {
        "洞察": 5,
        "交涉": 2
      },
      "talents": {
        "博学": true,
        "慢热": true
      }
    },
    {
      "id": "kael",
      "name": "凯尔",
      "callName": "凯尔",
      "title": "飞艇整备技师",
      "description": "爽朗干练的机械师，对旧港的每条暗巷都了如指掌。",
      "bases": {
        "体力": { "current": 1200, "max": 1200 },
        "气力": { "current": 850, "max": 850 },
        "好感度": { "current": 35, "max": 500 }
      },
      "abilities": {
        "体术": 4,
        "交涉": 3
      },
      "talents": {
        "巧手": true,
        "直爽": true
      }
    }
  ],
  "items": [
    {
      "id": "amber_coffee",
      "name": "琥珀冷萃咖啡",
      "description": "旧港特色冷萃，饮用后恢复 250 气力与 100 体力。",
      "type": "consumable",
      "price": 60,
      "useEffects": [
        { "type": "modifyBase", "actor": "master", "key": "气力", "delta": 250 },
        { "type": "modifyBase", "actor": "master", "key": "体力", "delta": 100 },
        { "type": "print", "text": "浓郁微苦的咖啡让你精神一振（体力 +100，气力 +250）。", "color": "emerald" }
      ]
    },
    {
      "id": "field_medkit",
      "name": "便携医疗包",
      "description": "包含绷带与镇痛膏，恢复 450 体力。",
      "type": "consumable",
      "price": 110,
      "useEffects": [
        { "type": "modifyBase", "actor": "master", "key": "体力", "delta": 450 },
        { "type": "print", "text": "简单处理了疲惫与擦伤（体力 +450）。", "color": "emerald" }
      ]
    },
    {
      "id": "velvet_bookmark",
      "name": "星纹丝绒书签",
      "description": "精致的烫金书签，作为礼物赠送可大幅提升当前目标好感度。",
      "type": "gift",
      "price": 140,
      "useEffects": [
        { "type": "modifyBase", "actor": "target", "key": "好感度", "delta": 35 },
        { "type": "print", "text": "{target.name} 细细摩挲着书签上的星轨纹路，露出了温和的笑意（好感度 +35）。", "color": "rose" }
      ]
    },
    {
      "id": "brass_monocle",
      "name": "黄铜星图单片镜",
      "description": "精密校准的光学镜片，装备后提升 洞察 +2。",
      "type": "equipment",
      "equipSlot": "饰品",
      "price": 320,
      "statBonuses": {
        "洞察": 2
      }
    },
    {
      "id": "guild_emblem",
      "name": "银质调停徽章",
      "description": "象征星港信誉的徽章，装备后提升 交涉 +2。",
      "type": "equipment",
      "equipSlot": "徽章",
      "price": 340,
      "statBonuses": {
        "交涉": 2
      }
    },
    {
      "id": "astrolabe_shard",
      "name": "古代星盘碎片",
      "description": "在旧观星台发现的铭文残片，似乎记载着旧历航道坐标。",
      "type": "keyItem",
      "price": 0
    }
  ],
  "shops": [
    {
      "id": "old_market_shop",
      "name": "旧港杂货铺",
      "description": "货架上摆满提神饮品、精致赠礼与星港工匠打造的调查装备。",
      "locationId": "old_market",
      "buyMultiplier": 1.0,
      "sellMultiplier": 0.5,
      "entries": [
        { "itemId": "amber_coffee" },
        { "itemId": "field_medkit" },
        { "itemId": "velvet_bookmark" },
        { "itemId": "brass_monocle" },
        { "itemId": "guild_emblem" }
      ]
    }
  ],
  "commands": [
    {
      "id": 1,
      "name": "深入交谈",
      "category": "交流",
      "description": "与当前目标交流见闻，进行一次交涉检定以加深羁绊。",
      "priority": 120,
      "availableWhen": {
        "type": "all",
        "conditions": [
          { "type": "hasTarget" },
          { "type": "base", "actor": "master", "key": "气力", "op": ">=", "value": 80 }
        ]
      },
      "effects": [
        { "type": "modifyBase", "actor": "master", "key": "气力", "delta": -80 },
        { "type": "print", "text": "{master.name} 在 {location.name} 找了个安静的角落，与 {target.name} 聊起近期的星港传闻。" },
        {
          "type": "check",
          "label": "交流共鸣",
          "ability": "交涉",
          "difficulty": 14,
          "talentBonuses": { "冷静": 2 },
          "onSuccess": [
            { "type": "modifyBase", "actor": "target", "key": "好感度", "delta": 28 },
            { "type": "addExp", "actor": "master", "key": "委托经验", "delta": 10 },
            { "type": "print", "text": "话题恰到好处地契合了 {target.name} 的兴趣，交谈气氛十分融洽（好感度 +28）。", "color": "rose" }
          ],
          "onFailure": [
            { "type": "modifyBase", "actor": "target", "key": "好感度", "delta": 10 },
            { "type": "print", "text": "虽然中途略有冷场，但 {target.name} 还是认真听完了你的讲述（好感度 +10）。", "color": "muted" }
          ]
        },
        { "type": "advanceTime", "slots": 1 }
      ]
    },
    {
      "id": 2,
      "name": "整理委托档案",
      "category": "日常",
      "description": "在海风事务所协助整理卷宗，稳定获取酬金与经验。",
      "priority": 110,
      "locationIds": ["guild_hall", "harbor_square"],
      "availableWhen": {
        "type": "base",
        "actor": "master",
        "key": "体力",
        "op": ">=",
        "value": 180
      },
      "effects": [
        { "type": "modifyBase", "actor": "master", "key": "体力", "delta": -180 },
        { "type": "modifyBase", "actor": "master", "key": "气力", "delta": -100 },
        { "type": "addMoney", "delta": 160 },
        { "type": "addExp", "actor": "master", "key": "委托经验", "delta": 15 },
        { "type": "print", "text": "{master.name} 有条不紊地核对了当周的航运委托清单。", "color": "default" },
        { "type": "print", "text": "结算报酬 +$160 · 委托经验 +15（体力 -180，气力 -100）", "color": "amber" },
        { "type": "advanceTime", "slots": 1 }
      ]
    },
    {
      "id": 3,
      "name": "港畔小憩",
      "category": "日常",
      "description": "暂停手头工作，吹着海风恢复大量体力与气力。",
      "priority": 105,
      "effects": [
        { "type": "modifyBase", "actor": "master", "key": "体力", "delta": 420 },
        { "type": "modifyBase", "actor": "master", "key": "气力", "delta": 380 },
        { "type": "print", "text": "{master.name} 在海风中闭目养神，紧绷的神经渐渐舒缓下来。", "color": "sky" },
        { "type": "print", "text": "恢复：体力 +420 · 气力 +380", "color": "emerald" },
        { "type": "advanceTime", "slots": 1 }
      ]
    },
    {
      "id": 4,
      "name": "勘察星穹遗迹",
      "category": "探索",
      "description": "在旧观星台搜寻古历铭文，通过洞察检定有机会发现古代星盘碎片。",
      "priority": 115,
      "locationIds": ["observatory"],
      "availableWhen": {
        "type": "base",
        "actor": "master",
        "key": "体力",
        "op": ">=",
        "value": 150
      },
      "effects": [
        { "type": "modifyBase", "actor": "master", "key": "体力", "delta": -150 },
        { "type": "modifyBase", "actor": "master", "key": "气力", "delta": -120 },
        {
          "type": "check",
          "label": "遗迹洞察",
          "ability": "洞察",
          "difficulty": 15,
          "talentBonuses": { "敏锐": 2 },
          "onSuccess": [
            { "type": "addExp", "actor": "master", "key": "探索经验", "delta": 25 },
            { "type": "addMoney", "delta": 120 },
            {
              "type": "if",
              "condition": { "type": "not", "condition": { "type": "hasItem", "itemId": "astrolabe_shard" } },
              "then": [
                { "type": "addItem", "itemId": "astrolabe_shard", "count": 1 },
                { "type": "print", "text": "你在坍塌的石柱缝隙中拂去灰尘，发现了一枚镌刻着星轨坐标的金属碎片！", "color": "amber", "bold": true }
              ],
              "else": [
                { "type": "print", "text": "你记录下了一组新的星象刻痕，将其拓本出售给了学院（+$120）。", "color": "emerald" }
              ]
            }
          ],
          "onFailure": [
            { "type": "addExp", "actor": "master", "key": "探索经验", "delta": 8 },
            { "type": "print", "text": "海雾遮蔽了穹顶刻痕，你只勉强记录了外围结构（探索经验 +8）。", "color": "muted" }
          ]
        },
        { "type": "advanceTime", "slots": 1 }
      ]
    },
    {
      "id": 5,
      "name": "解读星盘残片",
      "category": "剧情",
      "description": "带着在观星台找到的古代星盘碎片，邀请艾莉亚共同解读（分支剧情）。",
      "priority": 130,
      "availableWhen": {
        "type": "all",
        "conditions": [
          { "type": "hasItem", "itemId": "astrolabe_shard" },
          { "type": "targetIs", "characterId": "aria" },
          { "type": "not", "condition": { "type": "flag", "key": "astrolabe_decoded", "value": true } }
        ]
      },
      "scriptId": "aria_archive_talk"
    }
  ],
  "events": [
    {
      "id": "evt_first_market",
      "title": "旧港市集的赠饮",
      "trigger": "onLocationChanged",
      "priority": 120,
      "once": true,
      "condition": {
        "type": "location",
        "locationId": "old_market"
      },
      "scriptId": "market_encounter"
    },
    {
      "id": "evt_aria_bond_100",
      "title": "星港钟楼的约定",
      "trigger": "onAfterCommand",
      "priority": 150,
      "once": true,
      "condition": {
        "type": "all",
        "conditions": [
          { "type": "base", "actor": "aria", "key": "好感度", "op": ">=", "value": 100 }
        ]
      },
      "scriptId": "aria_bond_event"
    }
  ],
  "scripts": [
    {
      "id": "market_encounter",
      "title": "旧港市集的赠饮",
      "startNodeId": "intro",
      "nodes": [
        {
          "id": "intro",
          "lines": [
            "刚踏入旧港市集，挂着黄铜风铃的杂货铺老板便笑着朝你招手。",
            { "speaker": "杂货铺老板", "text": "哟，这不是 {master.name} 吗？新烘的一批琥珀冷萃刚装瓶，顺手拿一瓶尝尝？" }
          ],
          "choices": [
            {
              "label": "爽快收下并聊聊市集近况",
              "next": "accept",
              "effects": [
                { "type": "addItem", "itemId": "amber_coffee", "count": 1 },
                { "type": "setFlag", "key": "market_friend", "value": true }
              ]
            },
            {
              "label": "礼貌付下零钱以示支持（-$30，提升交涉经验）",
              "condition": { "type": "money", "op": ">=", "value": 30 },
              "next": "pay",
              "effects": [
                { "type": "addMoney", "delta": -30 },
                { "type": "addItem", "itemId": "amber_coffee", "count": 1 },
                { "type": "addExp", "actor": "master", "key": "委托经验", "delta": 20 }
              ]
            }
          ]
        },
        {
          "id": "accept",
          "lines": [
            { "speaker": "杂货铺老板", "text": "哈哈，以后需要调查装备或给同伴挑礼物，尽管来我这里！" }
          ]
        },
        {
          "id": "pay",
          "lines": [
            { "speaker": "杂货铺老板", "text": "真讲究啊！那这瓶算我半价，还附赠你一条消息——旧观星台最近常能挖到好东西。" }
          ]
        }
      ]
    },
    {
      "id": "aria_archive_talk",
      "title": "星盘残片的秘密",
      "startNodeId": "start",
      "nodes": [
        {
          "id": "start",
          "lines": [
            "你将「古代星盘碎片」平放在灯光下，艾莉亚的目光瞬间被铜片上的微雕坐标吸引。",
            { "speaker": "艾莉亚", "text": "这组刻度和失落百年的『银潮航线』高度吻合……{master.name}，我们一起校准它的倾角吧。" }
          ],
          "check": {
            "label": "联合校对星图",
            "ability": "洞察",
            "difficulty": 14,
            "talentBonuses": { "敏锐": 2 },
            "successNode": "decoded_success",
            "failureNode": "decoded_partial"
          }
        },
        {
          "id": "decoded_success",
          "lines": [
            { "speaker": "艾莉亚", "text": "完成了！整条星轨坐标完全对齐——你比我想象中还要敏锐得多。" },
            { "text": "学院为这份完整译本支付了丰厚的学术奖金。", "color": "amber" }
          ],
          "effects": [
            { "type": "setFlag", "key": "astrolabe_decoded", "value": true },
            { "type": "addMoney", "delta": 450 },
            { "type": "modifyBase", "actor": "aria", "key": "好感度", "delta": 60 },
            { "type": "addAbl", "actor": "master", "key": "洞察", "delta": 1 },
            { "type": "print", "text": "奖励：资金 +$450 · 艾莉亚好感度 +60 · 洞察 Lv.+1", "color": "emerald", "bold": true }
          ]
        },
        {
          "id": "decoded_partial",
          "lines": [
            { "speaker": "艾莉亚", "text": "虽然还有两段刻度暂时模糊，但已经足够写出一份珍贵的初步报告了。谢谢你愿意信任我。" }
          ],
          "effects": [
            { "type": "setFlag", "key": "astrolabe_decoded", "value": true },
            { "type": "addMoney", "delta": 220 },
            { "type": "modifyBase", "actor": "aria", "key": "好感度", "delta": 35 },
            { "type": "print", "text": "奖励：资金 +$220 · 艾莉亚好感度 +35", "color": "emerald" }
          ]
        }
      ]
    },
    {
      "id": "aria_bond_event",
      "title": "星港钟楼的约定",
      "startNodeId": "bell",
      "nodes": [
        {
          "id": "bell",
          "lines": [
            "傍晚的钟声在广场回荡，艾莉亚抱着一叠装订整齐的笔记走到你身旁。",
            { "speaker": "艾莉亚", "text": "其实一开始我不太习惯和外勤调查员搭档……但这段时间，和你一起整理线索反而成了我最期待的时刻。" }
          ],
          "choices": [
            {
              "label": "「以后有什么新发现，我还是第一个带来给你看。」",
              "next": "promise",
              "effects": [
                { "type": "modifyBase", "actor": "aria", "key": "好感度", "delta": 40 },
                { "type": "setCFlag", "actor": "aria", "key": "trusted_partner", "value": true }
              ]
            },
            {
              "label": "「我们算是正式的星港搭档了。」",
              "next": "partner",
              "effects": [
                { "type": "modifyBase", "actor": "aria", "key": "好感度", "delta": 25 },
                { "type": "addAbl", "actor": "master", "key": "交涉", "delta": 1 }
              ]
            }
          ]
        },
        {
          "id": "promise",
          "lines": [
            { "speaker": "艾莉亚", "text": "一言为定。档案室靠窗的那个位子，以后随时为你留着。", "color": "rose" }
          ]
        },
        {
          "id": "partner",
          "lines": [
            { "speaker": "艾莉亚", "text": "嗯，请多指教，搭档。", "color": "sky" }
          ]
        }
      ]
    }
  ]
}
''';
