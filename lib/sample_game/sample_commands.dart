import 'package:material_ui/material_ui.dart';

import '../core/game_command.dart';
import '../core/game_state.dart';
import '../core/text_buffer.dart';

/// 指令 001: 对话
class ChatCommand extends GameCommand {
  const ChatCommand() : super(id: 1, name: '公交车上', category: '交流');

  @override
  bool isAvailable(GameState state) => state.target != null;

  @override
  Future<void> execute(GameState state, TextBuffer buffer) async {
    final target = state.target!;
    final favor = target.getBase('好感度');
    final mSp = state.master.getBase('气力');

    mSp.modify(-50);
    favor.modify(15);
    state.advanceTime(1);

    buffer.printL('${state.master.name}与 ${target.name} 在公交车上聊起了近期的趣闻。');
    if (favor.current > 100) {
      buffer.printL('${target.name} 脸上浮现出柔和的微笑，听得很认真。', Colors.pinkAccent);
    } else {
      buffer.printL(
        '${target.name} 抱起双臂：“哼，真无聊的话题……不过算你有点诚意。”',
        Colors.orangeAccent,
      );
    }

    buffer.printL('效果: 气力 -50, ${target.name}好感度 +15', Colors.lightGreenAccent);
  }
}

/// 指令 002: 打工
class WorkCommand extends GameCommand {
  const WorkCommand() : super(id: 2, name: '地铁站台', category: '日常');

  @override
  bool isAvailable(GameState state) {
    return state.master.getBase('体力').current >= 200;
  }

  @override
  Future<void> execute(GameState state, TextBuffer buffer) async {
    final hp = state.master.getBase('体力');
    final earned = 120;

    hp.modify(-300);
    state.money += earned;
    state.advanceTime(2);

    buffer.printL('${state.master.name}在地铁站台兼职，和老鼠蟑螂做朋友。');
    buffer.printL('获得工资 \$$earned！', Colors.yellowAccent);
    buffer.printL('效果: 体力 -300, 时间推进 2 时段', Colors.lightGreenAccent);
  }
}

/// 指令 003: 休息
class RestCommand extends GameCommand {
  const RestCommand() : super(id: 3, name: '公共厕所', category: '日常');

  @override
  bool isAvailable(GameState state) => true;

  @override
  Future<void> execute(GameState state, TextBuffer buffer) async {
    final hp = state.master.getBase('体力');
    final sp = state.master.getBase('气力');

    hp.modify(600);
    sp.modify(600);
    state.advanceTime(1);

    buffer.printL('${state.master.name}上了趟厕所，感觉精神好多了。', Colors.cyanAccent);
    buffer.printL('效果: 体力 +600, 气力 +600', Colors.lightGreenAccent);
  }
}

/// 指令 004: 飞爸坟前
class f8fqCommand extends GameCommand {
  const f8fqCommand() : super(id: 4, name: '飞爸坟前', category: '日常');

  @override
  bool isAvailable(GameState state) =>
      switch (state.master.getBase('气力').current) {
        > 0 => true,
        _ => false,
      };

  @override
  Future<void> execute(GameState state, TextBuffer buffer) async {
    final target = state.target!;
    final favor = target.getBase('好感度');

    favor.modify(15);
    final mhp = state.master.getBase('体力');
    final msp = state.master.getBase('气力');
    final thp = target.getBase('体力');
    final tsp = target.getBase('气力');
    mhp.modify(-400);
    msp.modify(-500);
    thp.modify(-400);
    tsp.modify(-500);
    state.advanceTime(1);

    buffer.printL(
      '${state.master.name}在飞爸坟前干${target.name}，干得${target.name}笑哈哈。',
      Colors.cyanAccent,
    );
    if (msp.current < 400) buffer.printL("哎哟，${state.master.name}肚肚好疼哦");
    buffer.printL('效果: 体力 -400, 气力 -500', Colors.lightGreenAccent);
  }
}
