// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:text_engine/core/engine.dart';
import 'package:text_engine/sample_game/sample_commands.dart';

void main() {
  test('EraEngine state & command execution test', () async {
    final engine = EraEngine();
    engine.registerCommand(const ChatCommand());
    engine.registerCommand(const RestCommand());

    expect(engine.state.master.name, equals('玩家'));
    expect(engine.state.target?.name, equals('爱丽丝'));

    // 测试命令执行
    const restCmd = RestCommand();
    final hpBefore = engine.state.master.getBase('体力').current;
    await restCmd.execute(engine.state, engine.buffer);
    final hpAfter = engine.state.master.getBase('体力').current;

    expect(hpAfter, greaterThanOrEqualTo(hpBefore));
    expect(engine.buffer.lineCount, greaterThan(1));
  });
}
