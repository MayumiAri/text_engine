import '../../core/era_core.dart';

void registerFeibaEvents(EraRegistry reg) {
  reg.registerEvent(
    EraEvent(
      id: 'evt_first_ruin',
      title: '初见飞门',
      trigger: EngineLifecycleEvent.onLocationChanged,
      once: true,
      when: (ctx) => ctx.at('ruin_gate'),
      body: (_) => const Say(
        '飞马',
        '这里就是飞门遗迹了。试试执行「巡查周围」，说不定能找到白粥！',
        color: EngineColor.sky,
      ),
    ),
  );
}
