import '../../core/era_core.dart';

void registerStarterEvents(EngineRegistry reg) {
  reg.registerEvent(
    EraEvent(
      id: 'evt_first_ruin',
      title: '初见石门',
      trigger: EngineLifecycleEvent.onLocationChanged,
      once: true,
      when: (ctx) => ctx.at('ruin_gate'),
      body: (_) => const Say(
        '诺雅',
        '这里就是石门遗迹了。试试执行「巡查周围」，说不定能找到古旧符文币！',
        color: EngineColor.sky,
      ),
    ),
  );
}
