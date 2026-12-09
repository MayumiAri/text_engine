import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'text_buffer.dart';
import 'game_state.dart';
import 'game_command.dart';

/// 游戏主引擎，调度控制台与交互状态
class EraEngine extends ChangeNotifier {
  final TextBuffer buffer = TextBuffer();
  final GameState state = GameState();

  final List<GameCommand> _allCommands = [];
  Completer<dynamic>? _inputCompleter;

  bool get isWaitingInput => _inputCompleter != null;

  EraEngine() {
    _initSampleData();
  }

  void registerCommand(GameCommand cmd) {
    _allCommands.add(cmd);
  }

  void _initSampleData() {
    // 注册玩家
    final player = Character(id: 'player', name: '张顺飞');
    player.getBase('体力', defaultMax: 2000).current = 2000;
    player.getBase('气力', defaultMax: 1500).current = 1500;
    state.characters['player'] = player;

    // 注册同伴
    final npc = Character(id: 'alice', name: '飞马');
    npc.getBase('体力', defaultMax: 1500).current = 1500;
    npc.getBase('好感度', defaultMax: 1000).current = 50;
    npc.setTalent('傲娇', true);
    state.characters['alice'] = npc;

    state.targetId = 'alice';
  }

  /// 启动主循环
  Future<void> start() async {
    buffer.clear();
    buffer.drawLine(char: '=');
    buffer.printL('★ 飞八的陵墓 ★', Colors.amber, true);
    buffer.drawLine(char: '=');
    buffer.printL('欢迎来到飞八坟前。点击选项或下方按钮进行行动。\n');

    await mainLoop();
  }

  /// 主场景循环 (SHOW_STATUS & SHOW_USERCOM)
  Future<void> mainLoop() async {
    while (true) {
      showStatus();
      showCommands();

      // 等待用户选择
      final choice = await waitInput();

      if (choice is int) {
        final cmd = _allCommands.firstWhere(
          (c) => c.id == choice,
          orElse: () => _DummyCommand(choice),
        );

        if (cmd.isAvailable(state)) {
          buffer.clear();
          buffer.printL('>>> 执行了 [${cmd.name}]', Colors.cyanAccent);
          buffer.drawLine();
          await cmd.execute(state, buffer);
          buffer.drawLine();
          buffer.printL('');
        } else {
          buffer.printL('当前无法执行该命令！', Colors.redAccent);
        }
      }
    }
  }

  /// 显示状态面板 (SHOW_STATUS)
  void showStatus() {
    buffer.drawLine(char: '-');
    buffer.print(
      '[第 ${state.day} 天 - ${state.timeSlotName}]  ',
      color: Colors.yellowAccent,
    );
    buffer.print('所持资金: \$${state.money}\n', color: Colors.greenAccent);

    final master = state.master;
    final target = state.target;

    final mHp = master.getBase('体力');
    final mSp = master.getBase('气力');
    buffer.printBarL(
      label: '${master.name} 体力 [${mHp.current}/${mHp.max}]',
      current: mHp.current,
      max: mHp.max,
    );
    buffer.printBarL(
      label: '${master.name} 气力 [${mSp.current}/${mSp.max}]',
      current: mSp.current,
      max: mSp.max,
      filledColor: Colors.blueAccent,
    );

    if (target != null) {
      final favor = target.getBase('好感度');
      buffer.printBarL(
        label: '${target.name} 好感 [${favor.current}/${favor.max}]',
        current: favor.current,
        max: favor.max,
        filledColor: Colors.pinkAccent,
      );
    }
    buffer.drawLine(char: '-');
  }

  /// 打印可选命令 (SHOW_USERCOM)
  void showCommands() {
    buffer.printL('【请选择干飞马的地点】:');
    final available = _allCommands
        .where((cmd) => cmd.isAvailable(state))
        .toList();

    for (final cmd in available) {
      buffer.printButton(
        '[${cmd.id.toString().padLeft(3, '0')}] ${cmd.name}',
        cmd.id,
        color: Colors.lightGreenAccent,
      );
    }
    buffer.printButtonL('[999] 刷新状态', 999, color: Colors.orangeAccent);
    buffer.lineBreak();
  }

  /// 用户点击或输入触发
  void sendInput(dynamic value) {
    if (_inputCompleter != null && !_inputCompleter!.isCompleted) {
      _inputCompleter!.complete(value);
      _inputCompleter = null;
      notifyListeners();
    }
  }

  /// 异步等待输入
  Future<dynamic> waitInput() {
    _inputCompleter = Completer<dynamic>();
    notifyListeners();
    return _inputCompleter!.future;
  }
}

class _DummyCommand extends GameCommand {
  _DummyCommand(int id) : super(id: id, name: '未知指令');

  @override
  bool isAvailable(GameState state) => true;

  @override
  Future<void> execute(GameState state, TextBuffer buffer) async {
    buffer.printL('未识别的指令 ID: $id');
  }
}
