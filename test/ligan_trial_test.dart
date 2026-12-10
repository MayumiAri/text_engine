import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:text_engine/core/era_core.dart';
import 'package:text_engine/games/games.dart';

const _trialId = 'ligan_broadcast_trial';
const _invitation = '跟李赣试播三轮';

Future<void> _waitFor(EraEngine engine, bool Function() ready) async {
  final completion = Completer<void>();
  void check() {
    if (!completion.isCompleted && ready()) completion.complete();
  }

  engine.addListener(check);
  try {
    check();
    await completion.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () => fail(
        'Timed out in ${engine.currentScene?.id}: ${engine.buffer.toPlainText()}',
      ),
    );
  } finally {
    engine.removeListener(check);
  }
}

Future<void> _hub(EraEngine engine) => _waitFor(
      engine,
      () => engine.currentScene is MainHubScene && engine.isWaitingSceneInput,
    );

Future<void> _menu(EraEngine engine, String text) => _waitFor(
      engine,
      () =>
          engine.isWaitingInput &&
          !engine.isWaitingSceneInput &&
          engine.buffer.toPlainText().contains(text),
    );

Future<void> _round(EraEngine engine, int number) => _waitFor(
      engine,
      () =>
          engine.currentScene?.id == _trialId &&
          engine.isWaitingSceneInput &&
          engine.buffer.toPlainText().contains('第 $number/3 轮'),
    );

Future<void> _chooseLocation(EraEngine engine, String label) async {
  engine.sendInput(901);
  await _waitFor(
    engine,
    () => engine.currentScene is TravelScene && engine.isWaitingSceneInput,
  );
  engine.sendInput(label);
}

Future<EraEngine> _startGame() async {
  final engine = EraEngine();
  addTearDown(engine.dispose);
  engine.registerModuleFactory(feiBaFenQianGame.createModule);
  await engine.start(skipTitle: true);
  await _hub(engine);
  return engine;
}

Future<void> _startTrial(EraEngine engine) async {
  engine.sendInput(12);
  await _menu(engine, _invitation);
  engine.sendInput(2);
  await _round(engine, 1);
}

void main() {
  test(
      'location schedules are live and readback preserves explicit NPC positions',
      () async {
    final engine = await _startGame();
    expect(engine.characterLocation('ligan'), 'studio_6324');
    expect(engine.isCharacterHere('ligan'), isFalse);
    expect(engine.isCharacterHere('feima'), isTrue);
    expect(engine.isCharacterHere('missing'), isFalse);
    final initialTarget = engine.target?.id;
    engine.switchTarget('ligan');
    expect(engine.target?.id, initialTarget);
    expect(engine.getCurrentQuickActions().map((action) => action.label),
        isNot(contains('[012] 找李赣听散打评书')));

    await engine.start(skipTitle: true);
    await _hub(engine);
    engine.state.setLocation('camp');
    engine.state.timeSlot = 1;
    expect(engine.charactersHere.map((actor) => actor.id), contains('ligan'));
    engine.state.timeSlot = 2;
    expect(engine.characterLocation('ligan'), 'guangan_room');
    engine.state.timeSlot = 0;
    engine.state.setFlag('studio_closed', true);
    expect(engine.isCharacterHere('ligan'), isTrue);

    engine.state.characters['feima']!.locationId = 'restroom';
    await engine.saveManager.saveToSlot(
      slotId: 'slot_1',
      state: engine.state,
      locationName: engine.locationName,
    );
    engine.state.characters['feima']!.locationId = 'camp';
    expect(await engine.loadFromSlot('slot_1'), isTrue);
    engine.hotReload();
    expect(engine.characterLocation('feima'), 'restroom');
    expect(engine.isCharacterHere('feima'), isFalse);
  });

  test('switching targets replaces the location greeting and updates actions',
      () async {
    final engine = await _startGame();
    const feimaGreeting = '带好白粥和迎宾酒';
    const sunGreeting = '辣针滴牛啤';
    engine.sendInput(1);
    await _hub(engine);
    const previousAction = '执行行动 · 巡查周围';
    expect(engine.buffer.toPlainText(), contains(previousAction));
    engine.switchTarget('feima');
    expect(engine.buffer.toPlainText(), contains(feimaGreeting));
    final staleAction = engine.getCurrentQuickActions().first.inputValue;
    engine.switchTarget('sunxiaochuan');
    expect(engine.buffer.toPlainText(), contains(previousAction));
    expect(engine.buffer.toPlainText(), contains(sunGreeting));
    expect(engine.buffer.toPlainText(), isNot(contains(feimaGreeting)));
    expect(engine.buffer.toPlainText(), isNot(contains('当前互动目标已切换')));
    engine.sendInput(staleAction);
    expect(engine.isWaitingSceneInput, isTrue);

    engine.state.setLocation('studio_6324');
    engine.state.timeSlot = 0;
    engine.refreshCurrentScene();
    engine.switchTarget('ligan');
    expect(engine.target?.id, 'ligan');
    expect(engine.buffer.toPlainText(), contains('电脑都开好了'));
    await engine.onAdvanceTime(1);
    engine.refreshCurrentScene();
    expect(engine.target?.id, isNot('ligan'));
    expect(engine.buffer.toPlainText(), isNot(contains('电脑都开好了')));

    await engine.onChangeLocation('camp');
    engine.refreshCurrentScene();
    engine.switchTarget('ligan');
    expect(engine.target?.id, 'ligan');
    await engine.onChangeLocation('subway');
    expect(engine.target?.id, isNot('ligan'));
  });

  test('low resources disable relevant commands and leave remote ones hidden',
      () async {
    final engine = await _startGame();
    engine.master.bases['体力']!.current = 20;
    engine.refreshCurrentScene();
    final actions = engine.getCurrentQuickActions();
    final patrol =
        actions.singleWhere((action) => action.label.startsWith('[001]'));
    expect(patrol.enabled, isFalse);
    expect(patrol.subtitle, '需要 80 体力');
    expect(actions.any((action) => action.label.startsWith('[012]')), isFalse);
    engine.sendInput(1);
    await _hub(engine);
    expect(engine.buffer.toPlainText(), contains('需要 80 体力'));
    expect(engine.master.bases['体力']!.current, 20);
  });

  for (final scenario in [
    (name: 'success', actions: [1, 2, 3], heat: 30, favor: 10, line: '这三轮接得稳'),
    (name: 'failure', actions: [2, 1], heat: 10, favor: 0, line: '切片了'),
    (name: 'cancel', actions: [0], heat: 0, favor: 0, line: '先把麦关了'),
  ]) {
    test(
        'broadcast trial returns ${scenario.name} and settles the conversation once',
        () async {
      final engine = await _startGame();
      await _chooseLocation(engine, '公交车上');
      await _hub(engine);
      await _chooseLocation(engine, '成都 6324 工作室');
      await _menu(engine, '如何展现第一印象');
      engine.sendInput(0);
      await _hub(engine);
      expect(engine.buffer.toPlainText(), contains('你在这里碰见了李赣'));

      final heat = engine.base('热度');
      final favor = engine.base('好感度', actor: 'ligan');
      final sp = engine.base('气力');
      final turn = engine.turnCount;
      final time = engine.timeSlot;
      await _startTrial(engine);
      expect(engine.buffer.toPlainText(), isNot(contains('我帮你盯着弹幕')));
      final staleInput = engine.getCurrentQuickActions().first.inputValue;
      for (final (index, action) in scenario.actions.indexed) {
        if (index > 0) {
          await _round(engine, index + 1);
          engine.sendInput(staleInput);
          expect(engine.isWaitingSceneInput, isTrue);
        }
        engine.sendInput(action);
      }
      await _hub(engine);

      expect(engine.buffer.toPlainText(), contains('我帮你盯着弹幕'));
      expect(engine.buffer.toPlainText(), contains(scenario.line));
      expect(engine.buffer.toPlainText(), isNot(contains('第 1/3 轮')));
      expect(engine.base('热度'), heat + scenario.heat);
      expect(engine.base('好感度', actor: 'ligan'), favor + scenario.favor);
      expect(engine.base('气力'), sp - 60);
      expect(engine.timeSlot, time + 1);
      expect(engine.turnCount, turn + 1);
    });
  }

  test('hot replay and loading abandon the old trial without settling it',
      () async {
    final engine = await _startGame();
    engine.state.setLocation('studio_6324');
    engine.refreshCurrentScene();
    final heat = engine.base('热度');
    final sp = engine.base('气力');
    await engine.saveManager.saveToSlot(
      slotId: 'slot_1',
      state: engine.state,
      locationName: engine.locationName,
    );

    await _startTrial(engine);
    final staleInput = engine.getCurrentQuickActions().first.inputValue;
    engine.sendInput(1);
    await _round(engine, 2);
    expect(engine.hotReload().mode, HotReloadMode.replayedLastAction);
    await _menu(engine, _invitation);
    expect(engine.base('气力'), sp - 60);
    engine.sendInput(staleInput);
    expect(engine.isWaitingInput, isTrue);
    engine.sendInput(2);
    await _round(engine, 1);

    expect(await engine.loadFromSlot('slot_1'), isTrue);
    await _hub(engine);
    engine.sendInput(staleInput);
    expect(engine.isWaitingSceneInput, isTrue);
    expect(engine.base('气力'), sp);
    expect(engine.base('热度'), heat);
    expect(engine.turnCount, 0);
    expect(engine.buffer.toPlainText(), isNot(contains('我帮你盯着弹幕')));
  });
}
