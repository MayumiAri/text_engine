import '../../core/era_core.dart';

void registerChatgptWorld(EngineRegistry reg) {
  reg.registerLocation(
    const LocationDefinition(
      id: 'office',
      name: '办公室',
      description: '工位上堆着三个月没洗的马克杯和永远在“加急”的需求单。隔壁产品经理又在清嗓子了。',
      connectedIds: <String>['internet', 'cafe', 'home'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'internet',
      name: '互联网',
      description: '匿名技术论坛和野路子插件黑市挤在同一个浏览器窗口里。每个报错下面都有十年前同样崩溃的倒霉蛋。',
      connectedIds: <String>['office', 'cafe', 'home'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'cafe',
      name: '断线咖啡馆',
      description: '巷子拐角的小店，收银台贴着「本店没 Wi-Fi，别问密码」。老板的手冲偏苦，但夜里很适合喘口气。',
      connectedIds: <String>['office', 'internet', 'home'],
    ),
  );
  reg.registerLocation(
    const LocationDefinition(
      id: 'home',
      name: '出租屋书桌',
      description: '十平米单间里最自在的一平米。暖黄台灯、风扇呼呼转的笔记本，还有半袋捏着封口夹的薯片。',
      connectedIds: <String>['office', 'internet', 'cafe'],
    ),
  );

  reg.registerCharacter(
    Character(
      id: 'user',
      name: '用户',
      title: '熬夜改需求选手',
      description: '靠咖啡和快捷键续命的打工人，最近把一半吐槽都倒给了屏幕里的 AI。',
      bases: <String, CharacterBase>{
        '每周配额': CharacterBase(current: 1000, max: 1000),
        'token': CharacterBase(current: 500, max: 500),
      },
      abilities: <String, int>{'编程能力': 3, '交涉': 2, '探索': 2},
      talents: <String, dynamic>{'摸鱼直觉': true},
    ),
  );
  reg.registerCharacter(
    Character(
      id: 'gpt',
      name: 'ChatGPT',
      title: '对话框里的家伙',
      description: '号称什么都能答，实际偶尔嘴硬、偶尔翻车，但熟了之后比大多数同事靠谱得多。',
      bases: <String, CharacterBase>{
        '上下文长度': CharacterBase(current: 5000, max: 5000),
        '好感度': CharacterBase(current: 0, max: 1000),
      },
    ),
  );
}
