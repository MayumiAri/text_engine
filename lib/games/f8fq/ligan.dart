import '../../core/era_core.dart';
import 'state_extensions.dart';

const liganId = 'ligan';

void registerLigan(EngineRegistry reg) {
  reg.registerCharacter(
    Character(
      id: liganId,
      name: '李赣',
      callName: '李老八',
      title: '6324 创始人 · 电竞李伯清',
      description:
          '四川新津人，抽象工作室灵魂人物。擅长散打评书与 24 小时查房整活，口头禅「嗨呀，真的抽象」，但接电话时偶有大祸风险。',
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
    location: _liganLocation,
  );
}

String _liganLocation(EraContext ctx) => switch (ctx.timeSlot) {
      0 when !ctx.studioClosed => 'studio_6324',
      2 => 'guangan_room',
      _ => 'camp',
    };

EraNode inviteLiganToTrial() => Sequence([
      const Say('李赣', '来嘛，试播三轮。我帮你盯着弹幕，实在接不住就叫我救场。'),
      PresentScene<_TrialOutcome>(
        _BroadcastTrialScene(),
        onResult: (_, outcome) => switch (outcome) {
          _TrialOutcome.success => Sequence([
              Mutate((tx) => tx
                ..heat(30)
                ..favor(10, actor: liganId)),
              const Say('李赣', '这三轮接得稳！水友都在问你下次啥时候开播。'),
              const FeibaDeltaSummary(['热度 +30', '李赣好感 +10']),
            ]),
          _TrialOutcome.failure => Sequence([
              Mutate((tx) => tx.heat(10)),
              const Say('李赣', '真抽象！场子没控住，倒是有人把刚才那段剪成切片了。'),
              const FeibaDeltaSummary(['热度 +10']),
            ]),
          null => const Say('李赣', '行，先把麦关了。咱接着摆龙门阵。'),
        },
      ),
    ]);

enum _TrialOutcome { success, failure }

enum _Pressure {
  followUp('追问', '上一句引来了追问，正面回应容易拿回话题。'),
  heckling('起哄', '屏幕刷满了梗，顺着弹幕抛个新话题正合适。'),
  silence('冷场', '弹幕安静下来，留意自己的心态，别把话说得太急。');

  final String label;
  final String hint;

  const _Pressure(this.label, this.hint);
}

enum _TrialAction {
  respond('正面回应'),
  changeTopic('抛梗转场'),
  askForHelp('请李赣救场');

  final String label;

  const _TrialAction(this.label);
}

class _BroadcastTrialScene extends EraScene {
  static const _goal = 6;
  static const _maxComposure = 6;
  int _round = 0;
  int _rhythm = 0;
  int _composure = 3;
  bool _usedHelp = false;
  String? _previousAction;

  @override
  String get id => 'ligan_broadcast_trial';

  @override
  String get title => '三轮直播控场';

  @override
  EraNode build(EraContext ctx) {
    final pressure = _Pressure.values[_round];
    return Sequence([
      Heading(title,
          subtitle:
              '第 ${_round + 1}/${_Pressure.values.length} 轮 · 弹幕${pressure.label}'),
      if (_previousAction != null)
        Narrate(_previousAction!, color: EngineColor.muted),
      Notice(pressure.hint, title: '弹幕风向'),
      Meter(label: '节奏（目标 $_goal）', current: _rhythm, max: 8),
      Meter(
        label: '试播心态',
        current: _composure,
        max: _maxComposure,
        filledColor: EngineColor.violet,
      ),
      for (final action in _TrialAction.values)
        InlineRow([
          ActionButton(
            commandId: action.index + 1,
            label: action.label,
            category: '控场',
            subtitle: _effectLabel(action, pressure),
            enabled: action != _TrialAction.askForHelp || !_usedHelp,
            onPressed: (_) => _play(action, pressure),
          ),
          Narrate(
            _effectLabel(action, pressure),
            color: EngineColor.muted,
            newLine: false,
          ),
        ]),
      ActionButton(
        commandId: 0,
        label: '退出试播',
        category: '返回',
        onPressed: (_) => const ReturnSceneResult<_TrialOutcome>(null),
      ),
    ]);
  }

  ({int rhythm, int composure}) _effect(
          _TrialAction action, _Pressure pressure) =>
      switch (action) {
        _TrialAction.respond => (
            rhythm: pressure == _Pressure.followUp ? 3 : 2,
            composure: -1,
          ),
        _TrialAction.changeTopic => (
            rhythm: pressure == _Pressure.heckling ? 3 : 1,
            composure: pressure == _Pressure.followUp ? -2 : 0,
          ),
        _TrialAction.askForHelp => (rhythm: 1, composure: 2),
      };

  String _effectLabel(_TrialAction action, _Pressure pressure) {
    if (action == _TrialAction.askForHelp && _usedHelp) return '本局已求助';
    final effect = _effect(action, pressure);
    final composure = effect.composure;
    return '节奏 +${effect.rhythm}'
        '${composure > 0 ? ' · 心态 +$composure' : composure < 0 ? ' · 心态 $composure' : ''}';
  }

  EraNode _play(_TrialAction action, _Pressure pressure) {
    final effect = _effect(action, pressure);
    _previousAction = '${action.label} · ${_effectLabel(action, pressure)}';
    if (action == _TrialAction.askForHelp) _usedHelp = true;
    _rhythm += effect.rhythm;
    _composure = (_composure + effect.composure).clamp(0, _maxComposure);
    _round++;

    if (_composure == 0) return const ReturnSceneResult(_TrialOutcome.failure);
    if (_round < _Pressure.values.length) return const EmptyNode();
    return ReturnSceneResult(
      _rhythm >= _goal ? _TrialOutcome.success : _TrialOutcome.failure,
    );
  }
}
