import 'package:text_engine/core/era_core.dart';

class StationMainScene extends EraScene {
  @override
  String get id => 'main_hub';

  @override
  String get title => '前哨站控制台';

  @override
  bool get clearBeforeRender => false;

  @override
  EraNode build(EraContext ctx) {
    final missionSteps = ctx.flag<int>('repaired_modules') ?? 0;

    return Sequence([
      RuleLine(title: '第 ${ctx.day} 天 · ${ctx.timeSlotName} · ${ctx.locationName}'),
      if (ctx.locationDescription.isNotEmpty)
        Narrate(ctx.locationDescription, color: EngineColor.muted),

      // 1. 自由决定展示哪些基础属性条，并支持按条件隐藏
      const BaseMeter('氧气', color: EngineColor.sky),
      const BaseMeter('电量', color: EngineColor.amber),
      BaseMeter(
        '辐射值',
        color: EngineColor.crimson,
        visibleWhen: (c) => c.base('辐射值') > 0, // 为 0 时完全隐藏
      ),

      // 2. 任意纯计算公式进度条（无需绑定角色 bases）
      Meter(
        label: '修复进度',
        current: missionSteps,
        max: 5,
        filledColor: EngineColor.accent,
      ),

      const RuleLine(),

      // 3. 一行复用全部指令过滤与快捷栏生成逻辑
      const CommandButtonGroup(title: '舱内可执行操作：'),
      const SpacerLine(),

      // 4. 一行复用内置子系统导航，并无缝追加专属页面按钮
      SystemNavBar(
        
      ),
    ]);
  }
}
