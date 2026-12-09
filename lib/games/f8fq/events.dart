import 'package:text_engine/games/f8fq/state_extensions.dart';

import '../../core/era_core.dart';

void registerFeibaEvents(EngineRegistry reg) {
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
  reg.registerEvent(
    EraEvent(
      id: 'hp_0',
      title: '哎哟',
      trigger: EngineLifecycleEvent.onTimeAdvanced,
      once: false,
      when: (ctx) => ctx.hp <= 0,
      body: (ctx) => Say(
        ctx.target?.name ?? '飞马',
        '哎，你怎么死了！？',
        color: EngineColor.amber,
      ),
    ),
  );
}
